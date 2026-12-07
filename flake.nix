{
  description = "nix-inventory";
  inputs = {
    oldpkgs.url = "https://channels.nixos.org/nixos-25.05/nixexprs.tar.xz";
    nixpkgs.url = "https://channels.nixos.org/nixos-26.05/nixexprs.tar.zst";
    newpkgs.url = "https://channels.nixos.org/nixos-unstable/nixexprs.tar.zst";
    darwinpkgs.url = "https://channels.nixos.org/nixpkgs-26.05-darwin/nixexprs.tar.zst";
    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    plasma-manager = {
      url = "github:nix-community/plasma-manager";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };
    nix-darwin = {
      url = "github:nix-darwin/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "darwinpkgs";
    };
    nixos-hardware = {
      url = "github:NixOS/nixos-hardware/master";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    catppuccin = {
      url = "github:catppuccin/nix/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    sops-nix = {
      url = "github:Mic92/sops-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    jovian-nixos = {
      url = "github:Jovian-Experiments/Jovian-NixOS";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:nix-community/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak/latest";
    mrchromebox-scripts = {
      url = "github:MrChromebox/scripts";
      flake = false;
    };
    ryubing-canary-src = {
      url = "git+https://git.ryujinx.app/projects/Ryubing.git?ref=refs/heads/master&shallow=1";
      flake = false;
    };
    eglantine-src = {
      url = "github:Djihads80/Eglantine/nx2";
      flake = false;
    };
    lichii-src = {
      url = "github:zortos293/Lichii/nx2";
      flake = false;
    };
  };
  outputs =
    {
      nixpkgs,
      oldpkgs,
      newpkgs,
      darwinpkgs,
      ...
    }@inputs:
    let
      inherit (nixpkgs) lib;
      myLibs = import ./lib/default.nix {
        inherit lib;
      };

      metaUnits = builtins.mapAttrs (
        name: _:
        let
          metaPath = ./units/${name}/meta.nix;
        in
        if builtins.pathExists metaPath then
          import metaPath
        else
          {
            isLinux = true;
          }
      ) (builtins.readDir ./units);

      mkSystem =
        {
          unit,
          isLinux ? false,
          isDarwin ? false,
          isLive ? false,
        }:
        let
          system = if isDarwin then "aarch64-darwin" else "x86_64-linux";
          specialArgs = {
            inherit
              inputs
              myLibs
              isLinux
              isDarwin
              isLive
              ;
            oldpkgs = import oldpkgs {
              inherit system;
            };
            darwinpkgs = import darwinpkgs {
              inherit system;
            };
            newpkgs = import newpkgs {
              inherit system;
            };
          };
        in
        (if isDarwin then inputs.nix-darwin.lib.darwinSystem else lib.nixosSystem) {
          inherit system;
          inherit specialArgs;
          modules = [
            ./modules/core/core.nix
            ./units/${unit}/configuration.nix
            {
              home-manager = {
                useGlobalPkgs = true;
                useUserPackages = true;
                backupFileExtension = "backup";
                overwriteBackup = true;
                sharedModules = [
                  inputs.catppuccin.homeModules.catppuccin
                  ./modules/core/core.home.nix
                ]
                ++ lib.optionals (isLinux || isLive) [
                  inputs.plasma-manager.homeModules.plasma-manager
                  inputs.nix-flatpak.homeManagerModules.nix-flatpak
                ];
                extraSpecialArgs = specialArgs;
              };
            }
          ]
          ++ (
            [
              ./modules/core/options.nix
            ]
            ++ lib.optionals isDarwin [
              inputs.home-manager.darwinModules.home-manager
              inputs.nix-index-database.darwinModules.nix-index
            ]
            ++ lib.optionals isLinux [
              inputs.sops-nix.nixosModules.sops
              ./units/${unit}/hardware-configuration.nix
            ]
            ++ lib.optionals (isLinux || isLive) [
              inputs.home-manager.nixosModules.home-manager
              inputs.nix-index-database.nixosModules.nix-index
              inputs.catppuccin.nixosModules.catppuccin
            ]
          );
        };
      forAllSystems = lib.genAttrs [
        "x86_64-linux"
        "aarch64-darwin"
      ];
    in
    {
      nixosConfigurations =
        let
          metaLinux = myLibs.filterSetOfSetByNameBool "isLinux" metaUnits;
          metaLive = myLibs.filterSetOfSetByNameBool "isLive" metaUnits;
        in
        builtins.mapAttrs (
          unit: meta:
          mkSystem {
            inherit unit;
            isLinux = meta ? isLinux;
            isLive = meta ? isLive;
          }
        ) (metaLinux // metaLive);

      darwinConfigurations =
        let
          metaDarwin = myLibs.filterSetOfSetByNameBool "isDarwin" metaUnits;
        in
        builtins.mapAttrs (
          unit: meta:
          mkSystem {
            inherit unit;
            isDarwin = meta ? isDarwin;
          }
        ) metaDarwin;
      devShells.x86_64-linux.default = nixpkgs.legacyPackages.x86_64-linux.mkShell {
        buildInputs = with nixpkgs.legacyPackages.x86_64-linux; [
          nano
          nanorc
          wget
          openssl
          curl
          age
          htop
          parted
          fastfetch
          p7zip
          unzip
          file
          sops
          python3
          pre-commit
          nixfmt
          statix
          deadnix
        ];
      };
      # formatter = forAllSystems (system: nixpkgs.legacyPackages.${system}.nixfmt);
      apps = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
          ryubingCanary = pkgs.callPackage ./modules/gaming/ryubing-canary.nix {
            ryubingCanarySrc = inputs.ryubing-canary-src;
          };
          mkApp = name: description: runtimeInputs: text: {
            type = "app";
            program = "${pkgs.writeShellApplication { inherit name runtimeInputs text; }}/bin/${name}";
            meta.description = description;
          };
        in
        {
          lint = mkApp "lint" "Check nix files with statix" [ pkgs.statix ] "statix check";
          fix = mkApp "fix" "Fix nix files with statix" [ pkgs.statix ] "statix fix";
          pre-commit-install = mkApp "pre-commit-install" "Install pre-commit hooks" [
            pkgs.pre-commit
          ] "pre-commit install --install-hooks";
          pre-commit-run = mkApp "pre-commit-run" "Run pre-commit on all files" [
            pkgs.pre-commit
          ] "pre-commit run --all-files";
          fetch-ryubing-canary-deps =
            mkApp "fetch-ryubing-canary-deps" "Regenerate ryubing-canary-deps.json" [ ]
              "exec ${ryubingCanary.passthru.fetch-deps} \"$PWD/modules/gaming/ryubing-canary-deps.json\"";
        }
      );
    };
}
