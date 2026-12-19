{
  description = "Quickshell bar and development flake";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
  };

  outputs = {
    self,
    nixpkgs,
    treefmt-nix,
    ...
  }: let
    systems = ["x86_64-linux" "aarch64-linux"];
    forEachSystem = nixpkgs.lib.genAttrs systems;
    treefmtEval =
      forEachSystem (system:
        treefmt-nix.lib.evalModule nixpkgs.legacyPackages.${system} ./treefmt.nix);

    # Quickshell plus everything the bar shells out to.
    runtimeFor = pkgs:
      [(import ./quickshell.nix {inherit pkgs;})]
      ++ import ./runtime-packages.nix {inherit pkgs;};
  in {
    # Installable from a NixOS / home-manager flake.
    homeModules.default = import ./home-module.nix;
    homeManagerModules.default = self.homeModules.default;

    formatter = forEachSystem (system: treefmtEval.${system}.config.build.wrapper);

    checks = forEachSystem (system: {
      formatting = treefmtEval.${system}.config.build.check self;
    });

    devShells = forEachSystem (system: let
      pkgs = nixpkgs.legacyPackages.${system};
    in {
      default = pkgs.mkShellNoCC {
        packages = [pkgs.python3 pkgs.qt6.qtdeclarative] ++ runtimeFor pkgs;
      };
    });

    apps = forEachSystem (system: let
      pkgs = nixpkgs.legacyPackages.${system};
      runner = pkgs.writeShellApplication {
        name = "run-quickshell";
        runtimeInputs = runtimeFor pkgs;
        text = ''
          exec quickshell --path ${./src} "$@"
        '';
      };
    in {
      default = {
        type = "app";
        program = nixpkgs.lib.getExe runner;
      };
    });
  };
}
