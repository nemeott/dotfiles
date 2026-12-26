# Artemis: ROG Zephyrus G14 GA402XV [AMD Ryzen 9 7940HS + NVIDIA RTX 4060 Mobile (Ada Lovelace)]

{
  inputs,
  lib, # TODO: Remove?
  ...
}:

{
  networking.hostName = "artemis";

  boot.kernelVariant = "stock";

  imports = [
    ./hardware-configuration.nix # ! FIX: regenerate on artemis with `nixos-generate-config`

    # nixos-hardware: ASUS Zephyrus G14 GA402X with NVIDIA
    # Imports: common/cpu/amd + pstate.nix, common/gpu/amd, common/pc/laptop/ssd,
    # common/gpu/nvidia/prime + ada-lovelace, asusd, supergfxd, etc.
    # "${inputs.nixos-hardware}/asus/zephyrus/ga402x/nvidia"

    inputs.nixos-hardware.nixosModules.asus-zephyrus-ga402x-nvidia

    # Kernel
    ../../modules/system/kernel # Stock or slim Clang/ThinLTO kernel (see boot.kernelVariant)

    # Custom hardware configuration for Zephyrus (keyboard)
    ./hardware/asus-keyboard.nix # Custom keymap for Asus keyboard (with keyd)
    ./hardware/nvidia.nix # Enable NVIDIA GPU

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
    ../../modules/packages/apps/minecraft.nix
    ../../modules/packages/core/nix.nix
    ../../modules/packages/ai/comfyui.nix
    ../../modules/packages/ai/llms.nix
    ../../modules/packages/ai/pi.nix
    ../../modules/packages/tools/tailscale.nix
    ../../modules/packages/apps/productivity.nix
    ../../modules/packages/browsers/zen-browser.nix

    # ../../modules/packages/tools/docker.nix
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
    };

    # NVIDIA kernel modules: the nixos-hardware module defaults to the OPEN modules
    # (mkOverride 990 true), which NVIDIA recommends for Turing and newer GPUs.
    # To pin the closed modules instead, uncomment (plain `false` loses to mkOverride 990):
    # nvidia.open = lib.mkForce false;
    # Note: closed modules need NVreg_PreserveVideoMemoryAllocations / powerManagement for
    # reliable suspend, and nixos-hardware disables powerManagement on this laptop.

    # Backlight device used by brightness-control.nix
    backlight.device = "nvidia_wmi_ec_backlight";
  };

  # Captive portal interface used by networking.nix
  networking.captiveInterface = "wlp2s0"; # ! FIX: verify on artemis with `ip link`

  # First installation version
  system.stateVersion = "26.11";
}

# Useful commands:

# Hard link identical files in the Nix store to save disk space
# nix store optimise

# nix-collect-garbage (nix-store --gc)
# nix-collect-garbage --delete-older-than ${n}d
