{ inputs, pkgs, ... }:

{
  imports = [ ./nix-helpers.nix ];

  # TODO: Enable this when they publish to the cache
  # Enable binary cache for models
  nix.settings = {
    substituters = [ "https://modelsdev.cachix.org" ];
    trusted-public-keys = [
      "modelsdev.cachix.org-1:P/sJsc6wE55M7DWEGL7SjWAxKTD8TjZMYM8Iows77Ls="
    ];
  };

  # programs.bat.enable = true; # cat (cli.home.nix)
  programs.zoxide.enable = true; # cd

  environment.systemPackages = with pkgs; [
    #
    # Packages
    #

    # Better coreutils
    # atuin # shell history (cli.home.nix)
    bat-extras.batman # man
    bat-extras.batpipe
    # btop # top (cli.home.nix)
    # eza # ls (cli.home.nix)
    fd # find
    # fzf # fuzzy finder (cli.home.nix)
    ripgrep # grep
    trash-cli # rm

    bash-completion # Needed by atuin

    # Fun
    fastfetch
    cpufetch
    gpufetch
    neo # Why not (`neo -D` for best results)

    # Tools
    wl-clipboard # Wayland clipboard utilities
    gdu # Fast disk usage analyzer
    powertop # Power utils
    systemctl-tui # Terminal-based systemctl interface
    glab-tui # Terminal interface for GitHub and GitLab
    bitwise # Terminal-based bit manipulator and calculator
    tlrc # Simple man pages
    navi # Interactive cheatsheet tool (Get tldr man pages with: `navi repo add tao3k/navi-tldr-pages`)
    surge-downloader # Fast TUI downlaod manager
    llmfit # TUI for finding good LLMs for local use
    # inputs.models.packages.${pkgs.stdenv.hostPlatform.system}.default
    (inputs.models.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
      doCheck = false;
    })) # TUI for displaying and comparing LLM providers and benchmarks
  ];
}
