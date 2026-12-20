{ pkgs, ... }:

{
  # Development environments (installs direnv and nix-direnv)
  programs.direnv = {
    enable = true;
    silent = true;
  };

  environment.systemPackages = [
    # Custom shell script to create a .envrc file with "use nix" for direnv
    (pkgs.writeShellScriptBin "direnv-init" ''
      if [ -e .envrc ]; then
        read -r -p "Overwrite .envrc? [y/N] " a
        [ "$a" = y ] || exit 0
      else
        echo ".envrc created"
      fi
      echo "use flake" > .envrc
    '')
  ];
}
