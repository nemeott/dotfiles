{ inputs, pkgs, ... }:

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
    inputs.uptrail.nixosModules.default
  ];
  uptrail.flake = inputs.self;

  environment.systemPackages = with pkgs; [
    # CLI Tools
    dig # DNS testing tool
    snitch # TCP/UDP inspection TUI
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

    # School
    xauth # For X11 ssh forwarding
    glab
  ];
  programs = {
    # Set the xauth location for ssh correctly (nixos uses unusual file system)
    ssh.setXAuthLocation = true;

    # Cross-platform file sharing over WiFi
    localsend.enable = true; # Automatically opens the required firewall TCP/UDP ports
  };
}
