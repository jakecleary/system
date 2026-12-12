{
  description = "System flake configuration";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-26.05-darwin";
    nixpkgs-unstable.url = "github:NixOS/nixpkgs/nixpkgs-unstable";

    nix-darwin = {
      url = "github:LnL7/nix-darwin/nix-darwin-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager = {
      url = "github:nix-community/home-manager/release-26.05";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    home-manager-unstable = {
      url = "github:nix-community/home-manager/master";
      inputs.nixpkgs.follows = "nixpkgs-unstable";
    };

    nix-homebrew = {
      url = "github:zhaofengli-wip/nix-homebrew";
    };

    homebrew-core = {
      url = "github:homebrew/homebrew-core";
      flake = false;
    };

    homebrew-cask = {
      url = "github:homebrew/homebrew-cask";
      flake = false;
    };

    homebrew-bundle = {
      url = "github:homebrew/homebrew-bundle";
      flake = false;
    };

    nix-colors.url = "github:misterio77/nix-colors";

    # Rex (prebuilt, stable channel). `nix flake update rex` to bump.
    rex = {
      url = "https://pkgs.superlogical.com/rex/nix/stable.tar.gz";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    home-manager,
    home-manager-unstable,
    homebrew-bundle,
    homebrew-cask,
    homebrew-core,
    nix-colors,
    nix-darwin,
    nix-homebrew,
    nixpkgs,
    nixpkgs-unstable,
    rex,
    self,
    ...
  }:
  let
    bio = import ./bio.nix;
    nixpkgsConfig = {
      allowUnfree = true;
    };

    # Build darwin flake using:
    # $ darwin-rebuild build --flake .#<host>
    # (or just `--flake .`, which picks the host by its LocalHostName)
    mkDarwin = { darwinModules ? [], homeModules ? [] }: nix-darwin.lib.darwinSystem {

      system = "aarch64-darwin";

      modules =
      [
        {
          nixpkgs.config = nixpkgsConfig;
        }

        { _module.args = { inherit nixpkgsConfig bio rex nixpkgs-unstable; }; }

        ./configuration.nix

        nix-homebrew.darwinModules.nix-homebrew
        {
          nix-homebrew = {
            enable = true;
            user = bio.system.username;
            enableRosetta = true;
            mutableTaps = false;
            taps = {
              "homebrew/homebrew-core" = homebrew-core;
              "homebrew/homebrew-cask" = homebrew-cask;
              "homebrew/homebrew-bundle" = homebrew-bundle;
            };
          };
        }

        # `home-manager` config
        home-manager.darwinModules.home-manager {
          home-manager.useGlobalPkgs = true;
          home-manager.useUserPackages = true;
          home-manager.users.${bio.system.username} = {
            imports = [ ./home-base.nix ./modules/home/programs/rex.nix ] ++ homeModules;
          };
          home-manager.extraSpecialArgs = { inherit nix-colors nixpkgs nixpkgs-unstable nixpkgsConfig bio rex; };
        }
      ] ++ darwinModules;
      inputs = { inherit nix-darwin nixpkgs nixpkgs-unstable; };
    };
  in
  {
    # MacBook Air: Rex app (client) + Tailscale app
    darwinConfigurations."air" = mkDarwin {
      darwinModules = [ ./configuration-personal.nix ./hosts/air/darwin.nix ];
      homeModules = [ ./home-personal.nix ./hosts/air/home.nix ];
    };

    # Mac mini: headless Rex server on the tailnet
    darwinConfigurations."mini" = mkDarwin {
      darwinModules = [ ./hosts/mini/darwin.nix ];
      homeModules = [ ./hosts/mini/home.nix ];
    };

    # Our own packages: `nix build .#t3code`, `nix run .#t3code -- serve`
    packages.aarch64-darwin = let pkgs = nixpkgs.legacyPackages.aarch64-darwin; in {
      t3code = pkgs.callPackage ./pkgs/t3code.nix { };
      t3code-app = pkgs.callPackage ./pkgs/t3code-app.nix { };
      codex = pkgs.callPackage ./pkgs/codex.nix { };
    };

    # Exported modules for use by other systems
    homeManagerModules.default = ./home-base.nix;
    darwinModules.configuration = ./configuration.nix;
  };
}
