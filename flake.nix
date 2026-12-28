{
  inputs = {
    nixpkgs.url = "github:nixos/nixpkgs/nixos-unstable";
    flake-parts.url = "github:hercules-ci/flake-parts";
    import-tree.url = "github:vic/import-tree";
    wrapper-modules.url = "github:BirdeeHub/nix-wrapper-modules";
    home-manager = {
      url = "github:nix-community/home-manager";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-flatpak.url = "github:gmodena/nix-flatpak";
    # official Anthropic Linux beta .deb, packaged for Nix
    claude-desktop = {
      url = "github:poeck/claude-desktop-nix-flake";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    nix-index-database = {
      url = "github:Mic92/nix-index-database";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    treefmt = {
      url = "github:numtide/treefmt-nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Secure Boot (needed by nixos-eac)
    lanzaboote = {
      url = "github:nix-community/lanzaboote/v1.2.0";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # Fortnite / Easy Anti-Cheat Linux v2: boots CachyOS's signed EAC kernel
    nixos-eac.url = "github:jaxxen-dev/nixos-eac";
    # Epic launcher wrapper + Fortnite FPS settings (my public guide)
    fortnite-fps.url = "github:bl4dee/fortnite-linux-fps-guide";
    # llama.cpp source, newer than nixpkgs'; used by the private local AI module
    llama-cpp = {
      url = "github:ggml-org/llama.cpp";
      flake = false;
    };
    # Hermes patches patchelf with a fix written for 0.19.2, but nixpkgs reverted to
    # 0.15.2, so the build fails on current channels (NousResearch/hermes-agent#154275,
    # fix PR #152542 not merged). Pin its nixpkgs to f9a75f41 (2026-11-05, patchelf 0.19.2)
    # until that lands; the system's own nixpkgs is unaffected.
    hermes-agent = {
      url = "github:NousResearch/hermes-agent";
      inputs.nixpkgs.url = "github:NixOS/nixpkgs/f9a75f41be3a74eab55d3a7679d34ad6cc0da977";
    };
    # Private local AI module. The repo copy is an empty placeholder; the desktop's
    # `rebuild` alias swaps in ~/nix-private with --override-input. Never pushed.
    private = {
      url = "path:./private-stub";
      flake = false;
    };
    # SF Pro, extracted from Apple's official DMG (not in nixpkgs)
    apple-fonts = {
      url = "github:Lyndeno/apple-fonts.nix";
      inputs.nixpkgs.follows = "nixpkgs";
    };
    # don't follow nixpkgs here, keeps flakehub cache hits
    determinate.url = "https://flakehub.com/f/DeterminateSystems/determinate/3";
  };

  outputs = inputs:
    inputs.flake-parts.lib.mkFlake
    {inherit inputs;}
    {
      imports = [
        (inputs.import-tree ./modules)
        "${inputs.private}/local-ai.nix"
      ];
    };
}
