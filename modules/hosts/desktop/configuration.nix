{
  self,
  inputs,
  ...
}: {
  flake.nixosModules.desktopBase = {
    pkgs,
    lib,
    ...
  }: {
    imports = [
      self.nixosModules.desktopHardware
      self.nixosModules.determinate
      self.nixosModules.common
      self.nixosModules.hyprland
      self.nixosModules.greetd
      self.nixosModules.audio
      self.nixosModules.virtualization
      self.nixosModules.cryptoRecovery
      self.nixosModules.anonymity
      self.nixosModules.networking
      self.nixosModules.flatpak
      self.nixosModules.claudeDesktop
      self.nixosModules.localAi # replaces lemonade (held ~8 GB VRAM)
      self.nixosModules.fonts
      inputs.lanzaboote.nixosModules.lanzaboote
      # self.nixosModules.openrazer  # disabled: kernel 6.18.65 API break
      self.nixosModules.homeManager
    ];

    nixpkgs.config.allowUnfree = true;

    networking.hostName = "desktop";

    # lanzaboote replaces systemd-boot (signed boot files for Secure Boot)
    boot.loader.systemd-boot.enable = lib.mkForce false;
    boot.loader.systemd-boot.configurationLimit = 5;
    boot.lanzaboote = {
      enable = true;
      pkiBundle = "/var/lib/sbctl";
      autoGenerateKeys.enable = true;
      autoEnrollKeys.enable = true; # keeps Microsoft keys (GPU option ROMs) by default
    };
    boot.loader.efi.canTouchEfiVariables = true;
    boot.loader.timeout = 0;
    boot.kernelModules = ["kvm-intel"];
    boot.extraModprobeConfig = ''
      options kvm-intel nested=1
      options hid_apple fnmode=2
      options iwlwifi power_save=0
      options iwlmvm power_scheme=1
      options cfg80211 ieee80211_regdom=US
    '';

    # wifi (Intel AX201 CNVi, iwlwifi): no power saving, proper US regdomain
    # instead of the restrictive world domain "00"
    networking.networkmanager.wifi.powersave = false;
    hardware.wirelessRegulatoryDatabase = true;

    # zram swap (compressed RAM, essentially free)
    zramSwap = {
      enable = true;
      memoryPercent = 50;
      algorithm = "zstd";
    };

    # Out-of-memory protection. systemd-oomd runs by default but monitors no
    # cgroups, so a runaway job (e.g. a 24-thread C++ nix build) filled RAM +
    # zram and hard-froze the desktop (Dec 10 and Dec 11). earlyoom kills the
    # biggest offender before that happens, preferring compiler/build processes
    # and never the compositor/shell.
    services.earlyoom = {
      enable = true;
      freeMemThreshold = 5; # act when <5% RAM available...
      freeSwapThreshold = 10; # ...and <10% zram free
      enableNotifications = true; # desktop popup saying what got killed
      extraArgs = [
        "--prefer"
        "^(cc1plus|cc1|ld|ld\\.lld|lld|rustc|node|clang.*)$"
        "--avoid"
        "^(kwin_wayland|plasmashell|Xwayland|greetd|systemd|sshd)$"
      ];
    };

    # Nix schedules builds by CPU count, not RAM: cores=0 gave every build all
    # 24 threads and max-jobs=auto allowed 24 builds at once. Cap it so builds
    # fit in 15 GB. Downloads from the binary cache are unaffected.
    nix.settings = {
      cores = 8;
      max-jobs = 2;
    };

    # --- Freeze forensics ---
    # 1. Flush the journal to disk every 15s (default 5 min), so a power-button
    #    reset loses at most ~15s of logs.
    services.journald.settings.Journal.SyncIntervalSec = "15s";
    # 2. Every 10s, log RAM/zram/pressure so the lead-up to a freeze is visible:
    #    journalctl -b -1 -u memlog | tail -30
    systemd.services.memlog = {
      description = "Log memory and pressure every 10s";
      wantedBy = ["multi-user.target"];
      serviceConfig = {
        Restart = "always";
        Nice = -5;
      };
      path = [pkgs.gawk pkgs.coreutils pkgs.procps];
      script = ''
        while true; do
          mem=$(awk '/MemAvailable/{a=$2} /SwapFree/{s=$2} END{printf "avail=%dMB swapfree=%dMB", a/1024, s/1024}' /proc/meminfo)
          psi=$(awk '{print $1"="$2}' /proc/pressure/memory | tr '\n' ' ')
          top=$(ps -eo rss=,comm= --sort=-rss | head -3 | awk '{printf "%s:%dMB ", $2, $1/1024}')
          echo "$mem $psi top: $top"
          sleep 10
        done
      '';
    };

    # Mic voice EQ: virtual source "Mic (Deep Voice)" = Brio 101 mic + warmth.
    # Pick it as the input device in Discord. HP 80 Hz (desk thumps), +4 dB
    # low shelf 160 Hz (depth), -2.5 dB 400 Hz (webcam boxiness), -2 dB 4.5 kHz
    # (harshness), -2 dB shelf above 10 kHz (hiss).
    services.pipewire.extraConfig.pipewire."91-voice-eq" = {
      "context.modules" = [
        {
          name = "libpipewire-module-filter-chain";
          args = {
            "node.description" = "Mic (Deep Voice)";
            "media.name" = "Mic (Deep Voice)";
            "filter.graph" = {
              nodes = [
                { type = "builtin"; name = "hp"; label = "bq_highpass"; control = { Freq = 80.0; Q = 0.707; }; }
                { type = "builtin"; name = "warm"; label = "bq_lowshelf"; control = { Freq = 160.0; Q = 0.707; Gain = 4.0; }; }
                { type = "builtin"; name = "mud"; label = "bq_peaking"; control = { Freq = 400.0; Q = 1.0; Gain = -2.5; }; }
                { type = "builtin"; name = "harsh"; label = "bq_peaking"; control = { Freq = 4500.0; Q = 1.4; Gain = -2.0; }; }
                { type = "builtin"; name = "smooth"; label = "bq_highshelf"; control = { Freq = 10000.0; Q = 0.707; Gain = -2.0; }; }
              ];
              links = [
                { output = "hp:Out"; input = "warm:In"; }
                { output = "warm:Out"; input = "mud:In"; }
                { output = "mud:Out"; input = "harsh:In"; }
                { output = "harsh:Out"; input = "smooth:In"; }
              ];
            };
            "audio.channels" = 1;
            "audio.position" = ["MONO"];
            "capture.props" = {
              "node.name" = "capture.voice_eq";
              "node.passive" = true;
              "target.object" = "alsa_input.usb-046d_Brio_101_2545AP80DQB8-02.mono-fallback";
              "stream.dont-remix" = true;
            };
            "playback.props" = {
              "node.name" = "voice_eq_source";
              "media.class" = "Audio/Source";
            };
          };
        }
      ];
    };

    # GameMode — auto-sets performance governor, GPU perf mode,
    # nice -4, ioprio realtime, and scheduler tweaks while gaming
    programs.gamemode = {
      enable = true;
      settings = {
        general = {
          renice = 10; # nice -10 for the game process
          softrealtime = "auto";
          inhibit_screensaver = 0;
        };
        gpu = {
          apply_gpu_optimisations = "accept-responsibility";
          gpu_device = 1; # the NVIDIA card is /sys/class/drm/card1 (no card0)
          nv_powermizer_mode = 1; # prefer maximum performance
        };
        cpu = {
          park_cores = "no";
          pin_cores = "yes";
        };
      };
    };

    # kernel tuning
    boot.kernel.sysctl = {
      "vm.vfs_cache_pressure" = 50;
      "vm.dirty_ratio" = 10;
      "vm.dirty_background_ratio" = 5;
      "vm.swappiness" = 10; # prefer keeping game data in RAM
      "net.core.default_qdisc" = "fq";
      "net.ipv4.tcp_congestion_control" = "bbr";
    };
  };

  # default desktop: proprietary nvidia (Maxwell+ / GTX 900 and newer)
  flake.nixosModules.desktopConfiguration = _: {
    imports = [
      self.nixosModules.desktopBase
      self.nixosModules.nvidia
      self.nixosModules.gpuUnlock
      inputs.fortnite-fps.nixosModules.default
      inputs.nixos-eac.nixosModules.default
      self.nixosModules.eacBootEverywhere
    ];
    eac = {
      enable = true;
      autoEnrollKeys.enable = true;
    };
  };

  # nixos-eac only installs eac-boot in the normal system; inside the EAC boot,
  # forward to the current system profile's copy so `sudo eac-boot` works everywhere.
  flake.nixosModules.eacBootEverywhere = {
    config,
    lib,
    pkgs,
    ...
  }: {
    environment.systemPackages = lib.mkIf config.eac.isEacSystem [
      (pkgs.writeShellScriptBin "eac-boot" ''exec /nix/var/nix/profiles/system/sw/bin/eac-boot "$@"'')
    ];
  };

  # nouveau desktop: for old GPUs (Kepler, Fermi, etc.)
  flake.nixosModules.desktopNouveau = _: {
    imports = [
      self.nixosModules.desktopBase
      self.nixosModules.nouveau
    ];
  };
}
