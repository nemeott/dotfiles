# Icarus: Acer Chromebook Spin 713 (CP713-3W)

{ inputs, ... }:

{
  networking.hostName = "icarus";

  # Build slim Clang/Thin LTO native kernel
  boot = {
    # kernelVariant = "stock";
    kernelVariant = "native-lto-slim";
    customKernel.slim = {
      modprobedDb = ./modprobed.db;

      # Intel-only symbols that localmodconfig can't map from module names
      keepSymbols = {
        INTEL_VSEC = "in the db, but localmodconfig couldn't map intel_vsec";
        INTEL_VBTN = "laptop buttons / tablet mode; in the db, couldn't map intel_vbtn";
      };
    };
  };

  imports = [
    ./hardware-configuration.nix # Copied from /etc/nixos/hardware-configuration.nix

    # Add nixos-hardware modules for better hardware support
    "${inputs.nixos-hardware}/common/pc/laptop"
    "${inputs.nixos-hardware}/common/cpu/intel/tiger-lake"
    "${inputs.nixos-hardware}/common/gpu/intel/tiger-lake"

    # Kernel
    ../../modules/system/kernel # Stock or slim Clang/ThinLTO kernel (see boot.kernelVariant)

    # Custom hardware configuration for Chromebook (audio and keyboard)
    ./hardware/chrome-audio.nix # Audio fix from GitHub
    ./hardware/chrome-bluetooth.nix # Bluetooth fix to work around rfkill issue and noctalia toggle bug
    ./hardware/chrome-keyboard.nix # Custom keymap for Chromebook keyboard (with keyd)

    # Shared laptop profile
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
    ../../modules/packages/ai/pi.nix
    ../../modules/packages/tools/tailscale.nix
    ../../modules/packages/apps/productivity.nix
    ../../modules/packages/browsers/zen-browser.nix

    ../../modules/packages/tools/docker.nix
    # ../../modules/packages/tools/slurm.nix
  ];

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

    # Backlight device used by brightness-control.nix
    backlight.device = "intel_backlight";
  };

  boot.extraModprobeConfig = ''
    # Enable RC6 deep sleep state and frame buffer compression for Intel GPU (less memory bandwidth and power usage)
    options i915 enable_rc6=1 enable_fbc=1
  '';

  # Enable HWP dynamic boost for better performance when needed (slightly higher battery usage)
  systemd.tmpfiles.rules = [
    "w /sys/devices/system/cpu/intel_pstate/hwp_dynamic_boost - - - - 1"
  ];

  # Enable thermald for thermal management (Intel CPUs)
  services.thermald.enable = true;

  # Captive portal interface used by networking.nix
  networking.captiveInterface = "wlp0s20f3";

  # First installation version
  system.stateVersion = "25.11";
}

# Useful commands:

# Hard link identical files in the Nix store to save disk space
# nix store optimise

# nix-collect-garbage (nix-store --gc)
# nix-collect-garbage --delete-older-than ${n}d
