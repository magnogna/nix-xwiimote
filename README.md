# nix-xwiimote

A Nix flake for packaging the [xf86-input-xwiimote](https://github.com/xwiimote/xf86-input-xwiimote) X.Org input driver and integrating it with NixOS.

The project is intended for systems using X.Org. It does not provide a Wayland input plugin.

## Status

Initial packaging and module development. The package source and module interface are being reviewed. Build and runtime compatibility must be validated against the target nixpkgs revision before this project is considered stable.

## Planned outputs

- `packages.<system>.default`: the X.Org driver package.
- `nixosModules.default`: an optional NixOS module that installs the driver and generates an X.Org InputClass section.

## Driver

The package builds xf86-input-xwiimote 0.5. The upstream driver depends on the Linux xwiimote kernel/userspace stack and X.Org. See the upstream project documentation for supported devices and driver behavior.

## License

The Nix packaging and module in this repository are intended to be distributed under the MIT License, subject to confirming compatibility with the upstream driver's licensing and retaining all required upstream notices. The upstream driver has its own license and copyright notices; this repository does not relicense upstream code.
