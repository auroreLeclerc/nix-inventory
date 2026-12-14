{
  inputs,
  pkgs,
  lib,
  config,
  ...
}:
let
  secrets = config.secrets.values;
in
{
  imports = [
    ../../modules/zfs.nix
    inputs.nixos-hardware.nixosModules.common-cpu-amd
    inputs.nixos-hardware.nixosModules.common-cpu-amd-pstate
    inputs.nixos-hardware.nixosModules.common-cpu-amd-zenpower
    # inputs.nixos-hardware.nixosModules.common-gpu-amd
    inputs.nixos-hardware.nixosModules.common-gpu-intel
    {
      home-manager.users.dawn = {
        imports = [
          ../../modules/podman/homelab.home.nix
        ];
      };
    }
  ];
  hardware.intelgpu.driver = "xe";

  networking = {
    hostId = "6dec770a";
    hostName = "bellum";
    networkmanager.enable = true;
    firewall = {
      enable = true;
      allowedUDPPorts = [ 51820 ];
    };
    nat = {
      enable = true;
      externalInterface = "enp10s0";
    };
  };

  services = {
    fail2ban = {
      enable = true;
      maxretry = 1;
      bantime = "4w";
      bantime-increment.enable = true;
      ignoreIP =
        let
          inherit (secrets) ip;
        in
        lib.mkIf (ip != "") [ ip ];
    };
    openssh = {
      enable = true;
      settings = {
        PasswordAuthentication = false;
        AllowUsers = [ "dawn" ];
        PermitRootLogin = "no";
      };
    };
    cron = {
      enable = true;
      systemCronJobs =
        let
          secrets = config.secrets.values;
        in
        [
          "0 * * * * curl -fsS -m 10 --retry 5 -o /dev/null https://hc-ping.com/${secrets.hcping}"
          "0 * * * * podman inspect --format='{{.State.Health.Status}}' minecraft-server 2>/dev/null && curl -fsS -m 10 --retry 5 -o /dev/null https://hc-ping.com/${secrets.hcping_minecraft}"
        ];
    };
  };

  nix.gc = {
    automatic = true;
    dates = "weekly";
    options = "--delete-older-than 14d";
  };
  system.autoUpgrade = {
    enable = true;
    dates = "weekly";
    flake = "github:auroreLeclerc/nix-inventory/";
    flags = [
      "--upgrade-all"
      "--impure"
    ];
  };

  # Enable CUPS to print documents.
  # services.printing.enable = true;

  environment.systemPackages = with pkgs; [
    lm_sensors
    intel-gpu-tools
  ]; # TODO: kexec-tools

  # This option defines the first version of NixOS you have installed on this particular machine,
  # and is used to maintain compatibility with application data (e.g. databases) created on older NixOS versions.
  #
  # Most users should NEVER change this value after the initial install, for any reason,
  # even if you've upgraded your system to a new NixOS release.
  #
  # This value does NOT affect the Nixpkgs version your packages and OS are pulled from,
  # so changing it will NOT upgrade your system - see https://nixos.org/manual/nixos/stable/#sec-upgrading for how
  # to actually do that.
  #
  # This value being lower than the current NixOS release does NOT mean your system is
  # out of date, out of support, or vulnerable.
  #
  # Do NOT change this value unless you have manually inspected all the changes it would make to your configuration,
  # and migrated your data accordingly.
  #
  # For more information, see `man configuration.nix` or https://nixos.org/manual/nixos/stable/options#opt-system.stateVersion .
  system.stateVersion = "26.05"; # Did you read the comment?
}
