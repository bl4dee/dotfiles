_: {
  # Zagitta/gpu-unlock: lifts the GeForce half-rate cap on FP16/BF16/TF32 tensor math
  # (FP32 accumulate). Packaged in nixpkgs as kernelPackages.gpu-unlock (+ .firmware).
  # It must run before nvidia binds the card, so it loads from the initrd (nvidia loads
  # later from the root fs). Revert: drop this module, or delete gpu_unlock.targets=all
  # in the systemd-boot edit screen for a one-off boot.
  flake.nixosModules.gpuUnlock = {
    config,
    lib,
    ...
  }: let
    gpu-unlock = config.boot.kernelPackages.gpu-unlock or null;
  in
    # skipped in the EAC system: CachyOS's signed kernel won't load an unsigned module
    lib.mkIf (gpu-unlock != null && !(config.eac.isEacSystem or false)) {
      boot.extraModulePackages = [gpu-unlock];
      boot.initrd.kernelModules = ["gpu_unlock"];
      # copied into the initrd automatically (module lists it via MODULE_FIRMWARE)
      hardware.firmware = [gpu-unlock.firmware];
      boot.kernelParams = ["gpu_unlock.targets=all"];
    };
}
