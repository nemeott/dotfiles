{ pkgs, ... }:

let
  secrets = import ../../../secrets.nix;
in
{
  programs = {
    git = {
      enable = true;
      config.init = {
        user.name = "nemeott";
        user.email = secrets.git-email;

        defaultBranch = "main";
      };
    };

    lazygit = {
      enable = true;
      settings = {
        git = {
          log.order = "default"; # Make Lazygit faster on large repos
        };

        # # TODO: Fix these (or disable Zed keybinds on focus?)
        # keybinding.commits = {
        #   moveUpCommit = "<c-u>";
        #   moveDownCommit = "<c-d>"; # ctrl-j on Zed minimizes terminal
        # };
      };
    };
  };
}

# Login to git easily with:
# $ gh auth login
# Where do you use GitHub? GitHub.com
# How would you like to authenticate GitHub CLI? Login with a web browser
# What is your preferred protocol for Git operations on this host? HTTPS
# Authenticate Git with your GitHub credentials? Yes
