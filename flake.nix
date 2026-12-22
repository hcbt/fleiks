{
  description = "hcbt package flakes";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixpkgs-unstable";
    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    git-hooks = {
      url = "github:cachix/git-hooks.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs =
    {
      self,
      nixpkgs,
      treefmt-nix,
      git-hooks,
      ...
    }:
    let
      inherit (nixpkgs) lib;
      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];
      forAllSystems = lib.genAttrs systems;

      treefmtConfig =
        pkgs:
        treefmt-nix.lib.evalModule pkgs {
          projectRootFile = "flake.nix";
          programs.nixfmt.enable = true;
          programs.prettier.enable = true;
          settings.formatter.prettier.excludes = [ "flake.lock" ];
        };
    in
    {
      overlays.default =
        final: _prev:
        lib.packagesFromDirectoryRecursive {
          inherit (final) callPackage;
          directory = ./pkgs;
        };

      packages = forAllSystems (
        system:
        let
          pkgs = import nixpkgs {
            inherit system;
            config.allowUnfree = true;
            overlays = [ self.overlays.default ];
          };
        in
        lib.filterAttrs (_: package: lib.meta.availableOn pkgs.stdenv.hostPlatform package) {
          inherit (pkgs)
            airjack
            airsnare
            buzz
            cdj3k-emu
            muse-code
            oh-my-pi
            rekordbox
            rbxport
            sogen
            steam
            xirp
            ;
        }
      );

      formatter = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        (treefmtConfig pkgs).config.build.wrapper
      );

      devShells = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          default = pkgs.mkShell {
            nativeBuildInputs = [ (treefmtConfig pkgs).config.build.wrapper ];
            buildInputs = with pkgs; [
              actionlint
              curl
              deadnix
              git
              gh
              markdownlint-cli2
              nix
              prek
              statix
              typos
              yamllint
            ];
          };
        }
      );

      checks = forAllSystems (
        system:
        let
          pkgs = nixpkgs.legacyPackages.${system};
        in
        {
          treefmt = (treefmtConfig pkgs).config.build.check self;
          pre-commit = git-hooks.lib.${pkgs.stdenv.hostPlatform.system}.run {
            src = ./.;
            hooks = {
              statix.enable = true;
              deadnix.enable = true;
              actionlint.enable = true;
              yamllint = {
                enable = true;
                settings.preset = "relaxed";
              };
              markdownlint-cli2 = {
                enable = true;
                settings.configuration.config.MD013 = false;
              };
              typos.enable = true;
            };
          };
        }
      );
    };
}
