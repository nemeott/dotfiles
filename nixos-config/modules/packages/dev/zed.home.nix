{ pkgs, ... }:

let
  dotfilesPath = ../../../..;
in
{
  catppuccin.zed.enable = false; # Handle themes separately in Zed

  programs = {
    zed-editor = {
      enable = true;

      # TODO: Use zed-editor-fhs for better extension compatibility?
      package = pkgs.writeShellScriptBin "zeditor" ''
        systemctl --user start zed-coclean.timer >/dev/null 2>&1 &
        exec ${pkgs.zed-editor}/bin/zeditor "$@"
      '';
      # exec ${pkgs.zed-editor-fhs}/bin/zeditor "$@"

      extraPackages = with pkgs; [
        # Nix
        nil
        nixd
        statix # Nix lints and suggestions
        package-version-server # For showing package versions

        # Python
        ruff # Linter and formatter
        # ty # Type checker and language server
        pyrefly # Type checker and language server (more accurate than ty) (better features than zuban rn)
        # zuban # Type checker and language server (more accurate than ty or pyrefly)

        # Rust
        rustc
        rust-analyzer
        cargo
        rustfmt
        clippy

        # Shell
        shellcheck
        shfmt

        # C++
        clang
        clang-tools
      ];
    };
  };

  # Link Zed settings
  home.file = {
    # Allow settings.json to change by not syncing it
    # ".config/zed/settings.json".source = "${dotfilesPath}/zed/settings.json";
    ".config/zed/keymap.json".source = "${dotfilesPath}/zed/keymap.json";
    ".config/zed/snippets/json.json".source = "${dotfilesPath}/zed/snippets/json.json";
    ".config/zed/snippets/latex.json".source = "${dotfilesPath}/zed/snippets/latex.json";
    ".config/zed/snippets/nix.json".source = "${dotfilesPath}/zed/snippets/nix.json";
  };

  # Timer to run coclean
  systemd.user.timers.zed-coclean = {
    Unit.Description = "Run Zed copilot cleanup every 5 minutes";
    Timer = {
      OnActiveSec = "20s"; # Wait 20s before starting the clean on startup
      OnUnitActiveSec = "5m";
    };
  };

  # Clean up Zed's Copilot language server by killing all but the most recent process
  # Can't belive I need to make my own systemd service for this lmao
  systemd.user.services.zed-coclean = {
    Unit.Description = "Clean up Zed's Copilot language server for them";
    Service = {
      Type = "oneshot";
      ExecStart = "${pkgs.writeShellScript "zed-coclean-script" ''
        # If Zed isn't running, don't do anything and stop the timer
        if ! ${pkgs.procps}/bin/pgrep -f zed-editor > /dev/null; then
          systemctl --user stop zed-coclean.timer
          exit 0
        fi
        ${pkgs.procps}/bin/pgrep -f copilot-language-server \
        | ${pkgs.coreutils}/bin/sort -n \
        | ${pkgs.coreutils}/bin/head -n -1 \
        | ${pkgs.findutils}/bin/xargs -r ${pkgs.coreutils}/bin/kill
      ''}";
    };
  };
}
