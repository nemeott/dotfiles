{ lib, ... }:

{
  # Override the AMD-only modesetting selection
  # The GA402X hardware module already configures PRIME
  services.xserver.videoDrivers = lib.mkForce [ "nvidia" ];
  hardware.nvidia = {
    # Explicitly select the open kernel module
    open = true;

    # Enable power management
    powerManagement = {
      enable = true;
      finegrained = true;
    };
  };
}
