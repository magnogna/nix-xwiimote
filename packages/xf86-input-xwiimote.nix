{ lib
, stdenv
, fetchFromGitHub
, autoreconfHook
, pkg-config
, libtool
, util-macros
, xorg-server
, xorgproto
, udev
, xwiimote
}:

stdenv.mkDerivation {
  pname = "xf86-input-xwiimote";
  version = "0.5";

  src = fetchFromGitHub {
    owner = "xwiimote";
    repo = "xf86-input-xwiimote";
    rev = "827323e1d625418570aeffc80a32757cb5f2aa96";
    hash = "sha256-f9pyBIdukX5ZSviD8YugZRfn+eB7f/PV6CiGr4UsYaI=";
  };

  # Guard the implementation and the option parsing in the pinned C source.
  postPatch = ''
    grep -Fq '#define XWIIMOTE_IR_AVG_RADIUS 10' src/xwiimote.c
    grep -Fq '#define XWIIMOTE_IR_AVG_MAX_SAMPLES 8' src/xwiimote.c
    grep -Fq '#define XWIIMOTE_IR_AVG_MIN_SAMPLES 4' src/xwiimote.c
    grep -Fq '#define XWIIMOTE_IR_AVG_WEIGHT 3' src/xwiimote.c
    grep -Fq 'static void xwiimote_configure_ir' src/xwiimote.c
    grep -Fq 'xf86FindOptionValue(dev->info->options, "IRAvgRadius")' src/xwiimote.c
    grep -Fq 'xf86FindOptionValue(dev->info->options, "IRAvgMaxSamples")' src/xwiimote.c
    grep -Fq 'xf86FindOptionValue(dev->info->options, "IRAvgMinSamples")' src/xwiimote.c
    grep -Fq 'xf86FindOptionValue(dev->info->options, "IRAvgWeight")' src/xwiimote.c
    grep -Fq 'dev->ir_avg_x = (dev->ir_avg_x * dev->ir_avg_count + a->x)' src/xwiimote.c
  '';

  nativeBuildInputs = [
    autoreconfHook
    pkg-config
    libtool
    util-macros
  ];

  buildInputs = [
    udev
    xwiimote
    xorg-server
    xorgproto
  ];

  configureFlags = [
    "--with-xorg-module-dir=${placeholder "out"}/lib/xorg/modules"
  ];

  meta = {
    description = "X.Org input driver for Nintendo Wii Remotes";
    homepage = "https://github.com/xwiimote/xf86-input-xwiimote";
    license = lib.licenses.mit;
    platforms = lib.platforms.linux;
  };
}
