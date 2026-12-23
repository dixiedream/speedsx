{
  description = "SpeedSX — Roland SPD-SX configuration editor";

  inputs = {
    nixpkgs.url = "github:NixOS/nixpkgs/nixos-24.05";
    zig.url = "github:mitchellh/zig-overlay";
    zig.inputs.nixpkgs.follows = "nixpkgs";
  };

  outputs = { self, nixpkgs, zig }: let
    systems = [
      "x86_64-linux"
      "aarch64-linux"
      "x86_64-darwin"
      "aarch64-darwin"
    ];
    forAllSystems = nixpkgs.lib.genAttrs systems (system: let
      pkgs = nixpkgs.legacyPackages.${system};
      zig_pkg = zig.packages.${system}."0.17.0";
    in {
      devShells.default = import ./nix/devShell.nix {
        inherit pkgs;
        zig = zig_pkg;
      };
    });
  in
    forAllSystems;
}