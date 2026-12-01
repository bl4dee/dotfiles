# Shader Wallpaper: Plasma 6 wallpaper plugin that renders GLSL shaders live
# (includes the PS3 XMB "PS3_Home" waves). Not in nixpkgs.
{
  lib,
  stdenv,
  fetchFromGitHub,
  cmake,
  pkg-config,
  kdePackages,
  pipewire,
  libxcb,
  shaderc,
}:
stdenv.mkDerivation (finalAttrs: {
  pname = "plasma-wallpaper-shader";
  version = "4.2.4";

  src = fetchFromGitHub {
    owner = "y4my4my4m";
    repo = "kde-shader-wallpaper";
    rev = "v${finalAttrs.version}";
    hash = "sha256-H1XNiKQ5t53b5nYn+l/fZShvM86TRkvA8pdVBdsEd5o=";
  };

  nativeBuildInputs = [
    cmake
    pkg-config
    kdePackages.extra-cmake-modules
    kdePackages.wrapQtAppsHook
  ];

  buildInputs = with kdePackages; [
    qtbase
    qtdeclarative
    kconfig
    ki18n
    kpackage
    kcoreaddons
    kitemmodels
    kwindowsystem
    libplasma
    plasma-workspace
    pipewire
    libxcb
    shaderc
  ];

  dontWrapQtApps = true;

  # The QML loads the engine via `import "shaderwallpaper"` (a folder next to
  # main.qml). Upstream builds it into the source tree's package dir, which the
  # Nix install doesn't pick up, so place the plugin + kpackage qmldir there.
  postInstall = ''
    ui=$out/share/plasma/wallpapers/online.knowmad.shaderwallpaper/contents/ui
    mkdir -p $ui/shaderwallpaper
    cp $out/lib/qt-6/qml/online/knowmad/shaderwallpaper/{libshaderwallpaperplugin.so,shaderwallpaperplugin.qmltypes} $ui/shaderwallpaper/
    cp src/qmldir.generated $ui/shaderwallpaper/qmldir
  '';

  meta = {
    description = "Plasma 6 wallpaper plugin that renders live GLSL shaders";
    homepage = "https://github.com/y4my4my4m/kde-shader-wallpaper";
    license = lib.licenses.gpl3Plus;
    platforms = lib.platforms.linux;
  };
})
