# Shared home configuration for icarus + artemis
{ inputs, username, ... }:

let
  dotfilesPath = ../..;
in
{
  imports = [
    inputs.catppuccin.homeModules.catppuccin
    inputs.nix-index-database.homeModules.default

    ../modules/desktop/catppuccin.home.nix
    ../modules/desktop/niri.home.nix
    # ../modules/desktop/umbriel.home.nix
    ../modules/desktop/vicinae.home.nix
    ../modules/desktop/noctalia.home.nix
    ../modules/packages/cli/cli.home.nix
    ../modules/packages/dev/dev.home.nix
    ../modules/packages/tools/pi.home.nix
    ../modules/packages/dev/yazi.home.nix
    ../modules/packages/dev/zed.home.nix
    ../modules/packages/browsers/zen-browser.home.nix
  ];

  catppuccin.enable = true;
  catppuccin.autoEnable = true;

  home = {
    inherit username;
    homeDirectory = "/home/${username}";

    file = {
      # Bash
      ".bashrc".source = "${dotfilesPath}/.bashrc";
      ".bash_aliases".source = "${dotfilesPath}/.bash_aliases";

      # Allow unfree packages for shells
      ".config/nixpkgs/config.nix".source = "${dotfilesPath}/nixpkgs/config.nix";

      # TODO: Keep secret
      # # Give Nix an access token to avoid rate-limiting
      # ".config/nix/nix.conf".source = "${dotfilesPath}/nix/nix.conf";

      # Clang format
      ".clang-format".source = "${dotfilesPath}/.clang-format";
      ".clang-tidy".source = "${dotfilesPath}/.clang-tidy";
    };
  };
}
