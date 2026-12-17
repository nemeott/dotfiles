{
  inputs,
  pkgs,
  username,
  ...
}:

let
  flake-path = "path:/home/${username}/dotfiles";

  # Script to get the diff of the current system with a new build
  nrdiff = pkgs.writeShellScriptBin "nrdiff" ''
    nixos-rebuild build --flake ${flake-path} "$@" && nvd diff /run/current-system result
  '';

  nrn = pkgs.writeShellScriptBin "nrn" ''
    nix run nixpkgs#"$@"
  '';

  nrh = pkgs.writeShellScriptBin "nrh" ''
    nix run .#"$@"
  '';

  nbn = pkgs.writeShellScriptBin "nbn" ''
    nix build "''${@/#/nixpkgs#}"
  '';

  nbh = pkgs.writeShellScriptBin "nbh" ''
    nix build "''${@/#/.#}"
  '';

  nsn = pkgs.writeShellScriptBin "nsn" ''
    nix shell "''${@/#/nixpkgs#}"
  '';
  # TODO: nsnpy

  nsh = pkgs.writeShellScriptBin "nsh" ''
    nix shell "''${@/#/.#}"
  '';

  # Custom script to create a .envrc file with "use nix" for direnv
  direnv-init = pkgs.writeShellScriptBin "direnv-init" ''
    if [ -e .envrc ]; then
      read -r -p "Overwrite .envrc? [y/N] " a
      [ "$a" = y ] || exit 0
    else
      echo ".envrc created"
    fi
    echo "use flake" > .envrc
  '';
in
{
  # programs.bat.enable = true; # cat (cli.home.nix)
  programs.zoxide.enable = true; # cd

  # TODO: Enable this when they publish to the cache
  # Enable binary cache for models
  nix.settings = {
    substituters = [ "https://modelsdev.cachix.org" ];
    trusted-public-keys = [
      "modelsdev.cachix.org-1:P/sJsc6wE55M7DWEGL7SjWAxKTD8TjZMYM8Iows77Ls="
    ];
  };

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

    # TODO: Make tui.nix
    # Tools
    wl-clipboard # Wayland clipboard utilities
    gdu # Fast disk usage analyzer
    powertop # Power utils
    systemctl-tui # Terminal-based systemctl interface
    glab-tui # Terminal interface for GitHub and GitLab
    bitwise # Terminal-based bit manipulator and calculator
    tlrc # Simple man pages
    navi # Interactive cheatsheet tool (Get tldr man pages with: `navi repo add tao3k/navi-tldr-pages`)
    nvd # NixOS version diff
    nixmate # Useful semi-nix related multitool
    inputs.multiverse.packages.${pkgs.stdenv.hostPlatform.system}.mvs # nixpkgs multiverse (old packages)
    surge-downloader # Fast TUI downlaod manager
    llmfit # TUI for finding good LLMs for local use
    # inputs.models.packages.${pkgs.stdenv.hostPlatform.system}.default
    (inputs.models.packages.${pkgs.stdenv.hostPlatform.system}.default.overrideAttrs (old: {
      doCheck = false;
    })) # TUI for displaying and comparing LLM providers and benchmarks

    #
    # Aliases and scripts
    #

    nrdiff # Custom diff command to rebuild and get the diff

    nsn # nix shell nixpkgs# expand helper
    nsh # nix shell .# expand helper (nix shell here)
    nbn # nix build nixpkgs# expand helper
    nbh # nix build .# expand helper (nix build here)
    nrn # nix run nixpkgs# expand helper
    nrh # nix run .# expand helper (nix run here)

    direnv-init # Custom shell script to create a .envrc file with "use nix" for direnv
  ];

  environment.shellAliases = {
    # Nix aliases
    nfu = "nix flake update";

    nrt = "nixos-rebuild test --flake ${flake-path}";
    nrts = "nixos-rebuild test --flake ${flake-path} 2> /dev/null"; # Suppress output
    nrtm = "nixos-rebuild test 2>&1 | nixmate"; # Pipe error output to nixmate
    nrte = "nixos-rebuild test --flake ${flake-path} && exit";

    nrs = "nixos-rebuild switch --flake ${flake-path}";
    nrsm = "nixos-rebuild switch --flake ${flake-path} 2>&1 | nixmate"; # Pipe error output to nixmate
    nrse = "nixos-rebuild switch --flake ${flake-path} && exit";

    nrb = "nixos-rebuild boot --flake ${flake-path}";
    nrbm = "nixos-rebuild boot --flake ${flake-path} 2>&1 | nixmate"; # Pipe error output to nixmate
    nrbb = "nixos-rebuild boot --flake ${flake-path} && reboot";
    nrbs = "nixos-rebuild boot --flake ${flake-path} && shutdown -h now";
    nrbe = "nixos-rebuild boot --flake ${flake-path} && exit";

    nd = "nix develop";
    ns = "nix shell";
    nb = "nix build";

    # Get option from main flake
    no = "nixos-option --flake ${flake-path}";

    # Multiverse aliases
    mrn = "mvs run";
    msh = "mvs shell";

    #
    # Old aliases for nix-shell and nix-build
    #

    # ns = "nix-shell";
    # nsp = "nix-shell -p";

    # nb = "nix-build";
    # nba = "nix-build -A";
  };
}
