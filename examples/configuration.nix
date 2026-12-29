{ ... }:

{
  services.xwiimote = {
    enable = true;

    identifier = "Nintendo Wii Remote";
    matchProduct = "Nintendo Wii Remote";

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
