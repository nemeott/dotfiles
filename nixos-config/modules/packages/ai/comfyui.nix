# https://github.com/utensils/comfyui-nix#nixos-module

{ inputs, username, ... }:

{
  imports = [ inputs.comfyui-nix.nixosModules.default ];

  # Enable binary cache
  nix.settings = {
    substituters = [
      "https://cache.nixos.org"
      "https://comfyui.cachix.org"
      "https://nix-community.cachix.org"
    ];
    trusted-public-keys = [
      "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      "comfyui.cachix.org-1:33mf9VzoIjzVbp0zwj+fT51HG0y31ZTK3nzYZAX0rec="
      "nix-community.cachix.org-1:mB9FSh9qf2dCimDSUo8Zy7bkq5CX+/rkCWyvRCYg3Fs="
    ];
  };

  services.comfyui = {
    enable = true;

    gpuSupport = "cuda";
    # cudaCapabilities = [ "8.9" ]; # Optimize system CUDA packages for RTX 40xx (defined in the flake)

    listenAddress = "0.0.0.0"; # Used by Tailscale
    port = 8188;
    openFirewall = false; # Don't need to open since Tailscale interface is trusted

    # Use local directory for models
    enableManager = true; # Enable built-in ComfyUI Manager (installs into dataDir)
    dataDir = "/home/${username}/ComfyUI";
    user = username;
    group = "users";
    createUser = false; # Use existing user

    # Extra tweaks
    extraArgs = [
      "--use-sage-attention" # Speedups for 40xx GPUs (might need pip install sageattention [add to extraPythonPackages])
      # "--fast"
      # "--lowvram" # Offload large models into RAM
      # "--highvram" # Keep models on GPU
    ];
    # customNodes = { };
  };
}
