_: {
  flake.homeModules.desktop = {pkgs, ...}: {
    # Proton VPN is the only extension. ungoogled-chromium can't install from the
    # Chrome Web Store, so it is pinned here and doesn't update by itself.
    # To update: bump version, set sha256 = "" and rebuild to get the new hash.
    programs.chromium = {
      enable = true;
      package = pkgs.ungoogled-chromium;
      extensions = [
        {
          id = "jplgfhpmjnbigmhklmmbgecoobifkmpa"; # Proton VPN: Fast & Secure
          version = "1.3.15";
          crxPath = pkgs.fetchurl {
            name = "proton-vpn.crx";
            url = "https://clients2.google.com/service/update2/crx?response=redirect&acceptformat=crx2,crx3&prodversion=158.0.8127.88&x=id%3Djplgfhpmjnbigmhklmmbgecoobifkmpa%26installsource%3Dondemand%26uc";
            sha256 = "10g5fp1r8am5zhbmfw5scajrd3k513dx0f7mbznbfk33sqqqjd53";
          };
        }
      ];
    };

    home.packages = with pkgs; [
      # browsers
      firefox
      tor
      torsocks

      # media
      jamesdsp
      librepods # AirPods features (battery, ANC, ear detection)
      obs-studio
      vlc
      mpv
      yt-dlp
      ffmpeg
      gimp3-with-plugins
      gimp3Plugins.gmic
      photocraft # Photoshop clone (ArtCraft)
      vectorcraft # Illustrator clone (ArtCraft)
      filmcraft # Premiere clone (ArtCraft)
      pdfcraft # Acrobat clone (ArtCraft)
      (callPackage ../../pkgs/plasma-wallpaper-shader.nix {}) # live GLSL shader wallpapers
      (callPackage ../../pkgs/plasma-smart-video-wallpaper-reborn.nix {}) # video wallpapers (PS3 XMB loops in ~/Videos/Wallpapers)

      # communication
      signal-desktop
      # vesktop: moved to flatpak (dev.vencord.Vesktop); nixpkgs lagged at 1.6.9, which Discord/Vencord updates broke
      zoom-us
      weechat

      # productivity
      libreoffice
      odt2txt
      obsidian

      # screenshots and recording
      swappy
      font-awesome
      slurp
      imagemagick
      wl-clipboard
      wf-recorder
      pngquant

      # gaming
      bottles
      (callPackage ../../pkgs/heronite.nix {}) # game launcher with per-game bubblewrap sandbox
      osu-lazer-bin # official build; source build is rejected by osu! servers for online features
      prismlauncher
      steam
      supertuxkart

      # vpn and networking
      openvpn
      openconnect
      wireguard-tools
      qbittorrent
      netbird
      netbird-ui
      remmina
      proton-vpn

      # system monitoring
      mission-center # Task Manager-style CPU/RAM/disk/GPU monitor; nixpkgs wires in the NVIDIA driver libs

      # misc
      spotify
    ];
  };
}
