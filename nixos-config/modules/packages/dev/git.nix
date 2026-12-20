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
          pagers = [ { pager = "delta --dark --paging=never"; } ]; # Use delta pager for diffs
        };
        # TODO: Fix these (or disable Zed keybinds on focus?)
        keybinding.commits = {
          moveUpCommit = "<c-u>";
          moveDownCommit = "<c-d>"; # ctrl-j on Zed minimizes terminal
        };
      };
    };
  };
}
