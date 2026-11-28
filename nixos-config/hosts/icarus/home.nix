{ inputs, username, ... }:

let
  dotfilesPath = ../../..;
in
{
  imports = [
    inputs.catppuccin.homeModules.catppuccin
    inputs.nix-index-database.homeModules.default

    ../../modules/catppuccin.home.nix
    ../../modules/niri.home.nix
    # ../../modules/umbriel.home.nix
    ../../modules/noctalia.home.nix
    ../../modules/packages/cli.home.nix
    ../../modules/packages/dev.home.nix
    ../../modules/packages/pi.home.nix
    ../../modules/packages/yazi.home.nix
    ../../modules/packages/zed.home.nix
    ../../modules/packages/zen-browser.home.nix
  ];

  catppuccin.enable = true;
  catppuccin.autoEnable = true;

  home = {
    inherit username;
    homeDirectory = "/home/${username}";
    stateVersion = "25.11";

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
