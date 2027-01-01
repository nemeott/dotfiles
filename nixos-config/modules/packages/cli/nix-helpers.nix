{
  inputs,
  pkgs,
  flakePath,
  ...
}:

let

  # Script to get the diff of the current system with a new build
  nrdiff = pkgs.writeShellScriptBin "nrdiff" ''
    nixos-rebuild build --flake ${flakePath} "$@" && dix diff /run/current-system result
  '';

  nrn = pkgs.writeShellScriptBin "nrn" ''
    nix run nixpkgs#"$@"
  '';

  nrnpy = pkgs.writeShellScriptBin "nrnpy" ''
    nix run nixpkgs#python313Packages."$@"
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

  nsnpy = pkgs.writeShellScriptBin "nsnpy" ''
    if [ "$#" -eq 0 ]; then
      echo "Usage: nsnpy <package> [package ...]" >&2
      exit 1
    fi

    packages=""
    for package in "$@"; do
      packages="$packages ps.$package"
    done

    nix shell --impure --expr "
      let
        pkgs = import <nixpkgs> {};
      in
        pkgs.python313.withPackages (ps: [ $packages ])
    " --command bash
  '';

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

    nrn # nix run nixpkgs# expand helper
    nrnpy # nix run nixpkgs#python313Packages expand helper
    nrh # nix run .# expand helper (nix run here)

    nbn # nix build nixpkgs# expand helper
    nbh # nix build .# expand helper (nix build here)

    nsn # nix shell nixpkgs# expand helper
    nsnpy # nix shell nixpkgs#python313Packages expand helper
    nsh # nix shell .# expand helper (nix shell here)
  ];

  environment.shellAliases = {
    # Nix aliases
    nfu = "nix flake update";

    nrt = "nixos-rebuild test --flake ${flakePath}";
    nrts = "nixos-rebuild test --flake ${flakePath} 2> /dev/null"; # Suppress output
    nrtm = "nixos-rebuild test 2>&1 | nixmate"; # Pipe error output to nixmate
    nrte = "nixos-rebuild test --flake ${flakePath} && exit";

    nrs = "nixos-rebuild switch --flake ${flakePath}";
    nrsm = "nixos-rebuild switch --flake ${flakePath} 2>&1 | nixmate"; # Pipe error output to nixmate
    nrse = "nixos-rebuild switch --flake ${flakePath} && exit";

    nrb = "nixos-rebuild boot --flake ${flakePath}";
    nrbm = "nixos-rebuild boot --flake ${flakePath} 2>&1 | nixmate"; # Pipe error output to nixmate
    nrbb = "nixos-rebuild boot --flake ${flakePath} && reboot";
    nrbs = "nixos-rebuild boot --flake ${flakePath} && shutdown -h now";
    nrbe = "nixos-rebuild boot --flake ${flakePath} && exit";

    nd = "nix develop";
    ns = "nix shell";
    nb = "nix build";

    # Get option from main flake
    no = "nixos-option --flake ${flakePath}";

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
