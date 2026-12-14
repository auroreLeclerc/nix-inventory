{
  lib,
  config,
  myLibs,
  isLinux,
  ...
}:
{
  options = {
    hardware.ramSizeGiB = lib.mkOption {
      type = lib.types.int;
      default = 0;
      description = "RAM size in GiB. Set to 0 to disable swap.";
    };
    secrets.values =
      let
        mkSecretOption =
          name:
          lib.mkOption {
            type = lib.types.str;
            default = "";
            description = "Value of the ${name} secret. Populated automatically in impure mode.";
          };
      in
      {
        dns = mkSecretOption "dns";
        ip = mkSecretOption "ip";
        mail = mkSecretOption "mail";
        duck = mkSecretOption "duck";
        jellyfin = mkSecretOption "jellyfin";
        radarr = mkSecretOption "radarr";
        sonarr = mkSecretOption "sonarr";
        lidarr = mkSecretOption "lidarr";
        prowlarr = mkSecretOption "prowlarr";
        miniflux = mkSecretOption "miniflux";
        paperless = mkSecretOption "paperless";
        dns-friends = mkSecretOption "dns-friends";
        hcping = mkSecretOption "hcping";
        hcping_minecraft = mkSecretOption "hcping_minecraft";
      };
  };
  config.secrets.values =
    let
      readSecret = path: myLibs.impureSopsReading path;
    in
    lib.mkIf (!lib.inPureEvalMode && isLinux) {
      dns = readSecret config.sops.secrets.dns.path;
      ip = readSecret config.sops.secrets.ip.path;
      mail = readSecret config.sops.secrets.mail.path;
      duck = readSecret config.sops.secrets.duck.path;
      jellyfin = readSecret config.sops.secrets.jellyfin.path;
      radarr = readSecret config.sops.secrets.radarr.path;
      sonarr = readSecret config.sops.secrets.sonarr.path;
      lidarr = readSecret config.sops.secrets.lidarr.path;
      prowlarr = readSecret config.sops.secrets.prowlarr.path;
      miniflux = readSecret config.sops.secrets.miniflux.path;
      paperless = readSecret config.sops.secrets.paperless.path;
      dns-friends = readSecret config.sops.secrets.dns-friends.path;
      hcping = readSecret config.sops.secrets.hcping.path;
      hcping_minecraft = readSecret config.sops.secrets.hcping_minecraft.path;
    };
}
