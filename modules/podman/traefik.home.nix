{
  config,
  osConfig,
  lib,
  ...
}:
let
  secrets = osConfig.secrets.values;
in
{
  config.services.podman.containers =
    let
      debug = false;
      traefikConfig = network: {
        "$schema" = "https://www.schemastore.org/traefik-v3.json";
        log.level = "INFO";
        api = {
          dashboard = true;
          insecure = true;
        };
        ping = { };
        entrypoints = {
          web = {
            address = ":80";
            http.redirections.entryPoint = {
              to = "websecure";
              scheme = "https";
            };
          };
          websecure = {
            address = ":443";
            http.tls = {
              certResolver = "duckresolver";
              domains =
                {
                  admin = [
                    {
                      main = secrets.dns;
                      sans = "*.${secrets.dns}";
                    }
                  ];
                  friends = [
                    {
                      main = secrets.dns-friends;
                      sans = "*.${secrets.dns-friends}";
                    }
                  ];
                }
                .${network};
            };
          };
        };
        certificatesresolvers.duckresolver.acme = {
          dnschallenge = {
            provider = "duckdns";
            propagation.delaybeforechecks = 120;
          };
          email = secrets.mail;
          storage = "/letsencrypt/acme.json";
        };
        providers.file.filename = "/etc/traefik/dynamic.yml";
      };
      dynamicConfig = network: {
        "$schema" = "https://www.schemastore.org/traefik-v3-file-provider.json";
        http = {
          middlewares = {
            # https://github.com/traefik/traefik/issues/12536
            block-traefik-hub.headers.customResponseHeaders.Content-Security-Policy = "default-src 'self' 'unsafe-inline';";
            error-handler.errors = {
              status = [
                "400-404"
                "500-599"
              ]; # transmission needs 409 untouch
              service = "error-handler";
              query = "/{status}";
            };
            cors-handler.headers = {
              accessControlAllowMethods = [
                "GET"
                "HEAD"
                "OPTIONS"
              ];
              accessControlAllowHeaders = [ "*" ];
              accessControlAllowOriginList = [ "*" ];
              accessControlMaxAge = 100;
              addVaryHeader = true;
            };
          };
          routers = builtins.mapAttrs (
            name: container:
            if (builtins.hasAttr "PORT" container.environment) && (builtins.elem network container.network) then
              {
                rule = "Host(`${name}.${
                  {
                    admin = secrets.dns;
                    friends = secrets.dns-friends;
                  }
                  .${network}
                }`)";
                entryPoints = [ "websecure" ];
                service = name;
                middlewares = [
                  "cors-handler"
                  "error-handler"
                ];
              }
            else
              null
          ) config.services.podman.containers;
          services =
            (builtins.mapAttrs (
              name: container:
              if (builtins.hasAttr "PORT" container.environment) && (builtins.elem network container.network) then
                {
                  loadBalancer = {
                    servers = [
                      { url = "http://${name}:${toString container.environment.PORT}"; }
                    ];
                    healthCheck =
                      let
                        cmd =
                          let
                            regex = str: builtins.match ''--health-cmd.*127\.0\.0\.1:[0-9]+(/[[:alnum:]/]*).*'' str;
                          in
                          toString (
                            regex (toString (builtins.filter (item: (regex item != null)) container.extraPodmanArgs))
                          );
                        interval =
                          let
                            regex = str: builtins.match "--health-interval[[:space:]]([0-9]+s)" str;
                          in
                          toString (
                            regex (toString (builtins.filter (item: (regex item != null)) container.extraPodmanArgs))
                          );
                        timeout =
                          let
                            regex = str: builtins.match "--health-timeout[[:space:]]([0-9]+s)" str;
                          in
                          toString (
                            regex (toString (builtins.filter (item: (regex item != null)) container.extraPodmanArgs))
                          );
                      in
                      if cmd != "" then
                        {
                          path = cmd;
                          interval = if interval != "" then interval else "30s";
                          timeout = if timeout != "" then timeout else "5s";
                        }
                      else
                        null; # HACK: json schema does not allow null
                  };
                }
              else
                null # HACK: json schema does not allow null
            ) config.services.podman.containers)
            // {
              error-handler.loadBalancer.servers = [ { url = "http://error-pages:8080"; } ]; # static
            };
        };
      };
    in
    {
      whoami = lib.mkIf debug {
        image = "docker.io/traefik/whoami:latest";
        environment.PORT = 80;
        network = [
          "admin"
          "friends"
        ];
        autoUpdate = "registry";
      };
      traefik = {
        image = "docker.io/library/traefik:v3"; # https://doc.traefik.io/traefik/migrate/v2-to-v3/
        volumes = [
          "/run/media/dawn/cubus/traefik:/letsencrypt"
          "${builtins.toFile "traefikConfig.json" (builtins.toJSON (traefikConfig "admin"))}:/etc/traefik/traefik.yml"
          "${builtins.toFile "dynamicConfig.json" (builtins.toJSON (dynamicConfig "admin"))}:/etc/traefik/dynamic.yml"
        ];
        environment = {
          PORT = 8080;
          DUCKDNS_TOKEN = secrets.duck;
        };
        extraPodmanArgs = [ "--health-cmd 'wget -qO- http://127.0.0.1:8080/ping'" ];
        ip4 = "172.18.0.254";
        network = [ "admin" ];
        autoUpdate = "registry";
      };
      traefik-friends = {
        image = "docker.io/library/traefik:v3";
        volumes = [
          "/run/media/dawn/cubus/traefik-friends:/letsencrypt"
          "${builtins.toFile "traefikConfig.json" (builtins.toJSON (traefikConfig "friends"))}:/etc/traefik/traefik.yml"
          "${builtins.toFile "dynamicConfig.json" (builtins.toJSON (dynamicConfig "friends"))}:/etc/traefik/dynamic.yml"
        ];
        environment = {
          PORT = 8080;
          DUCKDNS_TOKEN = secrets.duck;
        };
        extraPodmanArgs = [ "--health-cmd 'wget -qO- http://127.0.0.1:8080/ping'" ];
        ip4 = "172.19.0.254";
        network = [ "friends" ];
        autoUpdate = "registry";
      };
      error-pages = {
        image = "ghcr.io/tarampampam/error-pages:latest";
        environment = {
          PORT = lib.mkIf debug 8080;
          TEMPLATE_NAME = "connection";
        };
        extraPodmanArgs = [ "--health-cmd 'httpcheck http://127.0.0.1:8080/health'" ];
        network = [
          "admin"
          "friends"
        ];
        autoUpdate = "registry";
      };
    };
}
