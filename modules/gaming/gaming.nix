{
  pkgs,
  newpkgs,
  lib,
  inputs,
  ...
}:
{
  programs.steam = {
    enable = true;
    extraCompatPackages = [ pkgs.proton-ge-bin ];
    # extraPackages = [ pkgs.hidapi ];
    localNetworkGameTransfers.openFirewall = true; # Open ports in the firewall for Steam Local Network Game Transfers
  };
  environment =
    let
      bizhawk = pkgs.fetchFromGitHub {
        owner = "TASEmulators";
        repo = "BizHawk";
        tag = "2.11.1";
        hash = "sha256-2ZO5ncO4A+qcr6sRss0i+/7QNTciS/wsCjRBgaLHwlA=";
      };
    in
    {
      systemPackages = with pkgs; [
        dolphin-emu-primehack
        dolphin-emu
        azahar
        ppsspp
        (import bizhawk {
          system = pkgs.stdenv.hostPlatform.system;
        }).emuhawk-2_10-bin
        itch
        xrgears
        archipelago
        poptracker
        celeste64
        freeciv_qt
        uwuify
        mesa-demos
        # dusklight
        # shipwright
        (pkgs.callPackage ./ryubing-canary.nix { ryubingCanarySrc = inputs.ryubing-canary-src; })
        (newpkgs.callPackage ./eglantine.nix {
          eglantineSrc = inputs.eglantine-src;
        })
        (newpkgs.callPackage ./eglantine.nix {
          eglantineSrc = inputs.lichii-src;
          name = "lichii";
        })
      ];
      pathsToLink = [
        "/share/xdg-desktop-portal"
        "/share/applications"
      ];
    };
  hardware.xone.enable = true;

  specialisation."ValveSoftware Gamescope".configuration =
    let
      inherit (inputs.jovian-nixos.legacyPackages.${pkgs.stdenv.hostPlatform.system}) decky-loader;
    in
    {
      boot.kernelPackages = pkgs.linuxPackages_xanmod;
      home-manager.users.dawn = {
        home.file = {
          cef = {
            text = "";
            target = ".steam/steam/.cef-enable-remote-debugging";
          };
          pluginLoader = {
            source = "${decky-loader}/bin/decky-loader";
            executable = true;
            target = "homebrew/services/PluginLoader";
          };
        };
      };
      systemd.services.decky-loader = {
        unitConfig = {
          Description = "SteamDeck Plugin Loader";
          After = "network.target";
        };
        serviceConfig =
          let
            HOMEBREW_FOLDER = "/home/dawn/homebrew";
          in
          {
            Type = "simple";
            User = "root";
            Restart = "always";
            KillMode = "process";
            TimeoutStopSec = 15;
            ExecStart = "${HOMEBREW_FOLDER}/services/PluginLoader";
            WorkingDirectory = "${HOMEBREW_FOLDER}/services";
            Environment = [
              "UNPRIVILEGED_PATH=${HOMEBREW_FOLDER}"
              "PRIVILEGED_PATH=${HOMEBREW_FOLDER}"
              "LOG_LEVEL=INFO"
            ];
          };
        wantedBy = [ "multi-user.target" ];
      };

      services.desktopManager.plasma6.enable = lib.mkForce false;
      programs = {
        gamescope = {
          enable = true;
          capSysNice = false; # https://github.com/NixOS/nixpkgs/issues/523427
          # enableWsi = true; # HDR
        };
        steam.gamescopeSession.enable = true;
      };
      environment =
        let
          steamdeck = pkgs.writeShellScriptBin "steamdeck" (builtins.readFile ./gamescope.sh);
        in
        {
          systemPackages = [
            pkgs.mangohud
            steamdeck
            decky-loader
          ];
          loginShellInit = ''
            [[ "$(tty)" = "/dev/tty1" ]] && exec steamdeck
          '';
        };
    };
}
