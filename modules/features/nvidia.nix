_: {
  flake.nixosModules.nvidia = {
    config,
    lib,
    pkgs,
    ...
  }: {
    hardware.graphics.enable = true;
    services.xserver.videoDrivers = ["nvidia"];
    hardware.nvidia = {
      modesetting.enable = true;
      powerManagement.enable = false;
      powerManagement.finegrained = false;
      # open kernel modules (Turing+): required by nixos-eac, CachyOS only signs nvidia-open
      open = true;
      nvidiaSettings = true;
      package = config.boot.kernelPackages.nvidiaPackages.production;
    };

    # NVIDIA shader disk cache (OpenGL + Vulkan, so also DXVK/vkd3d games under Proton):
    # default cap is 1 GB and the driver prunes old entries, which makes big games like
    # Fortnite recompile shaders mid-match (stutter). 10 GB + no cleanup. Set system-wide:
    # per-game launch options reportedly don't always take effect.
    environment.variables = {
      __GL_SHADER_DISK_CACHE_SIZE = "10737418240";
      __GL_SHADER_DISK_CACHE_SKIP_CLEANUP = "1";
    };

    # Disable PCIe Active State Power Management (ASPM).
    # On Linux, ASPM causes NVIDIA GPUs to get stuck at PCIe Gen 1 (2.5 GT/s)
    # instead of Gen 3 (8.0 GT/s), tanking bandwidth and producing 10-15 FPS
    # in benchmarks instead of the expected 100+.
    boot.kernelParams = ["pcie_aspm=off" "pcie_port_pm=off"];

    # NVreg_DynamicPowerManagement=0: disables RTD3 power cycling entirely.
    #   RTD3 is Ampere+ only; on Turing it causes continuous P0<->P8 oscillation,
    #   erratic fan cycling, and severely reduced sustained GPU performance.
    boot.extraModprobeConfig = ''
      options nvidia NVreg_DynamicPowerManagement=0
    '';
  };
}
