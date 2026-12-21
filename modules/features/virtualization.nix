_: {
  flake.nixosModules.virtualization = {pkgs, ...}: {
    virtualisation.docker.enable = true;
    virtualisation.libvirtd = {
      enable = true;
      qemu = {
        package = pkgs.qemu_kvm;
        runAsRoot = true;
        swtpm.enable = true;
        # OVMF is automatically provided by recent nixpkgs — the explicit
        # `qemu.ovmf` submodule was removed. (Previously, the absence of an
        # OVMF package caused libvirtd-config-start to die with
        # `cp: missing destination file operand` — that's fixed for free here.)
      };
    };
    virtualisation.spiceUSBRedirection.enable = true;
    services.spice-vdagentd.enable = true;
    services.qemuGuest.enable = true;

    # virt-manager needs dconf for its settings storage
    programs.virt-manager.enable = true;
    programs.dconf.enable = true;

    # CH341A USB SPI programmer — allow libvirt/user access
    services.udev.extraRules = ''
      SUBSYSTEM=="usb", ATTR{idVendor}=="1a86", ATTR{idProduct}=="5512", MODE="0666", TAG+="uaccess"
    '';

    environment.systemPackages = with pkgs; [
      virt-manager
      virt-viewer       # standalone SPICE console viewer
      qemu
      spice-gtk
      libvirt
      dnsmasq
      phodav
      # virtio-win      # disabled 2026-12-20: ~530 MB ISO from slow fedorapeople mirror; re-enable for a Windows VM
    ];
  };
}
