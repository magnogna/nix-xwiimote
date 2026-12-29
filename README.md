# nix-xwiimote

A Nix flake that packages the [xf86-input-xwiimote](https://github.com/xwiimote/xf86-input-xwiimote) driver and provides an optional NixOS module for configuring Nintendo Wii Remotes as X.Org input devices.

This project targets X.Org (X11). It is not a Wayland input plugin.

## Features

- Nix package for `xf86-input-xwiimote` version 0.5.
- NixOS module exposed as `nixosModules.default`.
- Declarative X.Org `InputClass` configuration.
- Separate mappings for normal and IR-pointer mode.
- Escape hatch for additional X.Org configuration lines.

## Status

This is an initial implementation. The derivation is based on a package that has been built in the original NixOS configuration, but this standalone flake and module have not yet been validated by a clean build or runtime test in this repository. Treat the interface as experimental until CI and hardware testing pass.

## Installation

Add the flake as an input:

```nix
{
  inputs.nix-xwiimote.url = "github:magnogna/nix-xwiimote";

  outputs = { self, nixpkgs, nix-xwiimote, ... }: {
    nixosConfigurations.example = nixpkgs.lib.nixosSystem {
      system = "x86_64-linux";
      modules = [
        nix-xwiimote.nixosModules.default
        ./configuration.nix
      ];
    };
  };
}
```

Enable it in your NixOS configuration:

```nix
{
  services.xwiimote = {
    enable = true;
    settings.motionSource = "ir";

    mapping = {
      A = "left-button";
      B = "right-button";
      Home = "KEY_F10";
    };
  };
}
```

Rebuild your system:

```sh
sudo nixos-rebuild switch --flake .#example
```

Bluetooth is enabled by the module using `lib.mkDefault`. The module also adds the `xwiimote` userspace tools to `environment.systemPackages`.

## Package-only use

The driver package is available independently of the NixOS module:

```sh
nix build github:magnogna/nix-xwiimote
```

The package is also exported as `packages.<system>.xf86-input-xwiimote`.

## Module options

### General

| Option | Type | Default | Description |
|---|---|---|---|
| `services.xwiimote.enable` | Boolean | `false` | Enable the driver and generated X.Org configuration. |
| `services.xwiimote.package` | Package | Package from this flake | Driver package to install. |
| `services.xwiimote.identifier` | String | `"Nintendo Wii Remote"` | X.Org InputClass identifier. |
| `services.xwiimote.matchProduct` | String | `"Nintendo Wii Remote"` | X.Org `MatchProduct` pattern. |

### Driver settings

`services.xwiimote.settings` accepts an attribute set. Attribute names are camelCase and translated to the option names understood by the upstream driver.

| Nix attribute | X.Org driver option | Purpose |
|---|---|---|
| `motionSource` | `MotionSource` | Motion source: `off`, `accelerometer`, `ir` or `MotionPlus`. |
| `device` | `Device` | Explicit input event device path. Avoid unless disabling hotplug is intentional. |
| `mpNormalization` | `MPNormalization` | MotionPlus normalization. |
| `mpCalibrationFactor` | `MPCalibrationFactor` | MotionPlus calibration factor. |
| `mpXAxis`, `mpYAxis`, `mpZAxis` | `MPXAxis`, etc. | MotionPlus axis remapping. |
| `mpXScale`, `mpYScale`, `mpZScale` | `MPXScale`, etc. | MotionPlus axis scaling. |
| `irAvgRadius` | `IRAvgRadius` | IR position averaging radius. |
| `irAvgMaxSamples` | `IRAvgMaxSamples` | Maximum IR samples to average. |
| `irAvgMinSamples` | `IRAvgMinSamples` | Minimum samples before applying the average. |
| `irAvgWeight` | `IRAvgWeight` | Weight of the averaged IR point. |
| `irKeymapExpirySecs` | `IRKeymapExpirySecs` | Delay before reverting to non-IR mappings. |

### Button mappings

`services.xwiimote.mapping` maps Wii Remote buttons to Linux input key/button names or the special values supported by the driver:

- `KEY_*` and `BTN_*` constants.
- `left-button`, `right-button`, `middle-button`.
- `none`, `off`, `0`, or `false` to disable a mapping.

Supported button attribute names are `Left`, `Right`, `Up`, `Down`, `A`, `B`, `Plus`, `Minus`, `Home`, `One` and `Two`.

`services.xwiimote.irMapping` provides the corresponding mappings used while the IR pointer is active.

### Additional X.Org options

`services.xwiimote.extraOptions` accepts a list of raw lines placed inside the generated `InputClass` section. This is an escape hatch for options not yet represented by the module. Each item must be a valid X.Org configuration line, for example:

```nix
services.xwiimote.extraOptions = [
  ''Option "SomeDriverOption" "value"''
];
```

## Important behavior and limitations

- The upstream driver recommends using X.Org `InputClass` for hotplug support.
- `MotionSource = "ir"` requires an infrared emitter visible to the Wii Remote.
- MotionPlus mode requires suitable hardware and calibration/normalization.
- IR mappings are used while the remote is pointed at the IR source; otherwise the regular mappings are used.
- The driver is an X.Org input driver and does not provide equivalent Wayland integration.
- Bluetooth pairing and device availability still depend on the host's Linux Bluetooth stack, kernel support and hardware.

## Troubleshooting

1. Confirm Bluetooth is enabled and the Wii Remote is paired/connected using the `xwiimote` tools.
2. Confirm the X.Org server is running. This driver is not loaded by Wayland compositors.
3. Inspect the X.Org log for driver-loading and `InputClass` matching errors.
4. Check the upstream driver manual and project documentation for supported mappings and MotionPlus/IR behavior.

## Upstream references

- [xf86-input-xwiimote source](https://github.com/xwiimote/xf86-input-xwiimote)
- [XWiimote project](https://github.com/dvdhrm/xwiimote)
- [X.Org xorg.conf manual](https://xorg.freedesktop.org/archive/X11R7.5/doc/man/man5/xorg.conf.5.html)

## License

The package expression and NixOS module in this repository are intended to use the MIT License. The upstream driver retains its own copyright and licensing terms. Verify the upstream license files and preserve all required notices before redistributing source or binary artifacts.
