{inputs, ...}: {
  flake.nixosModules.flatpak = {...}: {
    imports = [
      inputs.nix-flatpak.nixosModules.nix-flatpak
    ];

    services.flatpak.enable = true;
    services.flatpak.packages = [
      # Roblox player (VinegarHQ). Runs the Android client natively, no Wine.
      "org.vinegarhq.Sober"
    ];

    # Pull latest flatpaks on every rebuild and weekly in the background.
    services.flatpak.update.onActivation = true;
    services.flatpak.update.auto = {
      enable = true;
      onCalendar = "weekly";
    };
  };
}
