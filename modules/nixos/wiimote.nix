{ config, lib, pkgs, ... }:

let
  cfg = config.services.xwiimote;

  driverPackage = cfg.package;

  # X.Org InputClass options are strings. Keep the module interface in
  # camelCase and translate option names to the driver's exact spelling.
  driverOptions = {
    motionSource = "MotionSource";
    device = "Device";
    mpNormalization = "MPNormalization";
    mpCalibrationFactor = "MPCalibrationFactor";
    mpXAxis = "MPXAxis";
    mpXScale = "MPXScale";
    mpYAxis = "MPYAxis";
    mpYScale = "MPYScale";
    mpZAxis = "MPZAxis";
    mpZScale = "MPZScale";
    irAvgRadius = "IRAvgRadius";
    irAvgMaxSamples = "IRAvgMaxSamples";
    irAvgMinSamples = "IRAvgMinSamples";
    irAvgWeight = "IRAvgWeight";
    irKeymapExpirySecs = "IRKeymapExpirySecs";
  };

  renderOption = name: value:
    ''Option "${name}" "${toString value}"'';

  renderedDriverOptions =
    lib.mapAttrsToList
      (name: xorgName: lib.optionalAttrs (cfg.settings ? ${name}) {}) driverOptions;

  settingsLines =
    lib.mapAttrsToList
      (name: value: renderOption driverOptions.${name} value)
      cfg.settings;

  mappingLines =
    lib.mapAttrsToList
      (name: value: renderOption "Map${name}" value)
      cfg.mapping;

  irMappingLines =
    lib.mapAttrsToList
      (name: value: renderOption "MapIR${name}" value)
      cfg.irMapping;

  inputClass = ''
    Section "InputClass"
      Identifier "${cfg.identifier}"
      MatchProduct "${cfg.matchProduct}"
      Driver "xwiimote"
      ${lib.concatStringsSep "\n  " (settingsLines ++ mappingLines ++ irMappingLines)}
      ${lib.concatStringsSep "\n  " cfg.extraOptions}
    EndSection
  '';
in
{
  options.services.xwiimote = {
    enable = lib.mkEnableOption "X.Org input support for Nintendo Wii Remotes";

    package = lib.mkOption {
      type = lib.types.package;
      default = pkgs.callPackage ../../packages/xf86-input-xwiimote.nix {};
      defaultText = lib.literalExpression "pkgs.callPackage ./packages/xf86-input-xwiimote.nix {}";
      description = "The xf86-input-xwiimote driver package.";
    };

    identifier = lib.mkOption {
      type = lib.types.str;
      default = "Nintendo Wii Remote";
      description = "X.Org InputClass Identifier.";
    };

    matchProduct = lib.mkOption {
      type = lib.types.str;
      default = "Nintendo Wii Remote";
      description = "X.Org MatchProduct pattern used to select Wii Remotes.";
    };

    settings = lib.mkOption {
      type = lib.types.attrsOf (lib.types.oneOf [ lib.types.str lib.types.int lib.types.bool ]);
      default = {
        motionSource = "off";
      };
      example = {
        motionSource = "ir";
        irAvgRadius = 10;
      };
      description = ''
        Driver-specific X.Org options. Supported keys include motionSource,
        device, mpNormalization, mpCalibrationFactor, mpXAxis, mpXScale,
        mpYAxis, mpYScale, mpZAxis, mpZScale, irAvgRadius, irAvgMaxSamples,
        irAvgMinSamples, irAvgWeight and irKeymapExpirySecs.
      '';
    };

    mapping = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = {};
      example = {
        A = "left-button";
        B = "right-button";
        Home = "KEY_F10";
      };
      description = "Mappings for the standard Wii Remote buttons.";
    };

    irMapping = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = {};
      example = {
        A = "KEY_ENTER";
        B = "KEY_ESC";
      };
      description = "Mappings used while the IR pointer is active.";
    };

    extraOptions = lib.mkOption {
      type = lib.types.listOf lib.types.str;
      default = [];
      example = [ ''Option "SomeFutureOption" "value"'' ];
      description = "Additional raw lines inside the generated InputClass section.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = builtins.all (name: builtins.hasAttr name driverOptions)
          (builtins.attrNames cfg.settings);
        message = "services.xwiimote.settings contains an unsupported option name.";
      }
      {
        assertion = builtins.all
          (name: builtins.elem name [ "Left" "Right" "Up" "Down" "A" "B" "Plus" "Minus" "Home" "One" "Two" ])
          (builtins.attrNames cfg.mapping ++ builtins.attrNames cfg.irMapping);
        message = "services.xwiimote mappings must use supported Wii Remote button names.";
      }
    ];

    services.xserver.modules = [ driverPackage ];
    services.xserver.inputClassSections = [ inputClass ];

    hardware.bluetooth.enable = lib.mkDefault true;
    hardware.bluetooth.powerOnBoot = lib.mkDefault true;

    environment.systemPackages = [ pkgs.xwiimote ];
  };
}
