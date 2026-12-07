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
        mode = "0440";
        owner = "dawn";
      };
      ip = {
        mode = "0440";
        owner = "dawn";
      };
      dns = {
        mode = "0440";
        owner = "dawn";
      };
      duck = {
        mode = "0440";
        owner = "dawn";
      };
      jellyfin = {
        mode = "0440";
        owner = "dawn";
      };
      radarr = {
        mode = "0440";
        owner = "dawn";
      };
      sonarr = {
        mode = "0440";
        owner = "dawn";
      };
      lidarr = {
        mode = "0440";
        owner = "dawn";
      };
      prowlarr = {
        mode = "0440";
        owner = "dawn";
      };
      miniflux = {
        mode = "0440";
        owner = "dawn";
      };
      paperless = {
        mode = "0440";
        owner = "dawn";
      };
      dns-friends = {
        mode = "0440";
        owner = "dawn";
      };
    };
  };
}
