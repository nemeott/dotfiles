{ lib, ... }:

{
  # Override the AMD-only modesetting selection.
  # The GA402X hardware module already configures PRIME.
  services.xserver.videoDrivers = lib.mkForce [ "nvidia" ];

  # Explicitly select the open kernel module.
  hardware.nvidia.open = true;
}
