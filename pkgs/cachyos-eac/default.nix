# Easy Anti-Cheat Linux v2 boot pieces from CachyOS, all used exactly as CachyOS signed them:
#   - linux-cachyos-eac kernel (CachyOS EAC CA signature, modules signed at build time)
#   - linux-cachyos-eac-nvidia-open modules (signed, built for that kernel)
#   - systemd-boot-cachyos-signed (the bootloader EAC expects in the measured chain)
#   - cachyos-eac-signing-key (the CA cert, to verify the above and to enroll in UEFI db)
# Plus NVIDIA userspace at the exact version the signed modules were built from.
# Based on github:Afterlight0338/fortnite-nixos-claudified (MIT).
#
# Updating: all CachyOS EAC packages share one pkgver-pkgrel. Bump pkgver/pkgrel, refresh the
# hashes, check `modinfo -F version nvidia.ko` in the new nvidia-open package and set
# nvidiaVersion + its hashes to match, and replace kernel-config with the new headers .config.
{
  lib,
  pkgs,
  stdenvNoCC,
  fetchurl,
  zstd,
  kmod,
}: let
  mirror = "https://mirror.cachyos.org/repo/x86_64/cachyos";
  pkgver = "7.3.7";
  pkgrel = "3";

  kernel = import ./kernel.nix {
    inherit lib stdenvNoCC fetchurl zstd kmod;
    sources.kernel = {
      pkgname = "linux-cachyos-eac";
      inherit pkgver pkgrel;
      modDirVersion = "${pkgver}-${pkgrel}-cachyos-eac";
      url = "${mirror}/linux-cachyos-eac-${pkgver}-${pkgrel}-x86_64.pkg.tar.zst";
      hash = "sha256-HwFpVfMGTW0ui8KSYP62ps7hXAXOqGVqk1t1kNNNTMM=";
    };
  };

  # Arch package unpacked verbatim (only usr/lib), signatures untouched.
  nvidiaModules = stdenvNoCC.mkDerivation {
    name = "linux-cachyos-eac-nvidia-open-${pkgver}-${pkgrel}";
    src = fetchurl {
      url = "${mirror}/linux-cachyos-eac-nvidia-open-${pkgver}-${pkgrel}-x86_64.pkg.tar.zst";
      hash = "sha256-3/l5p9AWC3tlnOW2xQ3ph7cXsAZ+ZGPOTxk/2hcqjfA=";
    };
    nativeBuildInputs = [zstd];
    dontConfigure = true;
    dontBuild = true;
    dontFixup = true;
    unpackPhase = ''tar --zstd -xf "$src"'';
    # Empty per-module .ko.cer: nixpkgs' module aggregator concatenates them
    installPhase = ''
      mkdir -p $out && cp -a usr/lib $out/
      for m in $out/lib/modules/*/extramodules/*.ko.zst; do touch "''${m%.zst}.cer"; done
    '';
  };

  # Userspace only. nixpkgs builds kernel modules in passthru (.open/.bin), so `.open`
  # is swapped for the signed prebuilt modules above.
  nvidiaVersion = "620.85.02";
  nvidia =
    (pkgs.linuxPackages.nvidiaPackages.mkDriver {
      version = nvidiaVersion;
      sha256_64bit = "sha256-fk2KHmkMo9S5vVZQ0ZRQuGTvlw600Kizp038uEOV5TQ=";
      openSha256 = lib.fakeHash; # never fetched (.open replaced); non-null so GSP firmware is installed
      settingsSha256 = "sha256-FNI2CPrH4Bwde4lHH4jiR8veuZLkz9mzJqnYfRRkMws=";
      persistencedSha256 = "sha256-VpnStvOPKS7teaUY3enObBuDSaS4F1p71ZyXBV8T8as=";
    }).overrideAttrs
    (old: {
      passthru = old.passthru // {open = nvidiaModules;};
    });

  signedSystemdBoot = stdenvNoCC.mkDerivation {
    name = "systemd-boot-cachyos-signed-262.2_1-1";
    src = fetchurl {
      url = "${mirror}/systemd-boot-cachyos-signed-262.2_1-1-x86_64.pkg.tar.zst";
      hash = "sha256-VVOov5qZydkkFEFOmRT7A1YIrr8AnDea8NNnJXqt/KY=";
    };
    nativeBuildInputs = [zstd];
    dontFixup = true;
    unpackPhase = ''tar --zstd -xf "$src"'';
    installPhase = "install -Dm644 usr/lib/systemd/boot/efi/systemd-bootx64.efi.signed $out/systemd-bootx64.efi";
  };

  signingKey = stdenvNoCC.mkDerivation {
    name = "cachyos-eac-signing-key-1-2";
    src = fetchurl {
      url = "${mirror}/cachyos-eac-signing-key-1-2-any.pkg.tar.zst";
      hash = "sha256-qnr47+0KwggYoPxCMiFQckI3arqzJJusQVJN3ztLxI0=";
    };
    nativeBuildInputs = [zstd];
    unpackPhase = ''tar --zstd -xf "$src"'';
    installPhase = ''
      install -Dm644 usr/share/cachyos-eac/cachyos-eac-ca.crt $out/cachyos-eac-ca.crt
      install -Dm644 usr/share/cachyos-eac/cachyos-eac-ca.der $out/cachyos-eac-ca.der
    '';
  };
in {
  inherit kernel nvidia nvidiaModules signedSystemdBoot signingKey;
  linuxPackages = lib.makeExtensible (self: {
    inherit kernel;
    inherit (pkgs) stdenv;
    kernelAtLeast = lib.versionAtLeast kernel.version;
    kernelOlder = lib.versionOlder kernel.version;
    # so modules that default to kernelPackages.nvidiaPackages.* still evaluate
    inherit (pkgs.linuxPackages) nvidiaPackages;
  });
}
