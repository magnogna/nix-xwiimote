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
                fileSystems."/".device = "/dev/disk/by-label/nixos";
                fileSystems."/".fsType = "ext4";
                services.xserver.enable = true;
                services.xwiimote = {
                  enable = true;
                  settings = {
                    motionSource = "ir";
                    irAvgRadius = 12;
                  };
                  mapping.A = "left-button";
                  irMapping.A = "KEY_ENTER";
                };
              })
            ];
          };

          moduleAssertions = builtins.filter
            (assertion: pkgs.lib.hasPrefix "services.xwiimote." assertion.message)
            testSystem.config.assertions;

          generatedInputClass = pkgs.writeText "xwiimote-input-class.conf"
            (assert builtins.all (assertion: assertion.assertion) moduleAssertions;
              builtins.concatStringsSep "\n"
                testSystem.config.services.xserver.inputClassSections);

          invalidSettingsSystem = nixpkgs.lib.nixosSystem {
            inherit system;
            modules = [
              self.nixosModules.default
              ({ ... }: {
                fileSystems."/".device = "/dev/disk/by-label/nixos";
                fileSystems."/".fsType = "ext4";
                services.xserver.enable = true;
                services.xwiimote = {
                  enable = true;
                  settings.notARealOption = "invalid";
                };
              })
            ];
          };

          invalidMappingSystem = nixpkgs.lib.nixosSystem {
            inherit system;
            modules = [
              self.nixosModules.default
              ({ ... }: {
                fileSystems."/".device = "/dev/disk/by-label/nixos";
                fileSystems."/".fsType = "ext4";
                services.xserver.enable = true;
                services.xwiimote = {
                  enable = true;
                  mapping.NotAButton = "KEY_ENTER";
                };
              })
            ];
          };

          invalidSettingsRejected = builtins.any
            (assertion:
              assertion.message == "services.xwiimote.settings contains an unsupported driver option."
              && !assertion.assertion)
            invalidSettingsSystem.config.assertions;

          invalidMappingRejected = builtins.any
            (assertion:
              assertion.message == "services.xwiimote mappings contain an unsupported Wii Remote button name."
              && !assertion.assertion)
            invalidMappingSystem.config.assertions;
        in
        {
          package = self.packages.${system}.default;

          module-evaluation = pkgs.runCommand "xwiimote-module-evaluation" {} ''
            test -s ${generatedInputClass}
            grep -q 'Driver "xwiimote"' ${generatedInputClass}
            grep -q 'Option "Ignore" "off"' ${generatedInputClass}
            grep -q 'Option "MotionSource" "ir"' ${generatedInputClass}
            grep -q 'Option "IRAvgRadius" "12"' ${generatedInputClass}
            grep -q 'Option "MapA" "left-button"' ${generatedInputClass}
            grep -q 'Option "MapIRA" "KEY_ENTER"' ${generatedInputClass}
            grep -q 'Nintendo Wii Remote Classic Controller Whitelist' ${generatedInputClass}
            grep -q 'MatchProduct "Nintendo Wii Remote Classic Controller"' ${generatedInputClass}
            grep -q 'Driver "evdev"' ${generatedInputClass}
            grep -q 'Nintendo Wii Remote Pro Controller Whitelist' ${generatedInputClass}
            cp ${generatedInputClass} $out
          '';

          module-validation = pkgs.runCommand "xwiimote-module-validation" {} ''
            test "${if invalidSettingsRejected then "true" else "false"}" = true
            test "${if invalidMappingRejected then "true" else "false"}" = true
            touch $out
          '';
        });
    };
}
