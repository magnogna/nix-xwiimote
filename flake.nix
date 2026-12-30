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

      checks = forAllSystems (system:
        let
          pkgs = import nixpkgs { inherit system; };

          testSystem = nixpkgs.lib.nixosSystem {
            inherit system;
            modules = [
              self.nixosModules.default
              ({ ... }: {
                services.xserver.enable = true;
                services.xwiimote = {
                  enable = true;
                  settings = {
                    motionSource = "ir";
                    irAvgRadius = 12;
                    irAvgMaxSamples = 8;
                    irAvgMinSamples = 4;
                    irAvgWeight = 3;
                  };
                  mapping.A = "left-button";
                  irMapping.A = "KEY_ENTER";
                };
              })
            ];
          };

          generatedInputClass = pkgs.writeText "xwiimote-input-class.conf"
            (builtins.concatStringsSep "\n"
              testSystem.config.services.xserver.inputClassSections);
        in
        {
          package = self.packages.${system}.default;

          module-evaluation = pkgs.runCommand "xwiimote-module-evaluation" {} ''
            test -s ${generatedInputClass}
            grep -q 'Driver "xwiimote"' ${generatedInputClass}
            grep -q 'Option "Ignore" "off"' ${generatedInputClass}
            grep -q 'Option "MotionSource" "ir"' ${generatedInputClass}
            grep -q 'Option "IRAvgRadius" "12"' ${generatedInputClass}
            grep -q 'Option "IRAvgMaxSamples" "8"' ${generatedInputClass}
            grep -q 'Option "IRAvgMinSamples" "4"' ${generatedInputClass}
            grep -q 'Option "IRAvgWeight" "3"' ${generatedInputClass}
            grep -q 'Option "MapA" "left-button"' ${generatedInputClass}
            grep -q 'Option "MapIRA" "KEY_ENTER"' ${generatedInputClass}
            grep -q 'Nintendo Wii Remote Classic Controller Whitelist' ${generatedInputClass}
            grep -q 'MatchProduct "Nintendo Wii Remote Classic Controller"' ${generatedInputClass}
            grep -q 'Driver "evdev"' ${generatedInputClass}
            grep -q 'Nintendo Wii Remote Pro Controller Whitelist' ${generatedInputClass}
            cp ${generatedInputClass} $out
          '';
        });
    };
}
