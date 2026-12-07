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
      mail = {
        owner = "dawn";
      };
      ip = {
        owner = "dawn";
      };
      dns = {
        owner = "dawn";
      };
      duck = {
        owner = "dawn";
      };
      jellyfin = {
        owner = "dawn";
      };
      radarr = {
        owner = "dawn";
      };
      sonarr = {
        owner = "dawn";
      };
      lidarr = {
        owner = "dawn";
      };
      prowlarr = {
        owner = "dawn";
      };
      miniflux = {
        owner = "dawn";
      };
      paperless = {
        owner = "dawn";
      };
      dns-friends = {
        owner = "dawn";
      };
    };
  };
}
