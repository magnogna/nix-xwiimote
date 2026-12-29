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
