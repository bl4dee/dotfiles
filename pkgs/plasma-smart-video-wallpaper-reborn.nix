# Smart Video Wallpaper Reborn: Plasma 6 video wallpaper plugin (used for the
# real PS3 XMB wave loops in ~/Videos/Wallpapers). Not in nixpkgs.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  gettext,
  kdePackages,
  glib,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "plasma-smart-video-wallpaper-reborn";
  version = "2.17.0";

  src = fetchFromGitHub {
    owner = "luisbocanegra";
    repo = "plasma-smart-video-wallpaper-reborn";
    rev = "v${finalAttrs.version}";
    hash = "sha256-ACMu7/5IrF4+uLyE7AbIlicUWTuKpZAVz9B2VwXnxl0=";
  };

  nativeBuildInputs = [
    cmake
    gettext
    kdePackages.extra-cmake-modules
  ];

  buildInputs = with kdePackages; [
    qtbase
    qtdeclarative
    qtmultimedia
    ki18n
    kcmutils
    knighttime
    libplasma
  ];

  dontWrapQtApps = true;

  # The QML shells out to `gdbus` (screen lock / effects pause), which isn't on
  # plasmashell's PATH on NixOS.
  postPatch = ''
    substituteInPlace package/contents/ui/tools/gdbus_get_signal.sh \
      --replace-fail "gdbus monitor" "${glib.bin}/bin/gdbus monitor"
    substituteInPlace package/contents/ui/DBusFallback.qml \
      --replace-fail '"gdbus call' '"${glib.bin}/bin/gdbus call'
  '';

  meta = {
    description = "Plasma 6 wallpaper plugin to play videos on your desktop/lock screen";
    homepage = "https://github.com/luisbocanegra/plasma-smart-video-wallpaper-reborn";
    license = lib.licenses.gpl2Plus;
    platforms = lib.platforms.linux;
  };
})
