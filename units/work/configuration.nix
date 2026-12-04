{ ... }:
{
  imports = [
    {
      home-manager.users.dawn = {
        imports = [
          ../../modules/gaming/gaming.home.nix
          ../../modules/vscode.home.nix
        ];
        home.stateVersion = "26.05";
      };
    }
  ];
  config = {
    networking.hostName = "work";
    users.users.dawn = {
      name = "auurore";
      home = "/Users/auurore";
    };
    security.pam.services.sudo_local.touchIdAuth = true;
    security.pam.services.sudo_local.reattach = true;
    nix.linux-builder = {
      enable = true;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
      ];
      config.boot.binfmt.emulatedSystems = [ "x86_64-linux" ];
      supportedFeatures = [
        "kvm"
        "benchmark"
        "big-parallel"
        "nixos-test"
      ];
    };
    launchd.daemons.linux-builder.serviceConfig = {
      StandardOutPath = "/var/log/darwin-builder.log";
      StandardErrorPath = "/var/log/darwin-builder.log";
    };
    system.stateVersion = 7;
  };
}
