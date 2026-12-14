{
  myLibs,
  ...
}:
{
  sops = {
    defaultSopsFormat = "yaml";
    age.keyFile = myLibs.const.AGE_KEY_FILE;
    defaultSopsFile = ./secrets/secrets.yml;
    secrets = {
      mail = { };
      ip = { };
      dns = { };
      duck = { };
      jellyfin = {
        mode = "0444";
        owner = "dawn";
      };
      radarr = {
        mode = "0444";
        owner = "dawn";
      };
      sonarr = {
        mode = "0444";
        owner = "dawn";
      };
      lidarr = {
        mode = "0444";
        owner = "dawn";
      };
      prowlarr = {
        mode = "0444";
        owner = "dawn";
      };
      miniflux = {
        mode = "0444";
        owner = "dawn";
      };
      paperless = {
        mode = "0444";
        owner = "dawn";
      };
      dns-friends = { };
      hcping = {
        mode = "0444";
        owner = "dawn";
      };
      hcping_minecraft = {
        mode = "0444";
        owner = "dawn";
      };
    };
  };
}
