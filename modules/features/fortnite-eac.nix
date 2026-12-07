# Fortnite (Easy Anti-Cheat Linux v2) on NixOS: the Epic Games Launcher side.
#
# The boot side (CachyOS's signed EAC kernel, Secure Boot, the EAC boot entry) comes from
# github:jaxxen-dev/nixos-eac, enabled in hosts/desktop/configuration.nix.
# Day to day: `sudo eac-boot` reboots once into the EAC system; `sudo eac-status` checks it;
# `epic-games` starts the official Epic Games Launcher AppImage from ~/Downloads.
_: {
  flake.nixosModules.fortniteEac = {
    lib,
    pkgs,
    ...
  }: let
    # steam-run with the host /tmp: EAC's setup unpacks into /tmp and runs via systemd-run
    # outside the sandbox; a private /tmp makes it fail with "service installation failed with 203".
    steamRun = (pkgs.steam.override {privateTmp = false;}).run;
    extraLibs = lib.makeLibraryPath (with pkgs; [libgpg-error libgcrypt e2fsprogs gmp]);
    epic-games = pkgs.writeShellApplication {
      name = "epic-games";
      runtimeInputs = with pkgs; [coreutils findutils appimage-run libnotify procps gamemode];
      text = ''
        img=$(find "$HOME/Downloads" -maxdepth 1 -name 'EpicGamesLauncher*.AppImage' -printf '%T@ %p\n' 2>/dev/null \
          | sort -rn | head -n1 | cut -d' ' -f2- || true)
        if [ -z "$img" ]; then
          notify-send "Epic Games" "No EpicGamesLauncher*.AppImage in ~/Downloads" || true
          echo "Download the Linux launcher from https://launcher.epicgames.com into ~/Downloads" >&2
          exit 1
        fi
        r="$HOME/.cache/appimage-run/$(sha256sum "$img" | cut -d' ' -f1)"
        [ -x "$r/AppRun" ] || appimage-run -x "$r" "$img" >/dev/null
        # The launcher can't start games through gamemoderun, so watch for the Fortnite client
        # and request gamemode for its PID (CPU governor, P-core pinning, renice) while it runs.
        (
          while true; do
            pid=$(pgrep -f 'FortniteClient-Win64-Shipping\.exe' | head -n1 || true)
            if [ -n "$pid" ]; then
              gamemoded -r"$pid" >/dev/null 2>&1 &
              req=$!
              while kill -0 "$pid" 2>/dev/null; do sleep 5; done
              kill "$req" 2>/dev/null || true
            fi
            sleep 5
          done
        ) &
        watcher=$!
        trap 'kill "$watcher" 2>/dev/null || true' EXIT

        export LD_LIBRARY_PATH="${extraLibs}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        ${steamRun}/bin/steam-run "$r/AppRun" "$@"
      '';
    };
    epic-desktop = pkgs.makeDesktopItem {
      name = "epic-games";
      desktopName = "Epic Games Launcher";
      exec = "epic-games %U";
      icon = "applications-games";
      categories = ["Game"];
      mimeTypes = ["x-scheme-handler/com.epicgames.launcher"];
    };
  in {
    environment.systemPackages = with pkgs; [
      sbctl
      appimage-run
      epic-games
      epic-desktop
    ];
  };
}
