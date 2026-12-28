# NixOS Generation Changelog

## Retroactive History (pre-changelog)

### Generations 27-35 — 2026-04-05

**Changes:** Migration day. Switched to AMD CPU / systemd-boot, migrated desktop to 1TB NVMe with btrfs subvolumes, moved imperative nix profile packages into flake, added openrazer, removed old laptop config, added performance tracking with package diff between generations. Gen 30 tested an older nixpkgs snapshot (kernel 6.18.2), gen 34 tested unstable nixpkgs (kernel 6.19.10).

**Why:** Full system migration to new hardware/disk layout and flake restructure.

### Generations 36-38 — 2026-04-05 to 2026-04-06

**Changes:** Added imsprog to flake.

**Why:** Needed imsprog tool.

### Generations 39-41 — 2026-04-07

**Changes:** Minor rebuilds, stable config. Gen 40 (Apr 17) was another unstable nixpkgs test (kernel 6.19.11).

**Why:** Testing and stabilization after migration.

### Generation 42 — 2026-05-24

**Changes:** Unknown — no matching GitHub commits. Likely a local-only change or flake update.

**Why:** Unknown.

### Generations 43-45 — 2026-07-11 to 2026-07-13

**Changes:** Added HP Omen Max 16 laptop host, fixed Hyprland GPU list crash on laptop, disabled panel self refresh, forced performance profile on AC, set NVIDIA GPU rendering on laptop, removed rustdesk, updated determinate to 3.21.2, fixed openrazer src fetch.

**Why:** Setting up new laptop and cleaning up packages.

### Generation 46 — 2026-08-04

**Changes:** Unknown — no matching GitHub commits. Likely nvidia.nix or common.nix tweaks during GPU testing sessions.

**Why:** GPU testing period.

### Generation 47 — 2026-08-05 (LAST STABLE)

**Changes:** Created amd-gpu.nix module (not imported). Tested RX 480 (worked) and GeForce 210 (black screen — nvidia 580.x doesn't support it). AMD module import was rolled back in the same session.

**Why:** Attempting multi-GPU-vendor support for GPU testing workflow.

### Generation 48 — 2026-08-06 (BROKEN — REMOVED)

**Changes:** Modified nvidia.nix: enabled modesetting, added `boot.blacklistedKernelModules = lib.mkForce ["nvidiafb"]` to un-blacklist nouveau as fallback for old GPUs.

**Why:** Tried to make old unsupported NVIDIA GPUs (Kepler, GeForce 210) auto-fall-back to nouveau.

**Failure:** Display dies after login. The mkForce overrode NixOS's default nouveau blacklist, causing nouveau + proprietary nvidia to both load and conflict.

### Generation 49 — 2026-08-11 (BROKEN — REMOVED)

**Changes:** Added GameMode config and gamescope for CS2 optimization. Built on top of gen 48's broken nvidia.nix.

**Why:** CS2 performance tuning, but inherited the display-breaking nvidia.nix from gen 48.

**Failure:** Same display death as gen 48 — nouveau/nvidia conflict.

---

## Active Changelog

_Entries below are logged automatically by Claude Code after each rebuild._

### Generation 48 — 2026-11-05

**Changes:**
- Reverted broken nvidia.nix: removed `boot.blacklistedKernelModules = lib.mkForce ["nvidiafb"]` (the nouveau fallback hack that killed display in old gens 48-49)
- Refactored desktop config: split `desktopConfiguration` into `desktopBase` (shared) + `desktopConfiguration` (base + nvidia) + `desktopNouveau` (base + nouveau)
- Created `modules/features/nouveau.nix`: uses modesetting driver, blacklists all proprietary nvidia modules, lets nouveau auto-load for old GPUs (Kepler, Fermi, etc.)
- Added `nixosConfigurations.nouveau` flake output for a separate boot profile
- Added CLAUDE.md and CHANGELOG.md to repo

**Why:** Enable hassle-free testing of old legacy GPUs (GTX 510, 770, etc.) alongside modern cards. Instead of the failed nouveau+nvidia dual-load approach, this uses separate boot profiles — pick "nvidia" or "nouveau" from systemd-boot menu. Nouveau profile built with: `sudo nixos-rebuild boot -p nouveau --flake ~/dotfiles#nouveau`

### Nouveau Profile Generation 1 — 2026-11-05 (rebuilt)

**Changes:**
- Rebuilt nouveau boot profile after removing `boot.initrd.kernelModules = ["nouveau"]` — it was pulling 835MB of firmware into the initrd, filling the 1GB ESP
- Kept `WLR_RENDERER=gles2` for old GPUs that lack working Vulkan
- Cleaned up stale boot entries and temp files from failed installs
- Added `unigine-superposition` to system packages in common.nix

**Why:** Original nouveau initrd was too large for the ESP. Nouveau loads fine during normal boot without being in the initrd. GLES2 renderer fallback added to prevent Hyprland black screen on old GPUs without NVK Vulkan support.

### Generation 50 — 2026-11-09

**Changes:**
- Added `kdotool` to system packages for GPU-T window positioning script
- Nouveau profile: changed `iommu=pt` to `amd_iommu=off` — passthrough mode wasn't enough to fix framebuffer corruption on Tesla-era GPUs (9500 GT)
- Updated GPU-T binary to latest main branch (built from source) — adds PCI sysfs directory-walking fallback for detecting old GPUs without a loaded driver
- Set default boot entry to latest nvidia generation
- Configured KDE to start with empty session (no window restore)
- Added GPU-T dual-window autostart script

**Why:** 9500 GT caused AMD-Vi page faults and framebuffer corruption even with iommu=pt. Full IOMMU disable needed for Tesla-era nouveau. GPU-T update enables old GPU detection on normal nvidia build without needing nouveau at all.

### Generation 51 — 2026-11-30

**Changes:**
- Major flake update: nixpkgs March 2026 → November 2026, kernel 6.18.65, systemd 262.2
- Removed `boot.initrd.systemd.enable = true` from desktop and laptop configs (scripted initrd removed upstream, systemd initrd is now the only option)
- Migrated `noctalia-shell` → `noctalia` (v5) in noctalia.nix and hyprland.nix
- Temporarily disabled openrazer module (kernel 6.18.65 changed `hid_report_raw_event` API, breaks build)
- CoolerControl updated to latest nixpkgs version

**Why:** System-wide package update (~8 months of nixpkgs changes). OpenRazer disabled as stopgap until the fork is updated for the new kernel HID API. libvirtd failed to start (encrypted credentials issue — pre-existing, unrelated to this update).

### Generations 52-57 — 2026-11-30

**Changes:**
- Fixed Plasma session missing from tuigreet: registered Plasma as UWSM compositor (plasma 6.8+ dropped wayland-sessions .desktop)
- Fixed kvm-amd → kvm-intel (desktop has i9-12900KF, not AMD)
- Added out-of-tree it87 kernel module for Gigabyte Z690 UD AX DDR4 IT8689E Super IO fan control
- Added hid_apple module with fnmode=2 for Keychron keyboard F-key support
- Fixed libvirtd TPM encrypted credentials (regenerated key)
- Fixed protonvpn-gui → proton-vpn rename, added home.pointerCursor.enable
- Removed GPU-T dual window autostart
- Added osu-lazer to gaming packages

**Why:** Post-update fixes: Plasma 6.8 session registration changed, motherboard fan control needed out-of-tree driver, Keychron F-keys needed hid_apple, various service and deprecation fixes.

### Generations 58-59 — 2026-11-30

**Changes:**
- Swapped `osu-lazer` (source build) → `osu-lazer-bin` (official build, same 2026.1117.0)
- Added `ungoogled-chromium`
- Forced Home Manager to overwrite `~/.config/mimeapps.list` (`xdg.configFile."mimeapps.list".force = true`)
- Also committed previously uncommitted edits: LACT daemon only starts when amdgpu is loaded, `gddrescue` → `ddrescue` rename, libvirt qemu_kvm/runAsRoot + virt-manager/dconf/virt-viewer/virtio-win
- Migrated osu! user data from old macOS install into `~/.local/share/osu` (not in repo)

**Why:** osu! servers reject the nixpkgs source build for online features ("not supported on this version of the game"), only official builds are accepted. Gen 58 failed Home Manager activation because osu! rewrote mimeapps.list at runtime (Discord handler) and a stale `.hm-backup` blocked the backup; gen 59 fixed that with `force = true`.

### Generation 60 — 2026-11-30

**Changes:**
- Sober (Roblox) is now actually managed by nix-flatpak: removed the stray per-user install (1.6.5) so the declared system install takes effect — now Sober 1.8.0 (system, flathub). User data in `~/.var/app/org.vinegarhq.Sober` kept.
- Enabled `services.flatpak.update.onActivation` and weekly `services.flatpak.update.auto`
- Removed broken user `sober` flatpak remote (sober.vinegarhq.org/repo, failed GPG summary check) — not in repo

**Why:** Checked Roblox-on-Linux options; Sober is still the only working native player (Wine/Proton blocked by Hyperion, Vinegar is Studio-only). The nix config declared Sober but nix-flatpak skipped it because a user-level copy existed, so it was unmanaged and stale.

### Generation 61 — 2026-12-01

**Changes:**
- Added ArtCraft open-source Adobe replacements (nixpkgs, Home Manager `desktop.nix`): `photocraft` 0.23.1 (Photoshop), `vectorcraft` 0.24.1 (Illustrator), `filmcraft` 0.20.1 (Premiere), `pdfcraft` 0.21.1 (Acrobat)
- Removed stale imperative `nix profile` install of `protonvpn-gui` 4.15.0 — not in repo

**Why:** Wanted open-source clones of Photoshop/Illustrator/Premiere/Acrobat. Proton VPN appeared not to update on rebuild because the old `~/.nix-profile` copy came first on PATH and shadowed the declared Home Manager package (4.19.1).

### Generation 64 — 2026-12-01

**Changes:**
- Added `librepods` 0.2.5 (nixpkgs, Home Manager `desktop.nix`): AirPods battery, noise control and ear detection on Linux
- Added Plasma wallpaper plugins via local packages: `pkgs/plasma-wallpaper-shader.nix` (live GLSL shader wallpapers) and `pkgs/plasma-smart-video-wallpaper-reborn.nix` (video wallpapers)

**Why:** Wanted AirPods features on Linux. The wallpaper packages were already in the working tree from an earlier session and went out with this rebuild.

### Generation 65 — 2026-12-01

**Changes:**
- Desktop wifi (Intel AX201 CNVi, `iwlwifi`): disabled power saving (`networking.networkmanager.wifi.powersave = false`, `iwlwifi power_save=0`, `iwlmvm power_scheme=1`)
- Set regulatory domain to US (`cfg80211 ieee80211_regdom=US`, `hardware.wirelessRegulatoryDatabase = true`) instead of the restrictive world domain `00`
- Baseline before change: -68 dBm on 5 GHz ch 153, VHT (Wi-Fi 5) link, RX 390 / TX 87 Mbit/s, ~29% TX retries; speedtest 88.6 down / 39.6 up Mbit/s

**Why:** Slow wifi from another room. Driver/firmware were already current (iwlwifi fw 89, kernel 6.18). The switch reported a failure only because `flatpak-managed-install` couldn't resolve DNS while NetworkManager restarted; it retries on its own. iwlwifi module options need a reboot to take effect.

### Generation 67 — 2026-12-01

**Changes:**
- New `modules/features/fonts.nix` (`nixosModules.fonts`), imported on desktop and laptop: system-wide `fonts.packages` with `google-fonts` (full library), Noto incl. CJK + color emoji, Twemoji, Unifont, Liberation, DejaVu, TeX Gyre, Ubuntu, Cantarell, Adwaita, Overpass, Geist, Recursive, Libertinus, EB Garamond, Junicode, League of Moveable Type, Atkinson Hyperlegible Next, M+, mono fonts (JetBrains Mono, Fira Code, Cascadia, Iosevka, Hack, Victor Mono, Monaspace, Commit Mono, Intel One Mono, Maple Mono, Departure Mono), Nerd Fonts (Symbols, FiraCode, Iosevka, Hack, CaskaydiaCove, Meslo, UbuntuMono, GeistMono), and icon fonts (Font Awesome, Material Design Icons, Material Symbols). Also `enableDefaultPackages` and `fontDir.enable`.
- Vesktop moved from nixpkgs (Home Manager `desktop.nix`) to flatpak `dev.vencord.Vesktop` (`flatpak.nix`)

**Why:** Wanted a large set of free/open-source fonts available system-wide. Costs ~6 GB (mostly google-fonts, Iosevka, Noto CJK); drop `google-fonts` first if space or font-menu length becomes a problem. Vesktop: nixpkgs lagged at 1.6.9, which broke on Discord/Vencord updates; the change was already in the working tree and went out with this rebuild.

### Generation 68 — 2026-12-02

**Changes:**
- New flake input `claude-desktop` (`github:poeck/claude-desktop-nix-flake`, follows nixpkgs), which packages Anthropic's official Linux beta `.deb`
- New `modules/features/claude-desktop.nix` (`nixosModules.claudeDesktop`), imported on desktop: `programs.claude-desktop.enable = true` (claude-desktop 2.9939.4). The module also enables an xdg portal with the GTK backend.

**Why:** Wanted the Claude desktop app (Chat, Cowork, Claude Code) on Linux. Anthropic only ships it as a Debian/Ubuntu `.deb`, so it comes in through a flake that wraps the official package. Beta limits: no Computer Use, no voice input. Run `nix flake update claude-desktop` to pick up new versions.

### Generation 69 — 2026-12-02

**Changes:**
- `modules/features/claude-desktop.nix`: build claude-desktop with a patched `xdg-utils` whose `xdg-open` runs `unset LD_LIBRARY_PATH` before calling the real `xdg-open`

**Why:** "Continue with Google" in Claude desktop opened a window that closed right away. The app wrapper adds its own libs to `LD_LIBRARY_PATH`, including nss 3.125. The Firefox it launches inherited that path and failed on start with `version NSS_3.126 not found`, so the Google sign-in page never loaded.

### Generations 70-72 — 2026-12-05

**Changes:**
- nixpkgs bumped `e713fda` (2026-11-29) → `c555305` (2026-12-01). Brings the upstream Obsidian fix (NixOS/nixpkgs#595024): Obsidian now runs on Electron 43.8.12 instead of 45.4.1
- `development.nix`: added `nodejs` (needed by the GSD Claude Code hooks) and `geekbench` (v7, run with `geekbench7`)
- `desktop.nix`: added `faugus-launcher` (Windows games/apps via UMU-Launcher)
- Added `modules/features/fortnite-eac.nix` and `pkgs/cachyos-eac/` (CachyOS signed EAC kernel specialisation), but the import in `hosts/desktop/configuration.nix` is **commented out**, so none of it is active

**Why:** Obsidian 1.15.1 on Electron >=44.11.5/45.4.0 threw `Cannot read properties of undefined (reading 'origin')` at startup, never finished indexing, and couldn't rename notes (stuck as "Untitled"); see NixOS/nixpkgs#594743. GSD hooks were failing with `node: command not found`. Geekbench and Faugus were wanted for benchmarking and running Windows apps. The first `switch` attempt froze the PC mid-build (no OOM or GPU error logged; likely memory pressure from 24 parallel jobs on 15 GB RAM), so later rebuilds used `--max-jobs 4`. The Fortnite EAC module was left disabled because it re-signs boot files for Secure Boot and should be turned on deliberately.

### Generations 73-75 — 2026-12-05

**Changes:**
- `desktop.nix`: added `qbittorrent`; briefly added `hydralauncher`, then removed it along with `faugus-launcher`
- New `pkgs/heronite.nix`: Heronite 2.1.0 game launcher (not in nixpkgs), wrapping the official AppImage with `appimageTools.wrapType2` and bundling `bubblewrap` for its per-game sandbox. The release's `SHA256SUMS` and AppImage were verified with minisign against the public key in Heronite's updater (`crates/update/src/lib.rs`) before pinning the hash

**Why:** Wanted a launcher that can sandbox Windows games (no network, no home folder) instead of running them with full user access through plain Wine/Proton. Heronite's self-updater can't write to the Nix store; update by bumping the version in `pkgs/heronite.nix` after verifying the new release's signature. The sandbox runs nested inside the AppImage's FHS bubblewrap; not yet confirmed working.

### Generation 77 — 2026-12-05

**Changes:** `pkgs/heronite.nix`: added `python3` to the FHS env's `extraPkgs`

**Why:** Every sandboxed Proton launch from Heronite failed with `env: 'python3': No such file or directory` (exit 127). Proton's launcher is `#!/usr/bin/env python3`, and the per-game sandbox mounts a tmpfs over `/run` (hiding `/run/current-system/sw/bin`) and doesn't bind `/.host-etc` (so `/etc/profiles/per-user/*/bin` is dangling). Putting python3 in the FHS env's `/usr/bin` makes it visible, since the sandbox binds `/usr`. Heronite must be fully quit and restarted to pick up the new env.

### Generation 78 — 2026-12-05

**Changes:**
- `pkgs/heronite.nix`: `multiArch = true` (32-bit libs and `/lib/ld-linux.so.2` in the FHS env) and `gnutls` added to `extraPkgs`
- AB Download Manager: added in gen 77 (`pkgs/ab-download-manager.nix`, official 1.11.4 tarball checked against GitHub's asset digest), then removed in gen 78 at the user's request; package file deleted

**Why:** 32-bit Windows programs (e.g. game installers) failed in Heronite's sandbox with `/lib/ld-linux.so.2: could not open` / error 731, because the AppImage FHS env only had 64-bit libs and Wine's 32-bit loader was missing. gnutls fixes Wine's `failed to load libgnutls` (no TLS/crypto). Confirmed: a 32-bit installer now runs sandboxed.

### Generation 79 — 2026-12-06

**Changes:**
- `flake.nix`: added `lanzaboote` (v1.2.0) and `nixos-eac` (github:jaxxen-dev/nixos-eac) inputs
- `hosts/desktop/configuration.nix`: lanzaboote replaces systemd-boot (`pkiBundle = /var/lib/sbctl`, `autoGenerateKeys`, `autoEnrollKeys` with Microsoft keys kept); `eac.enable` + `eac.autoEnrollKeys.enable` on the nvidia desktop
- `features/nvidia.nix`: `hardware.nvidia.open = true` (nixos-eac requires it; CachyOS only signs nvidia-open)
- `features/fortnite-eac.nix`: cut down to the `epic-games` launcher wrapper; old hand-made CachyOS EAC specialisation and `pkgs/cachyos-eac/` removed (nixos-eac replaces them)
- `cryptorecovery.nix` (apfs) and `hosts/desktop/hardware.nix` (it87): out-of-tree module packages made optional, since the EAC system's CachyOS kernel has neither

**Why:** Fortnite on Linux (Epic's EAC Linux v2 beta, 2026-12-02). EAC needs a boot chain signed by a distro key Epic trusts; NixOS has none, so nixos-eac boots a second NixOS system on CachyOS's signed EAC kernel + signed nvidia-open modules through CachyOS's signed systemd-boot. Normal boots stay on the regular kernel, signed by lanzaboote.

### Generation 80 — 2026-12-06

**Changes:**
- `features/common.nix`: user `blink` added to the `gamemode` group
- `hosts/desktop/configuration.nix`: gamemode `gpu.gpu_device = 1`
- `features/fortnite-eac.nix`: `epic-games` now watches for `FortniteClient-Win64-Shipping.exe` and requests gamemode for its PID (`gamemoded -r<pid>`) while it runs

**Why:** Fortnite works (EAC accepted the nixos-eac boot), but gamemode never applied: the Epic launcher can't start games via `gamemoderun`, the CPU governor change failed with polkit "Not authorized" (user wasn't in the `gamemode` group), and GPU tweaks were skipped because the NVIDIA card is `card1`, not `card0`. Built with `nixos-rebuild boot` (not switch) because it was run from the EAC boot, whose NVIDIA module version differs from the regular system's; `sudo eac-boot` picks up the new EAC system.

### Generation 81 — 2026-12-07

**Changes:** nvidia.nix sets `__GL_SHADER_DISK_CACHE_SIZE=10737418240` (10 GB) and `__GL_SHADER_DISK_CACHE_SKIP_CLEANUP=1` system-wide.

**Why:** NVIDIA's shader disk cache defaults to 1 GB and prunes old entries. `~/.cache/nvidia/GLCache` was already at ~900 MB from Fortnite, so shaders were being recompiled mid-match (stutter in fights). Set system-wide because per-game launch options reportedly don't always take effect.

### Generations 82–84 — 2026-12-08

**Changes:** Replaced the local `fortniteEac` module (modules/features/fortnite-eac.nix, now deleted) with the module from my public guide, github:bl4dee/fortnite-linux-fps-guide (`inputs.fortnite-fps.nixosModules.default`). Gens 82–84 were test builds against a local copy of it. The module provides:
- `epic-games`: auto-pins to the P-cores (`/sys/devices/cpu_core/cpus`), sets `VKD3D_DISABLE_EXTENSIONS=VK_NV_raw_access_chains` (Xid 109 fix for Performance mode), sets `APPIMAGE` so the launcher can update itself, restarts it after an update, and removes old unpacked copies.
- A `performance-power-profile` service hooked to power-profiles-daemon (`powerprofilesctl set performance` at boot).
- 10 GB NVIDIA/Mesa shader cache.

**Why:** Make the Fortnite FPS setup automatic and shareable. Found during testing: `powerManagement.cpuFreqGovernor` fails to build with the nixos-eac kernel (no `cpupower`); power-profiles-daemon overrides the governor anyway; `wantedBy = multi-user.target` made an ordering cycle with power-profiles-daemon; the launcher's "Update failed" dialog was caused by `APPIMAGE` being unset. Verified in game: pinned to 0-15, Xid fix present, profile performance, no Xid errors, launcher updated 0.130 → 0.131 automatically.

### Generation 85 — 2026-12-08

**Changes:** No config changes since commit 131a1d0; first generation built from the committed config with `fortnite-fps` pointing at GitHub (github:bl4dee/fortnite-linux-fps-guide/365450e) instead of the local test copy.

**Why:** Install the tested launcher wrapper (self-update fix) permanently.

### Generation 86 — 2026-12-08

**Changes:** New `eacBootEverywhere` module in hosts/desktop/configuration.nix: inside the EAC system (`config.eac.isEacSystem`), installs an `eac-boot` that forwards to `/nix/var/nix/profiles/system/sw/bin/eac-boot`. The normal system keeps nixos-eac's own `eac-boot`.

**Why:** nixos-eac only installs `eac-boot` in the normal system, so `sudo eac-boot` failed with "command not found" whenever run from inside the EAC boot.

### Generation 88 — 2026-12-11

**Changes:** hosts/desktop/configuration.nix: enabled `services.earlyoom` (kills the largest process at <5% RAM and <10% zram free, prefers compiler/linker/node processes, avoids kwin/plasmashell; shows a desktop notification). Capped Nix builds at `cores = 8`, `max-jobs = 2` (was 0/auto: all 24 threads per build, up to 24 builds). Set journald `SyncIntervalSec=15s` (default 5 min). Added a `memlog` service that logs available RAM, free zram, memory pressure and the top 3 processes every 10s (`journalctl -b -1 -u memlog | tail -30` after a freeze).

**Why:** Two hard freezes (Dec 10 14:17, Dec 11 20:17) with no kernel panic, GPU error or pstore dump. The Dec 10 log ends with growing libinput "system is too slow" lag, and the Dec 11 freeze followed a from-source Lemonade nix build. Most likely memory exhaustion: systemd-oomd was running but monitored no cgroups, so nothing was killed and the system thrashed on zram. The journal sync change and memlog are there so the next freeze leaves a record.

### Generation 89 — 2026-12-11

**Changes:** New `modules/features/lemonade.nix` (imported in hosts/desktop): runs Lemonade Server (lemonade-sdk/lemonade) as the official container `ghcr.io/lemonade-sdk/lemonade-server:latest` via `virtualisation.oci-containers` (docker), published on 127.0.0.1:13305 only, with named volumes for models, backends and config. Enabled `hardware.nvidia-container-toolkit` and passed the GPU in with CDI (`--device=nvidia.com/gpu=all`). Installed the `llamacpp:cuda` backend inside the container: a small test model runs on the RTX 3080 at about 450 tok/s.

**Why:** Install Lemonade. It isn't in nixpkgs (nixpkgs' `lemonade` is an unrelated clipboard tool), and Docker is one of upstream's supported Linux installs, so no custom packaging is needed. The earlier from-source attempt (untracked `pkgs/lemonade-server.nix`) is unused.

### Generation 90 — 2026-12-11

**Changes:** Removed `services.ollama.enable` from modules/features/common.nix (affects desktop and laptop). The models in ~/.ollama (12 GB) are left on disk.

**Why:** Replaced by Lemonade Server (gen 89).

### Generations 92–95 — 2026-12-12

**Changes:**
- Local AI config (private): kept in `~/nix-private` on the desktop, not in this repo.
- Also in gen 92 (made in another session): `modules/features/gpu-unlock.nix` (Zagitta/gpu-unlock, lifts the GeForce FP16/BF16 half-rate cap; loads from the initrd, so it needs a reboot) and the ungoogled-chromium change in `modules/home/desktop.nix` (`programs.chromium` with the Proton VPN extension pinned).
- Generation 91 (2026-12-12 01:55) was built but not logged; what it contained is unknown.


### Generation 97 — 2026-12-20

**Changes:**
- `nix flake update nixos-eac`: 6946533 (2026-12-06) → e7d94c1 (2026-12-19). Picks up the CachyOS EAC kernel 7.3.9-1 and the fix for the EAC kernel override recursing.
- `modules/features/virtualization.nix`: commented out `virtio-win` (Windows VM driver ISO, ~530 MB from the slow fedorapeople mirror; it stalled the rebuild). Re-enable it if a Windows guest is ever set up.
- Generation 96 (2026-12-16, private local AI input moved out of the repo) was not logged separately.

**Why:** keep the signed EAC kernel current so Fortnite's anti-cheat keeps accepting the boot. Built with `nixos-rebuild boot` (`--override-input private path:$HOME/nix-private`); enter it with `sudo eac-boot`.

### Generation 98 — 2026-12-20

**Changes:**
- `hardware.nix`: replaced the leftover `hardware.cpu.amd.updateMicrocode` with `hardware.cpu.intel.updateMicrocode = true`. Microcode now loads early as 0x137 (nixpkgs microcode-intel 20261110) instead of the BIOS's 0x12F; BIOS 8.02 is still installed (9.02 only ships 0x133).
- Sensors: dropped the Gigabyte-era `it87` module, its out-of-tree package and `options it87 ...`; load in-tree `nct6775` instead. Detects the ASRock B760M Pro-A/D4's NCT6798D (fans, SYSTIN/CPUTIN/AUXTIN); no `acpi_enforce_resources=lax` needed. In-tree, so it is also available in the EAC boot.

**Why:** config still carried settings from the old AMD and Gigabyte Z690 boards, so Intel microcode updates and motherboard fan/temperature sensors were missing.

### Generation 99 — 2026-12-21

**Changes:**
- `modules/hosts/desktop/configuration.nix`: PipeWire filter-chain `91-voice-eq` adds a virtual mic "Mic (Deep Voice)" (`voice_eq_source`) fed by the Brio 101 webcam mic. EQ: high-pass 80 Hz, +4 dB low shelf at 160 Hz, -2.5 dB at 400 Hz, -2 dB at 4.5 kHz, -2 dB high shelf above 10 kHz. Select it as the input in Discord. Tweak depth via `Gain` on the `warm` node.
- Not in nix: JamesDSP (`~/.config/jamesdsp`) got two presets. "Music" is the old bass-heavy setup. "Gaming" is for footsteps: bass boost/crossfeed/compander off, -3 dB low end, +1 to +3 dB at 1.6-6.3 kHz. Switch with `jamesdsp --load-preset Gaming|Music`.

**Why:** a warmer, deeper mic voice in voice chat without overdoing it. The switch reported status 4 only because `libvirtd` failed. That failure predates this generation: its TPM-sealed `/var/lib/libvirt/secrets/secrets-encryption-key` was sealed to the old Gigabyte board's TPM. PipeWire needs a restart after the switch (`systemctl --user restart pipewire wireplumber`).

### Generation 100 — 2026-12-25

**Changes:**
- `modules/home/desktop.nix`: added `mission-center` (Task Manager-style system monitor).
- `modules/home/development.nix`: added `t3code` (GUI for claude-code, opencode, etc.; pulls in codex and electron).

**Why:** not recorded at the time; logged afterwards together with generation 101.

### Generation 101 — 2026-12-27

**Changes:**
- `flake.nix`: new input `apple-fonts` (Lyndeno/apple-fonts.nix), which extracts SF Pro from Apple's official DMG. Not in nixpkgs.
- `modules/features/fonts.nix`: installs `sf-pro` (SF Pro, Display, Text, Rounded; ~310 MB) and adds fontconfig aliases mapping `-apple-system` and `BlinkMacSystemFont` to SF Pro. The default `sans-serif` is unchanged.

**Why:** have San Francisco available, and make CSS `font-family: -apple-system, sans-serif` render in it. Checked in Chromium and Firefox. Test with `fc-match ':family=-apple-system'` (without `:family=` the dashes are misparsed).

## Fortnite / EAC

One-time firmware setup (done 2026-12-06):
1. `nixos-rebuild boot` with lanzaboote, reboot: lanzaboote generates sbctl keys and prepares auto-enrollment.
2. The Gigabyte BIOS installed its factory keys when Secure Boot was first turned on, so enrollment never happened ("invalid boot signature"). Fix: BIOS → Secure Boot Mode: Custom → Key Management → delete all keys / Reset To Setup Mode, answer **No** to installing factory keys, keep Secure Boot off, boot once so systemd-boot enrolls the keys (`mokutil --pk` shows `CN=Platform Key`).
3. Turn Secure Boot on (don't restore factory keys). `eac-auto-enroll.service` then appends the CachyOS EAC CA to db (backups in `/var/lib/nixos-eac/`) and creates firmware entry `NixOS EAC`.

Day to day: `sudo eac-boot` reboots once into the EAC system; `sudo eac-status` checks it there; `epic-games` starts the Epic launcher AppImage from ~/Downloads. If the EAC service won't install: `sudo easyanticheat_eos authorizeuser --uid=1000`.
