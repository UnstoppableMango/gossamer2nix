{
  description = "A Nix builder for Gossamer";

  nixConfig = {
    extra-substituters = [
      "https://unstoppablemango.cachix.org"
      "https://fenix.cachix.org"
    ];
    extra-trusted-public-keys = [
      "unstoppablemango.cachix.org-1:m7uEI6X1Ov8DyFWJQX4WsRFRWFuzRW5c/Xms8ZaP74U="
      "fenix.cachix.org-1:ecJhr+RdYEdcVgUkjruiYhjbBloIEGov7bos90cZi0Q="
    ];
  };

  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";
    systems.url = "github:UnstoppableMango/nix-systems";
    crane.url = "github:ipetkov/crane";

    mangopkgs = {
      url = "github:unmango/pkgs";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.systems.follows = "systems";
      inputs.flake-parts.follows = "flake-parts";
      inputs.treefmt-nix.follows = "treefmt-nix";
    };

    flake-parts = {
      url = "github:hercules-ci/flake-parts";
      inputs.nixpkgs-lib.follows = "nixpkgs";
    };

    treefmt-nix = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    fenix = {
      url = "github:nix-community/fenix";
      inputs.nixpkgs.follows = "nixpkgs";
    };

    mangonix = {
      url = "github:UnstoppableMango/nix";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.flake-parts.follows = "flake-parts";
      inputs.treefmt-nix.follows = "treefmt-nix";
      inputs.systems.follows = "systems";
    };
  };

  outputs =
    inputs@{ flake-parts, ... }:
    flake-parts.lib.mkFlake { inherit inputs; } {
      systems = import inputs.systems;
      imports = with inputs; [
        mangonix.flakeModules.ci
        systems.flakeModule or { }
        treefmt-nix.flakeModule
      ];

      perSystem =
        {
          inputs',
          pkgs,
          system,
          ...
        }:
        let
          gossamerPkgs = import ./nix { inherit pkgs; };
          rustToolchain = inputs'.fenix.packages.stable.toolchain;

          craneLib = import ./nix/rust.nix {
            inherit rustToolchain;
            craneLib = inputs.crane.mkLib pkgs;
          };

          gossamer2nix = craneLib.buildPackage {
            src = craneLib.cleanCargoSource ./.;
          };
        in
        {
          _module.args.pkgs = import inputs.nixpkgs {
            inherit system;
            overlays = with inputs; [
              mangopkgs.overlays.default
            ];
          };

          packages = {
            inherit gossamer2nix;
            default = gossamer2nix;
          };

          checks = import ./nix/checks.nix {
            inherit (gossamerPkgs) buildGossamerApplication;
            inherit (pkgs) gossamer runCommand;
          };

          devShells.default = pkgs.mkShellNoCC {
            packages =
              (with pkgs; [
                gnumake
                gossamer
                nixfmt
              ])
              ++ [ rustToolchain ];
          };

          treefmt.programs = {
            nixfmt.enable = true;
            rustfmt.enable = true;
          };
        };
    };
}
