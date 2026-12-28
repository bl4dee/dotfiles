{inputs, ...}: {
  flake.nixosModules.fonts = {pkgs, ...}: {
    fonts = {
      enableDefaultPackages = true;
      fontDir.enable = true; # exposes /run/current-system/sw/share/X11/fonts (flatpak, some apps)

      packages = with pkgs; [
        # the whole Google Fonts library (~1500 families: Inter, Roboto, Lato,
        # Montserrat, Poppins, Playfair, IBM Plex, Lexend, Merriweather, ...)
        google-fonts

        # Apple San Francisco: SF Pro, SF Pro Display / Text / Rounded
        inputs.apple-fonts.packages.${pkgs.stdenv.hostPlatform.system}.sf-pro

        # full Unicode coverage + emoji
        noto-fonts
        noto-fonts-cjk-sans
        noto-fonts-cjk-serif
        noto-fonts-color-emoji
        twemoji-color-font
        unifont

        # metric-compatible / classic desktop fonts
        liberation_ttf # Arial / Times / Courier compatible
        dejavu_fonts
        gyre-fonts # Helvetica / Palatino / Times etc. clones
        ubuntu-classic
        cantarell-fonts
        adwaita-fonts
        overpass

        # sans / display / serif not in Google Fonts
        geist-font
        recursive
        libertinus
        eb-garamond
        junicode
        league-of-moveable-type
        atkinson-hyperlegible-next
        mplus-outline-fonts.githubRelease

        # monospace
        jetbrains-mono
        fira-code
        fira-code-symbols
        cascadia-code
        iosevka
        hack-font
        victor-mono
        monaspace
        commit-mono
        intel-one-mono
        maple-mono.truetype
        departure-mono

        # nerd fonts (patched with icons for terminals / prompts)
        nerd-fonts.symbols-only
        nerd-fonts.fira-code
        nerd-fonts.iosevka
        nerd-fonts.hack
        nerd-fonts.caskaydia-cove
        nerd-fonts.meslo-lg
        nerd-fonts.ubuntu-mono
        nerd-fonts.geist-mono

        # icon fonts
        font-awesome
        material-design-icons
        material-symbols
      ];

      # CSS `font-family: -apple-system, sans-serif` only means something on
      # Apple systems; map the Apple names to SF Pro here. binding="same" makes
      # browsers accept the substitute instead of skipping to the next family.
      fontconfig.localConf = ''
        <?xml version="1.0"?>
        <!DOCTYPE fontconfig SYSTEM "urn:fontconfig:fonts.dtd">
        <fontconfig>
          <alias binding="same">
            <family>-apple-system</family>
            <prefer><family>SF Pro</family></prefer>
          </alias>
          <alias binding="same">
            <family>BlinkMacSystemFont</family>
            <prefer><family>SF Pro</family></prefer>
          </alias>
        </fontconfig>
      '';
    };
  };
}
