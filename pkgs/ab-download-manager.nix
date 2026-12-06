# AB Download Manager (not in nixpkgs; NixOS/nixpkgs#510871 is an open source-build PR).
# Wraps the official Linux x64 release (jpackage bundle with its own JRE).
# Release asset was uploaded by github-actions[bot] (built in the repo's CI); its sha256
# matches GitHub's asset digest and the published .md5. Upstream ships no signatures.
{
  lib,
  stdenv,
  fetchurl,
  autoPatchelfHook,
  makeWrapper,
  copyDesktopItems,
  makeDesktopItem,
  alsa-lib,
  fontconfig,
  freetype,
  libGL,
  libx11,
  libxext,
  libxi,
  libxrender,
  libxtst,
  libxrandr,
  libxcursor,
  libxxf86vm,
  zlib,
  glib,
  gtk3,
  libnotify,
}:
stdenv.mkDerivation rec {
  pname = "ab-download-manager";
  version = "1.11.4";
  src = fetchurl {
    url = "https://github.com/amir1376/ab-download-manager/releases/download/v${version}/ABDownloadManager_${version}_linux_x64.tar.gz";
    hash = "sha256-M8SzNHJRjB8Lgpw4jvEU+DY4BUk7jGfh54aI9YDvp0E=";
  };
  sourceRoot = "ABDownloadManager";

  nativeBuildInputs = [autoPatchelfHook makeWrapper copyDesktopItems];
  buildInputs = [
    alsa-lib fontconfig freetype libGL zlib glib gtk3 libnotify
    libx11 libxext libxi libxrender libxtst libxrandr libxcursor libxxf86vm
  ];
  # Optional JDK modules we don't use; don't fail the build over them.
  autoPatchelfIgnoreMissingDeps = ["libavcodec*" "libavformat*" "libavutil*" "libgtk-x11-2.0.so.0" "libgdk-x11-2.0.so.0" "libasound.so.2"];

  installPhase = ''
    runHook preInstall
    mkdir -p $out/opt/ab-download-manager $out/bin $out/share/icons/hicolor/512x512/apps
    cp -r . $out/opt/ab-download-manager/
    for b in ABDownloadManager ABDownloadManagerCli; do
      makeWrapper $out/opt/ab-download-manager/bin/$b $out/bin/$b \
        --prefix LD_LIBRARY_PATH : ${lib.makeLibraryPath (buildInputs)}
    done
    ln -s $out/bin/ABDownloadManager $out/bin/ab-download-manager
    cp lib/ABDownloadManager.png $out/share/icons/hicolor/512x512/apps/ab-download-manager.png
    runHook postInstall
  '';

  desktopItems = [
    (makeDesktopItem {
      name = "ab-download-manager";
      desktopName = "AB Download Manager";
      genericName = "Download Manager";
      exec = "ab-download-manager %U";
      icon = "ab-download-manager";
      categories = ["Network" "FileTransfer"];
      startupWMClass = "com-abdownloadmanager-desktop-AppKt";
    })
  ];

  meta = {
    description = "Download manager that speeds up your downloads";
    homepage = "https://github.com/amir1376/ab-download-manager";
    license = lib.licenses.asl20;
    sourceProvenance = [lib.sourceTypes.binaryNativeCode lib.sourceTypes.binaryBytecode];
    platforms = ["x86_64-linux"];
    mainProgram = "ab-download-manager";
  };
}
