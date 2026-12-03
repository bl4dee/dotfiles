{inputs, ...}: {
  flake.nixosModules.claudeDesktop = _: {
    imports = [
      inputs.claude-desktop.nixosModules.default
    ];

    # Anthropic's official Linux beta (Chat, Cowork, Claude Code). Unfree;
    # allowUnfree is already set in the host config.
    programs.claude-desktop.enable = true;
  };
}
