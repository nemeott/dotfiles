{ pkgs, ... }:

let
  # Wrapper for VSCode with extra tools
  vscode-with-tools = pkgs.symlinkJoin {
    name = "vscode-with-tools";
    paths = [ pkgs.vscode ];
    buildInputs = [ pkgs.makeWrapper ];
    postBuild = with pkgs; ''
      wrapProgram $out/bin/code \
        --prefix PATH : ${
          lib.makeBinPath [
            clang-tools
            clang
            cppcheck # C/C++ static analysis tool
            nixfmt # Format Nix files
          ]
        }
    '';
  };
in
{
  imports = [
    ./git.nix
    ./direnv.nix
  ];

  environment.systemPackages = with pkgs; [
    # CLI Tools
    dig # DNS testing tool
    vhs # Terminal recording tool
    perf # Performance analysis tool

    # Editors
    vscode-with-tools
    arduino-ide

    lazyjj # Jujutsu TUI

    # Languages/compilers
    gcc
    mold # Fast linker
    python313
    python313Packages.numpy
    gnumake
    arduino-cli

    # Nix Development
    nixpkgs-review
    nurl
    nix-init
    nix-update

    # Local LLMs
    # llama-cpp
    # llama-cpp-vulkan
    # jan

    # File sharing
    localsend # Cross-platform file sharing over WiFi

    # School
    xauth # For X11 ssh forwarding
    glab
  ];
  # Set the xauth location for ssh correctly (nixos uses unusual file system)
  programs.ssh.setXAuthLocation = true;
}
