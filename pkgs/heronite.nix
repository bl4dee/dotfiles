# Heronite game launcher (Steam/Epic/GOG/emulators, per-game bubblewrap sandbox).
# Not in nixpkgs; wraps the official AppImage. Release v2.1.0's SHA256SUMS and AppImage
# were verified with minisign against the key in crates/update/src/lib.rs
# (RWSE2jZR7ZDsOydCTZOZivDlm7+0a3fALyFTGewUjbVbWGb6V4A2CALD) before pinning the hash.
# To update: bump version, verify the new release the same way, update hash.
{
  appimageTools,
  fetchurl,
}: let
  pname = "heronite";
  version = "2.1.0";
  src = fetchurl {
    url = "https://github.com/RafaelGoulartB/Heronite/releases/download/v${version}/Heronite-x86_64.AppImage";
    hash = "sha256-iiHARhvABH+nYEFMKaU+B4ShKilmsVHhHnimgK/pZys=";
  };
  contents = appimageTools.extract {inherit pname version src;};
in
  appimageTools.wrapType2 {
    inherit pname version src;
    # bubblewrap is what the per-game Sandbox uses.
    # python3: Proton's launcher is `#!/usr/bin/env python3`. The game sandbox mounts a
    # tmpfs over /run, which hides /run/current-system, and doesn't bind /.host-etc, so
    # PATH only finds python if it's in this FHS env's /usr/bin.
    # multiArch: 32-bit libs + /lib/ld-linux.so.2. Without it, 32-bit .exe files
    # (most installers, e.g. setup.exe) fail with "ld-linux.so.2: could not open" /
    # error 731, since Wine's 32-bit loader isn't in the sandbox.
    # gnutls: Wine's TLS/crypto ("failed to load libgnutls").
    multiArch = true;
    extraPkgs = pkgs: with pkgs; [bubblewrap python3 gnutls];
    extraInstallCommands = ''
      for d in ${contents}/*.desktop ${contents}/usr/share/applications/*.desktop; do
        [ -f "$d" ] || continue
        install -Dm444 "$d" "$out/share/applications/$(basename "$d")"
        substituteInPlace "$out/share/applications/$(basename "$d")" --replace-quiet 'Exec=AppRun' 'Exec=heronite'
        sed -i -E 's|^Exec=[^ ]*|Exec=heronite|' "$out/share/applications/$(basename "$d")"
      done
      [ -d ${contents}/usr/share/icons ] && cp -r ${contents}/usr/share/icons $out/share/ || true
    '';
  }
