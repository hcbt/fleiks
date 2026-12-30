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

      # The source the hooks and checks run against. `self.outPath` is the
      # flake's own tree, so `nix flake check` checks the files it evaluated.
      src = self.outPath;

      systems = [
        "x86_64-linux"
        "aarch64-linux"
        "aarch64-darwin"
      ];

      forAllSystems = f: lib.genAttrs systems (system: f nixpkgs.legacyPackages.${system});

      treefmtFor =
        pkgs:
        (treefmt-nix.lib.evalModule pkgs {
          projectRootFile = "flake.nix";
          programs.nixfmt.enable = true;
          programs.prettier.enable = true;
          settings.formatter.prettier.excludes = [ "flake.lock" ];
        }).config.build;

      hooksFor =
        pkgs:
        git-hooks.lib.${pkgs.stdenv.hostPlatform.system}.run {
          inherit src;
          hooks = {
            treefmt = {
              enable = true;
              packageOverrides.treefmt = (treefmtFor pkgs).wrapper;
            };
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

      pkgsFor =
        system:
        import nixpkgs {
          inherit system;
          config.allowUnfree = true;
          overlays = [ self.overlays.default ];
        };

      packagesFor =
        pkgs:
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
            xirp
            ;
        };
    in
    {
      overlays.default =
        final: _prev:
        lib.packagesFromDirectoryRecursive {
          inherit (final) callPackage;
          directory = ./pkgs;
        };

      formatter = forAllSystems (pkgs: (treefmtFor pkgs).wrapper);

      packages = lib.genAttrs systems (system: packagesFor (pkgsFor system));

      apps = lib.genAttrs systems (
        system:
        lib.mapAttrs (_: package: {
          type = "app";
          program = lib.getExe package;
        }) (packagesFor (pkgsFor system))
      );

      devShells = forAllSystems (pkgs: {
        default = pkgs.mkShell {
          # Installs the hooks below into .git/hooks on `nix develop`, so the
          # same hooks run locally and in `nix flake check`.
          inherit (hooksFor pkgs) shellHook;
          packages = [
            pkgs.curl
            pkgs.gh
            pkgs.git
            pkgs.nix
            (treefmtFor pkgs).wrapper
          ]
          ++ (hooksFor pkgs).enabledPackages;
        };
      });

      checks = forAllSystems (pkgs: {
        treefmt = (treefmtFor pkgs).check self;
        pre-commit = hooksFor pkgs;
      });
    };
}
