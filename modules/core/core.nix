{
  pkgs,
  inputs,
  lib,
  config,
  isLinux,
  isLive,
  ...
}:
let
  motd = pkgs.writeShellScriptBin "motd" (builtins.readFile ./motd.sh);
  bellum-sync = pkgs.writeShellScriptBin "bellum-sync" ''
    set -euo pipefail
    BELLUM="${config.secrets.values.ip}"
    ${builtins.readFile ./rsync.sh}
  '';
in
{
  imports = lib.optionals isLinux [
    ./user.nix
    ./sops.nix
  ];
  config = {
    catppuccin.cache.enable = true;
    time.timeZone = "Europe/Paris";
    nix = {
      package = pkgs.lixPackageSets.latest.lix;
      settings = {
        auto-optimise-store = true;
        experimental-features = [
          "nix-command"
          "flakes"
        ];
        system-features = [
          "nixos-test"
          "apple-virt"
        ];
        deprecated-features = [ "broken-string-indentation" ]; # https://github.com/TASEmulators/BizHawk/blob/master/Dist/launch-scripts.nix
        log-format = "multiline";
      };
      nixPath = [ "nixpkgs=${inputs.nixpkgs}" ];
    };
    nixpkgs = {
      config = {
        allowUnfree = true;
        problems.handlers."gtk+".broken = "warn"; # https://github.com/TASEmulators/BizHawk/issues/4884
      };
      overlays = [
        (final: prev: {
          pnpm_10_29_2 = final.pnpm_10; # https://github.com/NixOS/nixpkgs/issues/536623
          pnpm_9 = final.pnpm_10; # decky-loader use insecure
          inherit (prev.lixPackageSets.latest)
            nixpkgs-review
            nix-eval-jobs
            nix-fast-build
            colmena
            ;
        })
      ];
    };
    fonts.packages = with pkgs; [
      open-sans
      noto-fonts
      noto-fonts-color-emoji
      liberation_ttf
      roboto
      ubuntu-classic
    ];
    environment.systemPackages =
      (with pkgs; [
        nano
        nanorc
        wget
        openssl
        curl
        age
        htop
        jq
        fastfetch
        uwufetch
        cowsay
        lolcat
        p7zip
        unzip
        unrar
        file
        ffmpeg
        libwebp
      ])
      ++ [ motd ]
      ++ lib.optionals (isLinux || isLive) (
        with pkgs;
        [
          pciutils
          parted
          exfatprogs
        ]
      )
      ++ lib.optionals (isLinux && config.networking.hostName != "bellum") [ bellum-sync ];
    programs.zsh.enable = true;
  }
  // lib.optionalAttrs isLinux {
    networking.networkmanager.enable = true;
    i18n = {
      defaultLocale = "fr_FR.UTF-8";
      supportedLocales = lib.mkForce [
        "C.UTF-8/UTF-8"
        "fr_FR.UTF-8/UTF-8"
        "en_GB.UTF-8/UTF-8"
        "en_US.UTF-8/UTF-8"
      ];
    };
    console = {
      packages = [ pkgs.terminus_font ];
      font = "ter-v16n";
      keyMap = "fr";
    };
    services.fwupd.enable = true;
    security = {
      sudo.package = pkgs.sudo.override { withInsults = true; };
      pam.services = {
        login.fprintAuth = false;
        sudo.fprintAuth = false;
      };
    };
  };
}
