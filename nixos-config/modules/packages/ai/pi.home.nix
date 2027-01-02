# https://github.com/archie-judd/agent-sandbox.nix#nixos-nix-darwin-or-home-manager

{
  inputs,
  pkgs,
  lib,
  ...
}:

let
  secrets = import ../../../secrets.nix;

  mkSandbox = inputs.agent-sandbox.lib.${pkgs.stdenv.hostPlatform.system}.mkSandbox;

  pi-sandboxed = mkSandbox {
    pkg = inputs.pi-bolt.packages.${pkgs.stdenv.hostPlatform.system}.default; # TODO: Replace with pi-rust
    binName = "pi";
    outName = "pi"; # Drop-in replacement

    allowedPackages = with pkgs; [
      # Common tools pasted here for clarity (https://github.com/archie-judd/agent-sandbox.nix/blob/aa6965a97767d04c0124bd9788f5ed9f52dd6574/default.nix#L4)
      coreutils
      curl
      which
      git
      ripgrep # pi-reflag
      fd # pi-reflag
      gnused
      gnugrep
      findutils
      diffutils
      less
      gawk
      jq

      nodejs # pi installs npm packages
      mcp-nixos # MCP server for NixOS package queries (project-local only)
      jujutsu # pi-workspace-history
      rtk

      uv
      python313
      gh # Better web-access integration
    ];

    # Current directory is read-write by default
    rwDirs = [
      "$HOME/.pi"
      "$HOME/.npm"
      "$HOME/.npmrc"
    ];
    rwFiles = [
      # rtk history and recall
      "$HOME/.local/share/rtk/history.db"
      "$HOME/.local/share/rtk/recall.db"
    ];
    roFiles = [
      "$HOME/.gitconfig"
      # TODO: Read only pi settings.json
    ]; # Git identity

    env = {
      PI_TELEMETRY = "0"; # Disable telemetry
      PI_SKIP_VERSION_CHECK = "1"; # Nix handles updates

      PI_DOUBLE_ESC_MS = 300; # Require double click to abort
    };

    # https://github.com/archie-judd/agent-sandbox.nix#using-nix-inside-the-sandbox
    # allowUnixSockets = true; # Required by `allowNix`
    # allowNix = true;

    # https://github.com/archie-judd/agent-sandbox.nix#using-headless-browsers-inside-the-sandbox
    # allowHeadlessBrowsers = true;
  };
in
{
  home = {

    # ! TODO: Enable?
    # # Initialize rtk
    # home.activation.rtkPi = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
    #   run ${pkgs.rtk}/bin/rtk rtk init --agent pi --global
    # '';

    # The sandbox refuses to start if declared paths don't exist
    activation.piSettings = lib.hm.dag.entryAfter [ "writeBoundary" ] ''
      run mkdir -p $HOME/.pi/agent $HOME/.npm
    '';

    # npm min-release-age: 7-day cooldown for all npm packages (supply-chain protection)
    # https://www.nodejs-security.com/blog/hardening-your-npm-pnpm-config-for-shai-hulud
    file.".npmrc".text = ''
      # npm security best practices
      # Source: https://github.com/lirantal/npm-security-best-practices

      # SECURITY: do not run any lifecycle scripts (preinstall, install, postinstall, etc.) for dependencies.
      # Postinstall scripts are the classic malware delivery vector - a transitive dep can execute
      # arbitrary code on your machine during `npm install` without you ever running its code at runtime.
      ignore-scripts=true

      # SECURITY: reject git-source dependencies (git+ssh://, github:owner/repo, etc.).
      # Git deps can ship their own .npmrc that overrides the path to the npm binary, achieving arbitrary code
      # execution at install time - bypassing ignore-scripts entirely. This will be the default in npm 12.
      allow-git=none

      # SECURITY: refuse to install package versions younger than 30 days.
      # Gives the community time to spot and yank hijacked releases before they reach your install.
      # Value is in days.
      # min-release-age=30
      min-release-age=10

      # Extra hardening
      save-exact=true
      engine-strict=true
      strict-ssl=true
      audit-level=high
    '';
  };

  programs.pi-coding-agent = {
    enable = true;
    package = pi-sandboxed;
    settings = {
      enableInstallTelemetry = false;

      # Startup model + thinking level (https://pi.dev docs: settings.md)
      defaultProvider = "ik_llama";
      defaultModel = "qwen-4-35B-A3B-lora";
      defaultThinkingLevel = "high";

      # # Disable auto compaction for pi-voluntary-compaction
      # compaction.enabled = false;

      # Reduce reserve tokens since no model summary is written (recommended by author)
      compaction.reserveTokens = 8192;

      # TODO: JIT compile plugins (use bolt plugins)
      packages = [
        # TODO: Delete sends to trash?

        # Essential
        "npm:pi-llama-cpp" # Support for llama-swap and ik_llama legacy server

        # Quality of life
        "npm:pi-double-esc" # Prevent accidental aborts
        "npm:@narumitw/pi-stamp" # Add timestamps to each message
        # "npm:pi-rg-fd" # Use rg and fd instead of grep and find
        # "npm:pi-rust-cli-tools" # Replace grep, find, etc. with rg, fd, etc.
        "npm:@piotr-oles/pi-reflag" # Rewrite bash grep/find to rg/fd at runtime (no prompt cost)
        # "npm:@sting8k/pi-vcc" # Algorithmic compaction
        # "npm:pi-voluntary-compaction" # No compaction, just go back with knowledge
        "npm:@foliox/transparent-compact-pi" # Peer-reviewed research on compaction
        "npm:pi-workspace-history" # jj-based workspace history
        "npm:pi-loop-police" # Detect looping agents and stop them
        # TODO: loop-police set REREAD_RATIO=0.5?

        # Tools
        # "npm:@juicesharp/rpiv-ask-user-question" # Ask the user questions
        "npm:@gagansd/pi-ask" # More token efficient rpiv-ask-user-question
        # "npm:pi-web-access" # Search the internet
        "npm:@gagansd/pi-web-search" # More token efficient pi-web-access (tool definition and results)

        # Subagents
        "npm:pi-subagents" # Basic sub-agents ! Model stuggles to use them correctly
        # # ! TODO: Compare
        # "npm:@gagansd/pi-subagents" # 80% less token overhead than pi-subagents
        # "npm:@tintinweb/pi-subagents" # Claude-Code style subagents
        # "npm:@quintinshaw/pi-dynamic-workflows" # Complex sub-agents for longer tasks

        "npm:pi-hermes-memory"
        # "npm:openwiki"

        # "npm:chisle"

        "npm:pi-rtk-optimizer"
        # "npm:pi-tool-display"

        # Visual
        "npm:pi-token-speed" # Token speed stats
        "npm:pi-context-view" # Detailed context usage view
      ];

      llamaSettings = {
        servers = [
          {
            url = "http://${secrets.artemis-tailscale}:8080";
            id = "ik_llama";
            name = "ik_llama";

            overrides = {
              # unsloth / Qwen 4 35B A3B
              "qwen-4-35B-A3B" = {
                # Native context length: up to 1,048,576 tokens
                # Output length: Qwen suggests up to 262,144 tokens for reasoning and 131,072 for the final response on agentic tasks.
                # contextSize = 1048576;
                # maxTokens = 262144;
                # ! TODO: MORE?
                contextSize = 131072;
                # maxTokens = ;
                # TODO: Double check these are being applied
                reasoning = true; # TODO: Needed?
                reasoning-format = "deepseek"; # Keep reasoning separate from final response
                samplingParams = {
                  temperature = 1.0;
                  top_p = 0.95;
                  top_k = 20;
                  min_p = 0.0;
                  presence_penalty = 0.0;
                  # repeat_penalty = 1.0; # TODO: Test 1.05?
                  repeat_penalty = 1.05;
                };

                samplingParamsByThinkingLevel = {
                  "off" = {
                    temperature = 0.7;
                    top_p = 0.8;
                    top_k = 20;
                    min_p = 0.0;
                    presence_penalty = 1.5;
                    repeat_penalty = 1.0;
                  };
                };
              };
              # unsloth / Qwen 4 35B A3B
              "qwen-4-35B-A3B-vision" = {
                # Native context length: up to 1,048,576 tokens
                # Output length: Qwen suggests up to 262,144 tokens for reasoning and 131,072 for the final response on agentic tasks.
                # contextSize = 1048576;
                # maxTokens = 262144;
                # ! TODO: MORE?
                contextSize = 131072;
                # maxTokens = ;
                # TODO: Double check these are being applied
                reasoning = true; # TODO: Needed?
                reasoning-format = "deepseek"; # Keep reasoning separate from final response
                samplingParams = {
                  temperature = 1.0;
                  top_p = 0.95;
                  top_k = 20;
                  min_p = 0.0;
                  presence_penalty = 0.0;
                  # repeat_penalty = 1.0; # TODO: Test 1.05?
                  repeat_penalty = 1.05;
                };

                samplingParamsByThinkingLevel = {
                  "off" = {
                    temperature = 0.7;
                    top_p = 0.8;
                    top_k = 20;
                    min_p = 0.0;
                    presence_penalty = 1.5;
                    repeat_penalty = 1.0;
                  };
                };

                # Disable unsupported thinking modes
                # ! TODO: These still show up
                thinkingLevelMap = {
                  off = "off";
                  minimal = null;
                  low = "low";
                  medium = null;
                  high = "high";
                  xhigh = "xhigh";
                  max = null;
                };
              };

              # unsloth / Qwen 4 35B A3B
              "qwen-4-35B-A3B-lora" = {
                # Native context length: up to 1,048,576 tokens
                # Output length: Qwen suggests up to 262,144 tokens for reasoning and 131,072 for the final response on agentic tasks.
                # contextSize = 1048576;
                # maxTokens = 262144;
                # ! TODO: MORE?
                contextSize = 131072;
                # maxTokens = ;
                # TODO: Double check these are being applied
                reasoning = true; # TODO: Needed?
                reasoning-format = "deepseek"; # Keep reasoning separate from final response
                samplingParams = {
                  temperature = 1.0;
                  top_p = 0.95;
                  top_k = 20;
                  min_p = 0.0;
                  presence_penalty = 0.0;
                  # repeat_penalty = 1.0; # TODO: Test 1.05?
                  repeat_penalty = 1.05;
                };

                samplingParamsByThinkingLevel = {
                  "off" = {
                    temperature = 0.7;
                    top_p = 0.8;
                    top_k = 20;
                    min_p = 0.0;
                    presence_penalty = 1.5;
                    repeat_penalty = 1.0;
                  };
                };

                # Disable unsupported thinking modes
                # ! TODO: These still show up
                thinkingLevelMap = {
                  off = "off";
                  minimal = null;
                  low = "low";
                  medium = null;
                  high = "high";
                  xhigh = "xhigh";
                  max = null;
                };
              };
              # unsloth / Qwen 4 35B A3B
              "qwen-4-35B-A3B-lora-vision" = {
                # Native context length: up to 1,048,576 tokens
                # Output length: Qwen suggests up to 262,144 tokens for reasoning and 131,072 for the final response on agentic tasks.
                # contextSize = 1048576;
                # maxTokens = 262144;
                # ! TODO: MORE?
                contextSize = 131072;
                # maxTokens = ;
                # TODO: Double check these are being applied
                reasoning = true; # TODO: Needed?
                reasoning-format = "deepseek"; # Keep reasoning separate from final response
                samplingParams = {
                  temperature = 1.0;
                  top_p = 0.95;
                  top_k = 20;
                  min_p = 0.0;
                  presence_penalty = 0.0;
                  # repeat_penalty = 1.0; # TODO: Test 1.05?
                  repeat_penalty = 1.05;
                };

                samplingParamsByThinkingLevel = {
                  "off" = {
                    temperature = 0.7;
                    top_p = 0.8;
                    top_k = 20;
                    min_p = 0.0;
                    presence_penalty = 1.5;
                    repeat_penalty = 1.0;
                  };
                };

                # Disable unsupported thinking modes
                # ! TODO: These still show up
                thinkingLevelMap = {
                  off = "off";
                  minimal = null;
                  low = "low";
                  medium = null;
                  high = "high";
                  xhigh = "xhigh";
                  max = null;
                };
              };

              # empero-ai / Qwen 3.8 35B A3B
              "qwen-3.8-35B-A3B" = {
                contextSize = 131072;
                reasoning = true; # TODO: Needed?
                reasoning-format = "deepseek"; # Keep reasoning separate from final response
                maxTokens = 16384; # More tokens for thinking
                samplingParams = {
                  temperature = 0.6;
                  top_p = 0.95;
                  top_k = 20;
                };
              };

              # IsValorum / Qwen 3.8 35B A3B
              # Thinking model
              "qwen-3.8-35B-A3B-isvalorum" = {
                contextSize = 65536;
                maxTokens = 16384; # More tokens for thinking
                reasoning = true; # TODO: Needed?
                samplingParams = {
                  temperature = 0.6;
                  top_p = 0.95;
                  top_k = 20;
                };
              };

              # unsloth / GLM 4.7 Flash
              "glm-4.7-flash" = {
                contextSize = 65536;
                # General-purpose sampling defaults
                samplingParams = {
                  # General
                  # temperature = 1.0;
                  # top_p = 0.95;

                  # Tool-calling
                  temperature = 0.7;
                  top_p = 1.0;

                  min_p = 0.01;
                  repeat_penalty = 1.0;
                };
              };

              # unsloth / Qwen 3 Coder 30B A3B Instruct
              "qwen-3-coder-30B-A3B-instruct" = {
                contextSize = 65536;
                samplingParams = {
                  temperature = 0.7;
                  top_p = 0.8;
                  top_k = 20;
                  min_p = 0.0;
                  repeat_penalty = 1.05;
                };
              };
            };
          }
        ];

        reactToModelSelect = true;
        autoloadOnMessage = true;
      };
    };
  };
}
