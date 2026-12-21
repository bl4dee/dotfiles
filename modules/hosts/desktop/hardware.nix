_: {
  flake.nixosModules.desktopHardware = {
    lib,
    pkgs,
    modulesPath,
    ...
  }: {
    imports = [
      (modulesPath + "/installer/scan/not-detected.nix")
    ];

    boot.initrd.availableKernelModules = ["nvme" "xhci_pci" "ahci" "usbhid" "sd_mod"];
    boot.initrd.kernelModules = [];
    # nct6775: Nuvoton Super I/O on the ASRock B760M Pro-A/D4 (fans, voltages, board temps).
    # In-tree, so it also loads in the EAC boot. (it87 was for the old Gigabyte Z690.)
    boot.kernelModules = ["kvm-intel" "nct6775" "hid_apple"];

    # Root filesystem is btrfs on nvme0n1p2 with subvolumes.
    # The previous ext4 sda2 entries pointed to a separate, unmounted disk
    # and bricked any generation built from them ("root user is locked"
    # was systemd dropping to emergency mode after failing to mount a
    # nonexistent root). UUIDs verified via `lsblk -f`.
    fileSystems."/" = {
      device = "/dev/disk/by-uuid/98fa7bd9-7c18-4809-9e2d-d958e2f76c8c";
      fsType = "btrfs";
      options = ["subvol=@root" "compress=zstd" "noatime" "discard=async"];
    };

    fileSystems."/boot" = {
      device = "/dev/disk/by-uuid/BEB1-24AA";
      fsType = "vfat";
      options = ["fmask=0022" "dmask=0022"];
    };

    fileSystems."/nix" = {
      device = "/dev/disk/by-uuid/98fa7bd9-7c18-4809-9e2d-d958e2f76c8c";
      fsType = "btrfs";
      options = ["subvol=@nix" "compress=zstd" "noatime" "discard=async"];
    };

    fileSystems."/home" = {
      device = "/dev/disk/by-uuid/98fa7bd9-7c18-4809-9e2d-d958e2f76c8c";
      fsType = "btrfs";
      options = ["subvol=@home" "compress=zstd" "noatime" "discard=async"];
    };

    fileSystems."/var/log" = {
      device = "/dev/disk/by-uuid/98fa7bd9-7c18-4809-9e2d-d958e2f76c8c";
      fsType = "btrfs";
      options = ["subvol=@log" "compress=zstd" "noatime" "discard=async"];
    };

    swapDevices = [];

    networking.useDHCP = lib.mkDefault true;

    nixpkgs.hostPlatform = lib.mkDefault "x86_64-linux";
    # Early-load Intel microcode (nixpkgs has newer revisions than the BIOS ships, e.g. 0x137 vs 0x12F).
    hardware.cpu.intel.updateMicrocode = true;
  };
}
