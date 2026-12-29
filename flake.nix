{
  description = "Nix flake for the xf86-input-xwiimote driver and NixOS integration";

  inputs.nixpkgs.url = "github:NixOS/nixpkgs/nixos-unstable";

  outputs = { self, nixpkgs }:
    let
      systems = [ "x86_64-linux" "aarch64-linux" ];
      forAllSystems = nixpkgs.lib.genAttrs systems;
    in
    {
      packages = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };
        in
        {
          default = pkgs.callPackage ./packages/xf86-input-xwiimote.nix {};
          xf86-input-xwiimote = self.packages.${system}.default;
        });

      nixosModules.default = import ./modules/nixos/wiimote.nix;
      nixosModules.wiimote = self.nixosModules.default;

      checks = forAllSystems (system: {
        package = self.packages.${system}.default;
      });
    };
}
