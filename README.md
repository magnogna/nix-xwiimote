# nix-xwiimote

A Nix flake that packages the [xf86-input-xwiimote](https://github.com/xwiimote/xf86-input-xwiimote) driver and provides an optional NixOS module for configuring Nintendo Wii Remotes as X.Org input devices.

This project targets X.Org (X11). It is not a Wayland input plugin.

## Features

- Nix package for `xf86-input-xwiimote` 0.5, pinned to an immutable upstream Git revision.
- NixOS module exported as `nixosModules.default`.
- Declarative X.Org `InputClass` configuration.
- Upstream-compatible evdev fallback rules for Classic and Pro Controllers.
- Separate standard and IR-mode button mappings.
- Configurable driver options and an escape hatch for additional X.Org lines.
- Optional installation of the upstream `xwiimote` userspace tools.

## Status

The package and module are integrated and covered by CI builds and NixOS module evaluation, including IR averaging and button-mapping options. Runtime behaviour should still be validated with the specific Wii Remote, Bluetooth adapter and X.Org setup in use.

## IR pointer stabilization

The pinned upstream driver already implements IR point tracking and temporal averaging. Its default parameters are:

| Driver option | Default | Purpose |
|---|---:|---|
| `IRAvgRadius` | `10` | Maximum distance for continuing the current averaging window. |
| `IRAvgMaxSamples` | `8` | Maximum number of samples retained in the running average. |
| `IRAvgMinSamples` | `4` | Minimum samples before the averaged position influences the cursor. |
| `IRAvgWeight` | `3` | Weight of the averaged position relative to the current sample. |

These values are upstream defaults, not a hardware-calibrated preset. Start with them, then tune only after observing cursor stability and responsiveness on the actual setup. The project deliberately does not add a One Euro filter at this stage. It should be considered only if real-device testing shows that upstream averaging cannot reduce jitter without introducing unacceptable pointer lag.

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

Enable X.Org and the module in your NixOS configuration:

```nix
{
  services.xserver.enable = true;

  hardware.bluetooth.enable = true;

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

Bluetooth is deliberately not enabled or configured automatically by this module. Configure Bluetooth according to your system's needs.

Rebuild your system:

```sh
sudo nixos-rebuild switch --flake .#example
```

## Package-only use

Build the driver without enabling the NixOS module:

```sh
nix build github:magnogna/nix-xwiimote
```

The package is also exported as `packages.<system>.xf86-input-xwiimote`.

## Module options

### General options

| Option | Type | Default | Description |
|---|---|---|---|
| `services.xwiimote.enable` | Boolean | `false` | Enable the driver and generated X.Org InputClass configuration. |
| `services.xwiimote.package` | Package | Package built by this flake | Driver package installed in the X.Org module path. |
| `services.xwiimote.identifier` | String | `"Nintendo Wii Remote"` | X.Org InputClass identifier. |
| `services.xwiimote.matchProduct` | String | `"Nintendo Wii Remote"` | X.Org `MatchProduct` pattern. |
| `services.xwiimote.matchDevicePath` | String | `"/dev/input/event*"` | X.Org `MatchDevicePath` pattern. |
| `services.xwiimote.installTools` | Boolean | `true` | Install the `xwiimote` userspace tools. |
| `services.xwiimote.toolsPackage` | Package | `pkgs.xwiimote` | Package providing the userspace tools. |

The module requires `services.xserver.enable = true`. It does not enable Bluetooth.

### Driver settings

`services.xwiimote.settings` is an attribute set. Attribute names are camelCase and are translated to the exact option names understood by the upstream driver.

| Nix attribute | X.Org driver option | Purpose |
|---|---|---|
| `motionSource` | `MotionSource` | Motion source: `off`, `accelerometer`, `ir` or `MotionPlus`. |
| `device` | `Device` | Explicit input event device path. Avoid unless disabling hotplug is intentional. |
| `mpNormalization` | `MPNormalization` | MotionPlus normalization. |
| `mpCalibrationFactor` | `MPCalibrationFactor` | MotionPlus calibration factor. |
| `mpXAxis`, `mpYAxis`, `mpZAxis` | `MPXAxis`, `MPYAxis`, `MPZAxis` | MotionPlus axis remapping. |
| `mpXScale`, `mpYScale`, `mpZScale` | `MPXScale`, `MPYScale`, `MPZScale` | MotionPlus axis scaling. |
| `irAvgRadius` | `IRAvgRadius` | IR position averaging radius. |
| `irAvgMaxSamples` | `IRAvgMaxSamples` | Maximum IR samples to average. |
| `irAvgMinSamples` | `IRAvgMinSamples` | Minimum samples before applying the average. |
| `irAvgWeight` | `IRAvgWeight` | Weight of the averaged IR point. |
| `irKeymapExpirySecs` | `IRKeymapExpirySecs` | Delay before reverting to non-IR mappings. |

Advanced setting values must be strings or integers. IR averaging has dedicated typed options with validation for positive sample counts, non-negative weight, and minimum samples not exceeding maximum samples.

### IR averaging options\n\n| Nix option | Type | Upstream default | Description |\n|---|---|---:|---|\n| `services.xwiimote.irAveraging.radius` | Positive integer or null | `10` | Distance threshold for continuing the averaging window. |\n| `services.xwiimote.irAveraging.maxSamples` | Positive integer or null | `8` | Maximum number of samples in the running average. |\n| `services.xwiimote.irAveraging.minSamples` | Positive integer or null | `4` | Minimum samples before the average affects the pointer. |\n| `services.xwiimote.irAveraging.weight` | Non-negative integer or null | `3` | Weight of the averaged position relative to the current sample. |\n\nExample:\n\n```nix\nservices.xwiimote.irAveraging = {\n  radius = 10;\n  maxSamples = 8;\n  minSamples = 4;\n  weight = 3;\n};\n```\n\nUnset fields retain the upstream defaults. The module validates that `minSamples` does not exceed `maxSamples` and that `weight` is non-negative.\n\n### Button mappings

`services.xwiimote.mapping` maps standard Wii Remote buttons. `services.xwiimote.irMapping` defines the corresponding mappings used while the IR pointer is active.

Supported attribute names in both options are:

`Left`, `Right`, `Up`, `Down`, `A`, `B`, `Plus`, `Minus`, `Home`, `One` and `Two`.

Mapping values follow the upstream driver's accepted syntax:

- Linux input key constants beginning with `KEY_`.
- Linux input button constants beginning with `BTN_`.
- `left-button`, `right-button` or `middle-button` to emulate mouse buttons.
- `none`, `off`, `0` or `false` to disable a mapping.

Example:

```nix
# These mappings are independent. When MotionSource = "ir", the
# driver uses irMapping for the IR pointer mode; mapping is used in
# the standard (non-IR) mode. If you want identical button behaviour
# in both modes, define the map once and assign it to both options.
let
  buttonMapping = {
    A = "left-button";
    B = "KEY_BACKSPACE";
    Home = "KEY_F10";
    Plus = "KEY_FORWARD";
    Minus = "KEY_BACK";
    One = "KEY_F9";
    Two = "right-button";
  };
in
{
  services.xwiimote = {
    settings.motionSource = "ir";
    mapping = buttonMapping;
    irMapping = buttonMapping;
  };
}
```

### Additional X.Org options

`services.xwiimote.extraOptions` accepts a list of raw lines inserted into the generated InputClass section. Use it for upstream options that are not yet represented by a typed module option.

```nix
services.xwiimote.extraOptions = [
  ''Option "SomeFutureOption" "value"''
];
```

Only add valid X.Org configuration lines. This option is intentionally an escape hatch and is not validated by the module.

## Driver behavior and limitations

- The upstream driver recommends X.Org `InputClass` matching for hotplug support.
- The module preserves the upstream evdev fallback for Classic and Pro Controllers, which are not handled by this driver.
- `MotionSource = "ir"` requires an infrared emitter visible to the Wii Remote.
- MotionPlus mode requires compatible hardware and appropriate calibration or normalization.
- IR mappings are used while the remote is pointed at the IR source; otherwise standard mappings are used.
- The driver is an X.Org input driver and does not provide equivalent Wayland integration.
- Bluetooth pairing and device availability depend on the host's Linux Bluetooth stack, kernel support and hardware.

## Troubleshooting

1. Confirm that Bluetooth is enabled and that the Wii Remote is connected. The upstream `xwiimote` tools can help inspect device state.
2. Confirm that the session uses X.Org rather than a Wayland-only compositor.
3. Inspect the X.Org log for driver-loading and InputClass matching errors.
4. Check the upstream manual for supported mappings and MotionPlus/IR behavior.
5. If the driver does not load, verify that the package is present in the X.Org module search path and that the installed X.Org server ABI is compatible.

## AI-assisted development

This project was developed with the assistance of artificial intelligence tools. AI assistance was used during development and documentation; the repository is published as-is, and users should independently review and validate the code and configuration before using them.

## Upstream references

- [xf86-input-xwiimote source](https://github.com/xwiimote/xf86-input-xwiimote)
- [XWiimote project](https://github.com/dvdhrm/xwiimote)
- [X.Org xorg.conf manual](https://xorg.freedesktop.org/archive/X11R7.5/doc/man/man5/xorg.conf.5.html)

## License

Original material in this repository, including the Nix packaging and NixOS module, is released under the [MIT License](LICENSE). It permits use, copying, modification, merging, publication, distribution, sublicensing and sale, provided that the copyright notice and permission notice are included in copies or substantial portions of the software. The software is provided without warranty.

The upstream `xf86-input-xwiimote` driver and other third-party components retain their own licenses and copyright notices. This repository's license does not replace or modify those terms. See the [upstream COPYING file](https://github.com/xwiimote/xf86-input-xwiimote/blob/master/COPYING).
