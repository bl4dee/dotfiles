_: {
  flake.homeModules.desktop = {pkgs, ...}: {
    home.packages = with pkgs; [
      # browsers
      firefox
      ungoogled-chromium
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

      # browsers
      ungoogled-chromium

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

      # misc
      spotify
    ];
  };
}
