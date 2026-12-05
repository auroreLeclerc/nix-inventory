{
  pkgs,
  osConfig,
  lib,
  config,
  inputs,
  ...
}:
{
  config =
    let
      containersNames = builtins.attrNames config.services.podman.containers;
    in
    {
      home = {
        packages =
          let
            quadlets = map (name: "podman-" + name + ".service") containersNames;
            quadlets-start = pkgs.writeShellScriptBin "quadlets-start" "systemctl --user start ${toString quadlets}";
            quadlets-stop = pkgs.writeShellScriptBin "quadlets-stop" "systemctl --user stop ${toString quadlets}";
            quadlets-restart = pkgs.writeShellScriptBin "quadlets-restart" "systemctl --user restart ${toString quadlets}";
          in
          [
            quadlets-start
            quadlets-stop
            quadlets-restart
          ]
          ++ lib.optionals osConfig.services.desktopManager.plasma6.enable (
            with pkgs;
            [
              inputs.unstable.legacyPackages.${pkgs.stdenv.hostPlatform.system}.podman-desktop # podman 1.28.2 is unsecure
              podman-compose
            ]
          );
        file.containers = {
          text = toString (builtins.length containersNames);
          target = ".config/podman/nix-declared-containers";
        };
      };
      services.podman = {
        enable = true;
        autoUpdate = {
          enable = true;
          onCalendar = "weekly";
        };
        networks = {
          # 172.16.0.0 → 172.31.255.255
          admin = {
            description = "Main network";
            driver = "bridge";
            subnet = "172.18.0.0/24";
            gateway = "172.18.0.1";
          };
          friends = {
            description = "Network for friends";
            driver = "bridge";
            subnet = "172.19.0.0/24";
            gateway = "172.19.0.1";
          };
          integration = {
            description = "CI/CD network";
            driver = "bridge";
            subnet = "172.20.0.0/24";
            gateway = "172.20.0.1";
          };
          minecraft = {
            description = "Minecraft network";
            driver = "bridge";
            subnet = "172.21.0.0/24";
            gateway = "172.21.0.1";
          };
        };
        builds = {
          postgres = {
            file = builtins.toFile "PostgresContainerfile" ''
              FROM docker.io/pgautoupgrade/pgautoupgrade:latest
              COPY ${baseNameOf (builtins.toFile "init-db.sql" (builtins.readFile ./init-db.sql))} /docker-entrypoint-initdb.d/
            '';
          };
        };
      };
      systemd.user.services.podman-auto-prune = {
        Unit = {
          Description = "Podman auto prune after update";
          After = [ "podman-auto-update.service" ];
        };
        Install = {
          WantedBy = [ "podman-auto-update.service" ];
        };
        Service = {
          Type = "simple";
          ExecStart = "${pkgs.podman} image prune -a -f";
        };
      };
    };
}
