# https://github.com/archie-judd/agent-sandbox.nix#nixos-nix-darwin-or-home-manager

{
  inputs,
  pkgs,
  lib,
  ...
}:

let
  mkSandbox = inputs.agent-sandbox.lib.${pkgs.stdenv.hostPlatform.system}.mkSandbox;

  pi-sandboxed = mkSandbox {
    pkg = inputs.llm-agents.packages.${pkgs.stdenv.hostPlatform.system}.pi;
    binName = "pi";
    outName = "pi"; # Drop-in replacement

    allowedPackages = with pkgs; [
      # Common tools pasted here for clarity (https://github.com/archie-judd/agent-sandbox.nix/blob/aa6965a97767d04c0124bd9788f5ed9f52dd6574/default.nix#L4)
      coreutils
      curl
      which
      git
      ripgrep # pi-rg-fd
      fd # pi-rg-fd
      gnused
      gnugrep
      findutils
      diffutils
      less
      gawk
      jq

      nodejs # pi installs npm packages
      jujutsu # pi-workspace-history
      rtk

      uv
      python313
    ];

    # Current directory is read-write by default
    rwDirs = [
      "$HOME/.pi"
      "$HOME/.npm"
    ];
    roFiles = [
      "$HOME/.gitconfig"
      # TODO: Read only pi settings.json
    ]; # Git identity

    # env = { };

    # https://github.com/archie-judd/agent-sandbox.nix#using-nix-inside-the-sandbox
    # allowUnixSockets = true; # Required by `allowNix`
    # allowNix = true;

    # https://github.com/archie-judd/agent-sandbox.nix#using-headless-browsers-inside-the-sandbox
    # allowHeadlessBrowsers = true;
  };
in
{
  # The sandbox refuses to start if declared paths don't exist
  home.activation.agentSandboxDirs = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    run mkdir -p $HOME/.pi/agent $HOME/.npm
  '';

  programs.pi-coding-agent = {
    enable = true;
    package = pi-sandboxed;
    settings = {
      packages = [
        # TODO: Delete sends to trash

        "npm:@sting8k/pi-vcc" # Algorithmic compaction
        "npm:pi-rg-fd" # Use rg and fd instead of grep and find
        # "npm:pi-rust-cli-tools" # Replace grep, find, etc. with rg, fd, etc.
        "npm:pi-workspace-history" # jj-based workspace history

        "npm:@juicesharp/rpiv-ask-user-question" # Ask the user questions
        "npm:pi-web-access" # Search the internet

        # "npm:pi-subagents" # Basic sub-agents ! Model stuggles to use them correctly
        "npm:@tintinweb/pi-subagents" # Claude-Code style subagents
        # "npm:@quintinshaw/pi-dynamic-workflows" # Complex sub-agents for longer tasks
      ];

      # ! Run this for rtk `rtk init --agent pi --global`
    };
  };
}
