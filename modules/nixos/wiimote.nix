{ config, lib, pkgs, ... }:

let
  cfg = config.services.xwiimote;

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

  validButtons = [
    "Left"
    "Right"
    "Up"
    "Down"
    "A"
    "B"
    "Plus"
    "Minus"
    "Home"
    "One"
    "Two"
  ];

  renderOption = name: value:
    ''Option "${name}" "${toString value}"'';

  knownSettings = lib.filterAttrs
    (name: _: builtins.hasAttr name driverOptions)
    cfg.settings;

  settingsLines = lib.mapAttrsToList
    (name: value: renderOption driverOptions.${name} value)
    knownSettings;

  mappingLines = lib.mapAttrsToList
    (name: value: renderOption "Map${name}" value)
    cfg.mapping;

  irMappingLines = lib.mapAttrsToList
    (name: value: renderOption "MapIR${name}" value)
    cfg.irMapping;

  inputClassLines = [
    ''Identifier "${cfg.identifier}"''
    ''MatchProduct "${cfg.matchProduct}"''
    ''MatchDevicePath "${cfg.matchDevicePath}"''
    ''Option "Ignore" "off"''
    ''Driver "xwiimote"''
  ] ++ settingsLines ++ mappingLines ++ irMappingLines ++ cfg.extraOptions;

  # These extension devices are not handled by xf86-input-xwiimote. Keep the
  # upstream evdev fallback rules so the broad Wii Remote product match does
  # not claim Classic and Pro Controllers.
  unsupportedControllerInputClasses = [
    ''
      Identifier "Nintendo Wii Remote Classic Controller Whitelist"
      MatchProduct "Nintendo Wii Remote Classic Controller"
      MatchDevicePath "/dev/input/event*"
      Option "Ignore" "off"
      Driver "evdev"
    ''
    ''
      Identifier "Nintendo Wii Remote Pro Controller Whitelist"
      MatchProduct "Nintendo Wii Remote Pro Controller"
      MatchDevicePath "/dev/input/event*"
      Option "Ignore" "off"
      Driver "evdev"
    ''
  ];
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
      description = "Identifier written to the generated X.Org InputClass section.";
    };

    matchProduct = lib.mkOption {
      type = lib.types.str;
      default = "Nintendo Wii Remote";
      description = "X.Org MatchProduct pattern used to select Wii Remote input devices.";
    };

    matchDevicePath = lib.mkOption {
      type = lib.types.str;
      default = "/dev/input/event*";
      description = "X.Org MatchDevicePath pattern used to select input event devices.";
    };

    settings = lib.mkOption {
      type = lib.types.attrsOf
        (lib.types.oneOf [ lib.types.str lib.types.int ]);
      default = {};
      example = {
        motionSource = "ir";
        irAvgRadius = 10;
      };
      description = ''
        Driver-specific X.Org options. Supported attribute names are
        motionSource, device, mpNormalization, mpCalibrationFactor, mpXAxis,
        mpXScale, mpYAxis, mpYScale, mpZAxis, mpZScale, irAvgRadius,
        irAvgMaxSamples, irAvgMinSamples, irAvgWeight and irKeymapExpirySecs.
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
      description = ''
        Standard Wii Remote button mappings. Values are Linux input key/button
        names (KEY_* or BTN_*), left-button, right-button, middle-button, none,
        off, 0 or false.
      '';
    };

    irMapping = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = {};
      example = {
        A = "KEY_ENTER";
        B = "KEY_ESC";
      };
      description = ''
        Button mappings used while the IR pointer is active. The same button
        names and mapping values as services.xwiimote.mapping are supported.
      '';
    };

    extraOptions = lib.mkOption {
      type = lib.types.listOf lib.types.lines;
      default = [];
      example = [ ''Option "SomeFutureOption" "value"'' ];
      description = ''
        Additional raw lines inserted into the generated X.Org InputClass
        section. Each item must be valid X.Org configuration text.
      '';
    };

    installTools = lib.mkOption {
      type = lib.types.bool;
      default = true;
      description = "Whether to install the xwiimote userspace tools.";
    };

    toolsPackage = lib.mkOption {
      type = lib.types.package;
      default = pkgs.xwiimote;
      defaultText = lib.literalExpression "pkgs.xwiimote";
      description = "Package providing the xwiimote userspace tools.";
    };
  };

  config = lib.mkIf cfg.enable {
    assertions = [
      {
        assertion = config.services.xserver.enable;
        message = "services.xwiimote.enable requires services.xserver.enable = true.";
      }
      {
        assertion = builtins.all
          (name: builtins.hasAttr name driverOptions)
          (builtins.attrNames cfg.settings);
        message = "services.xwiimote.settings contains an unsupported driver option.";
      }
      {
        assertion = builtins.all
          (name: builtins.elem name validButtons)
          (builtins.attrNames cfg.mapping ++ builtins.attrNames cfg.irMapping);
        message = "services.xwiimote mappings contain an unsupported Wii Remote button name.";
      }
    ];

    services.xserver.modules = [ cfg.package ];
    services.xserver.inputClassSections =
      [ (lib.concatStringsSep "\n" inputClassLines) ]
      ++ unsupportedControllerInputClasses;

    environment.systemPackages = lib.optionals cfg.installTools [
      cfg.toolsPackage
    ];
  };
}
