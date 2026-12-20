# Edit this configuration file to define what should be installed on
# your system.  Help is available in the configuration.nix(5) man page
# and in the NixOS manual (accessible by running ‘nixos-help’).
{
  inputs,
  lib,
  pkgs,
  ...
}:

{
  imports = [
    ./hardware-configuration.nix # Copied from /etc/nixos/hardware-configuration.nix

    # Add nixos-hardware modules for better hardware support
    "${inputs.nixos-hardware}/common/pc/laptop"
    "${inputs.nixos-hardware}/common/cpu/intel/tiger-lake"
    "${inputs.nixos-hardware}/common/gpu/intel/tiger-lake"

    # Custom hardware configuration for Chromebook (audio and keyboard)
    ./hardware/chrome-audio.nix # Audio fix from GitHub
    ./hardware/chrome-bluetooth.nix # Bluetooth fix to work around rfkill issue and noctalia toggle bug
    ./hardware/chrome-keyboard.nix # Custom keymap for Chromebook keyboard (with keyd)

    # Shared laptop profile (boot params, sysctl, udev, power, bluetooth, chrony)
    ../../profiles/laptop.nix

    # Modules
    ../../modules/desktop/greeter.nix
    ../../modules/hardware/zram.nix
    # ../../modules/hardware/zswap.nix
    ../../modules/system/brightness-control.nix
    ../../modules/system/user.nix
    ../../modules/desktop/catppuccin.nix
    # ../../modules/desktop/cinnamon.nix
    ../../modules/desktop/niri.nix
    # ../../modules/desktop/umbriel.nix
    ../../modules/desktop/noctalia.nix
    ../../modules/network/networking.nix
    ../../modules/hardware/audio.nix

    # Packages
    ../../modules/packages/core/base.nix
    ../../modules/packages/cli/cli.nix
    ../../modules/packages/dev/dev.nix
    ../../modules/packages/browsers/firefox.nix
    ../../modules/packages/core/fonts.nix
    ../../modules/packages/browsers/helium-browser.nix
    ../../modules/packages/media/media.nix
    ../../modules/packages/apps/messaging.nix
    ../../modules/packages/core/nix.nix
    ../../modules/packages/tools/pi.nix
    ../../modules/packages/apps/productivity.nix
    ../../modules/packages/browsers/zen-browser.nix

    ../../modules/packages/tools/docker.nix
    # ../../modules/packages/tools/slurm.nix
    ./kernel.nix # Slim Clang/ThinLTO kernel from a modprobed-db snapshot
  ];

  # Build slim Clang/Thin LTO native kernel
  # boot.kernelVariant = "stock";
  boot.kernelVariant = "native-lto-slim";

  hardware = {
    # Enable all firmware (including unfree) for better hardware support
    enableAllFirmware = true;

    # Use facter for better hardware support
    facter = {
      reportPath = ./facter.json;
      # Generate facter config file with:
      # sudo nix run nixpkgs#nixos-facter -- -o facter.json

      # Manually set this to remove ip6tnl0 since the new facter report removed this (from my device at least)
      detected.dhcp.interfaces = [ "wlp0s20f3" ];
    };
  };

  fileSystems."/".options = [
    "noatime" # Disable access time updates for better performance (not usually needed by modern programs)
    "commit=15" # Flush ext4 journal to disk less to reduce write operations (5s default)
  ];

  # First installation version
  system.stateVersion = "25.11";
}

# Useful commands:

# Hard link identical files in the Nix store to save disk space
# nix store optimise

# nix-collect-garbage (nix-store --gc)
# nix-collect-garbage --delete-older-than ${n}d
