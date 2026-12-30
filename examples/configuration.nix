{ ... }:

{
  services.xserver.enable = true;

  hardware.bluetooth = {
    enable = true;
    powerOnBoot = true;
  };

  services.xwiimote = {
    enable = true;

    settings.motionSource = "ir";

    # These are the upstream driver defaults. Tune only after testing
    # pointer stability and responsiveness with the actual Wii Remote.
    irAveraging = {
      radius = 10;
      maxSamples = 8;
      minSamples = 4;
      weight = 3;
    };

    mapping = {
      A = "left-button";
      B = "right-button";
      Home = "KEY_F10";
      Plus = "KEY_FORWARD";
      Minus = "KEY_BACK";
      One = "KEY_F9";
    };
  };
}
