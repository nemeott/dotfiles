{
  inputs,
  pkgs,
  username,
  ...
}:

let
  # TODO: Import flake-path like username
  flake-path = "path:/home/${username}/dotfiles";

  # Script to get the diff of the current system with a new build
  nrdiff = pkgs.writeShellScriptBin "nrdiff" ''
    nixos-rebuild build --flake ${flake-path} "$@" && dix last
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
  # TODO: nsnpy (nixpkgs#python???Packages.)

  nsh = pkgs.writeShellScriptBin "nsh" ''
    nix shell "''${@/#/.#}"
  '';
in
{
  environment.systemPackages = with pkgs; [
    #
    # Packages
    #

    # nvd # NixOS version diff
    dix # Better NixOS version diff
    nix-graph
    nixmate # Useful semi-nix related multitool
    inputs.multiverse.packages.${pkgs.stdenv.hostPlatform.system}.mvs # nixpkgs multiverse (old packages)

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
