{inputs, ...}: {
  flake.nixosModules.claudeDesktop = {pkgs, ...}: let
    # The app wrapper prefixes LD_LIBRARY_PATH with its own libs (incl. an
    # older nss). Anything it opens via xdg-open inherits that, and Firefox
    # then dies on launch (`NSS_3.126 not found`), breaking "Continue with
    # Google". Hand the app an xdg-open that drops LD_LIBRARY_PATH first.
    xdg-utils-clean-env = pkgs.symlinkJoin {
      name = "xdg-utils-clean-env";
      paths = [pkgs.xdg-utils];
      postBuild = ''
        rm $out/bin/xdg-open
        cat > $out/bin/xdg-open <<EOF
        #!${pkgs.runtimeShell}
        unset LD_LIBRARY_PATH
        exec ${pkgs.xdg-utils}/bin/xdg-open "\$@"
        EOF
        chmod +x $out/bin/xdg-open
      '';
    };
  in {
    imports = [
      inputs.claude-desktop.nixosModules.default
    ];

    # Anthropic's official Linux beta (Chat, Cowork, Claude Code). Unfree;
    # allowUnfree is already set in the host config.
    programs.claude-desktop = {
      enable = true;
      package = pkgs.callPackage "${inputs.claude-desktop}/pkgs/claude-desktop" {
        xdg-utils = xdg-utils-clean-env;
      };
    };
  };
}
