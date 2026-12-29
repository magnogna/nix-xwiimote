{ lib
, stdenv
, fetchurl
, autoreconfHook
, pkg-config
, libtool
, util-macros
, xorg-server
, xorgproto
, systemd
, xwiimote
}:

stdenv.mkDerivation {
  pname = "xf86-input-xwiimote";
  version = "0.5";

  src = fetchurl {
    url = "https://deb.debian.org/debian/pool/main/x/xf86-input-xwiimote/xf86-input-xwiimote_0.5.orig.tar.gz";
    hash = "sha256-OYiCbNxgUonq0QIPNdHP/Vl+cLcWaaup3O4i0Ztu/Yc=";
  };

  nativeBuildInputs = [
    autoreconfHook
    pkg-config
    libtool
    util-macros
  ];

  buildInputs = [
    systemd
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
