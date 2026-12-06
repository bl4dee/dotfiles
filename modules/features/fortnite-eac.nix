# Fortnite (Easy Anti-Cheat Linux v2) on NixOS.
#
# EAC v2 only accepts a Secure Boot chain signed by a "well-known" distro key; NixOS has none.
# Workaround: boot CachyOS's signed EAC kernel + signed nvidia-open modules as a NixOS
# specialisation ("eac"), through CachyOS's signed systemd-boot (EFI/cachyos-eac, own firmware
# entry). NixOS userspace runs unchanged on top. Daily boots stay on the normal kernel and
# NixOS's own systemd-boot, signed with the local sbctl key.
#
# One-time setup (firmware): see the "Fortnite / EAC" section in CHANGELOG.md.
# Day to day: `eac-boot` reboots once into the EAC entry; `eac-check` shows what EAC sees;
# `epic-games` starts the official Epic Games Launcher AppImage from ~/Downloads.
_: {
  flake.nixosModules.fortniteEac = {
    config,
    lib,
    pkgs,
    ...
  }: let
    eac = pkgs.callPackage ../../pkgs/cachyos-eac {};
    ca = "${eac.signingKey}/cachyos-eac-ca.crt";
    label = "CachyOS EAC";

    # Sign NixOS's own boot files with the local sbctl db key so they still boot once Secure
    # Boot is on. Files carrying the CachyOS signature (the EAC kernel) are never touched:
    # a second signature would break EAC.
    signBootFiles = ''
      db=/var/lib/sbctl/keys/db
      if [ -f "$db/db.key" ]; then
        for f in /boot/EFI/systemd/systemd-bootx64.efi /boot/EFI/BOOT/BOOTX64.EFI /boot/EFI/nixos/*.efi; do
          [ -f "$f" ] || continue
          case "$f" in *-initrd-*) continue ;; esac
          ${pkgs.sbsigntool}/bin/sbverify --cert ${ca} "$f" >/dev/null 2>&1 && continue
          ${pkgs.sbsigntool}/bin/sbverify --cert "$db/db.pem" "$f" >/dev/null 2>&1 && continue
          ${pkgs.sbsigntool}/bin/sbsign --key "$db/db.key" --cert "$db/db.pem" --output "$f" "$f" >/dev/null
        done
      fi
    '';

    eac-boot = pkgs.writeShellApplication {
      name = "eac-boot";
      runtimeInputs = with pkgs; [coreutils gnugrep gnused efibootmgr sbsigntool systemd];
      text = ''
        [ "$(id -u)" = 0 ] || exec sudo "$0" "$@"
        die() { echo "eac-boot: $*" >&2; exit 1; }
        [ -f /boot/EFI/cachyos-eac/systemd-bootx64.efi ] || die "CachyOS-signed systemd-boot missing (run nixos-rebuild boot)"
        spec=$(readlink -f /nix/var/nix/profiles/system/specialisation/eac) || die "no eac specialisation in the current system profile"
        entry=$(grep -l "^options init=$spec/init " /boot/loader/entries/nixos-*.conf | head -n1) \
          || die "no loader entry for $spec (run nixos-rebuild boot)"
        kernel=$(sed -n 's/^linux *//p' "$entry")
        sbverify --cert ${ca} "/boot$kernel" >/dev/null 2>&1 || die "$kernel is not CachyOS-signed"
        num=$(efibootmgr | sed -nE 's/^Boot([0-9A-F]{4})\*? ${label}(\s.*)?$/\1/p' | head -n1)
        [ -n "$num" ] || die "firmware entry '${label}' missing (one-time setup not done)"
        bootctl set-oneshot "$(basename "$entry")" || die "could not set one-shot entry"
        efibootmgr --quiet --bootnext "$num" || die "could not set BootNext"
        echo "Rebooting into NixOS (eac) via $(basename "$entry")..."
        systemctl reboot
      '';
    };

    eac-check = pkgs.writeShellApplication {
      name = "eac-check";
      runtimeInputs = with pkgs; [coreutils gnugrep mokutil];
      text = ''
        echo "kernel:     $(uname -r)"
        echo "secureboot: $(mokutil --sb-state 2>/dev/null | head -n1)"
        echo "lockdown:   $(cat /sys/kernel/security/lockdown)"
        echo "lsm:        $(cat /sys/kernel/security/lsm)"
        echo "kexec off:  $(cat /proc/sys/kernel/kexec_load_disabled)"
        echo "sig_enf:    $(cat /sys/module/module/parameters/sig_enforce 2>/dev/null)"
        echo "tpm:        $(cat /sys/class/tpm/tpm0/tpm_version_major 2>/dev/null)"
        echo "iommu grps: $(find /sys/kernel/iommu_groups -mindepth 1 -maxdepth 1 | wc -l)"
        echo "nvidia:     $(cat /sys/module/nvidia/version 2>/dev/null)"
        systemctl is-active easyanticheat_eos.socket easyanticheat_eos.service 2>/dev/null || true
      '';
    };

    # steam-run with the host /tmp: EAC's setup unpacks into /tmp and runs via systemd-run
    # outside the sandbox; a private /tmp makes it fail with "service installation failed with 203".
    steamRun = (pkgs.steam.override {privateTmp = false;}).run;
    extraLibs = lib.makeLibraryPath (with pkgs; [libgpg-error libgcrypt e2fsprogs gmp]);
    epic-games = pkgs.writeShellApplication {
      name = "epic-games";
      runtimeInputs = with pkgs; [coreutils findutils appimage-run libnotify];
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
        export LD_LIBRARY_PATH="${extraLibs}''${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
        exec ${steamRun}/bin/steam-run "$r/AppRun" "$@"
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
    eac-boot-desktop = pkgs.makeDesktopItem {
      name = "eac-boot";
      desktopName = "Reboot into Easy Anti-Cheat (Fortnite)";
      exec = "pkexec ${eac-boot}/bin/eac-boot";
      icon = "system-reboot";
      categories = ["Game"];
    };
  in {
    environment.systemPackages = with pkgs; [
      sbctl
      sbsigntool
      efibootmgr
      appimage-run
      eac-boot
      eac-check
      epic-games
      epic-desktop
      eac-boot-desktop
    ];

    # Epic's EAC service binary (easyanticheat_eos) is a generic-Linux ELF
    programs.nix-ld.enable = true;

    boot.loader.systemd-boot.extraInstallCommands = ''
      install -Dm644 ${eac.signedSystemdBoot}/systemd-bootx64.efi /boot/EFI/cachyos-eac/systemd-bootx64.efi
      ${signBootFiles}
    '';

    specialisation.eac.configuration = {
      system.nixos.tags = ["eac"];
      boot.kernelPackages = lib.mkForce eac.linuxPackages;
      boot.kernelPatches = lib.mkForce [];
      # module.sig_enforce: only signed modules load. Out-of-tree it87/apfs are dropped
      # (it87 is in-tree in this kernel); nvidia comes from the signed CachyOS package.
      boot.extraModulePackages = lib.mkForce [eac.nvidiaModules];
      hardware.nvidia.open = lib.mkForce true;
      hardware.nvidia.package = lib.mkForce eac.nvidia;

      security.lsm = lib.mkForce ["landlock" "lockdown" "yama" "integrity" "bpf"];
      boot.kernelParams = [
        "lockdown=integrity"
        "iommu.passthrough=0"
        "intel_iommu=on"
        "module.sig_enforce=1"
        "sysctl.kernel.kexec_load_disabled=1"
      ];
      boot.kernel.sysctl."kernel.kexec_load_disabled" = 1;

      # Epic's EAC installer puts easyanticheat_eos in /usr/local/bin and its units in
      # /usr/lib/systemd/system (NixOS's systemd searches there).
      systemd.tmpfiles.rules = [
        "d /usr/local/bin 0755 root root -"
        "d /usr/lib/systemd/system/sockets.target.d 0755 root root -"
      ];
    };
  };
}
