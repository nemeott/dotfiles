{
  config,
  inputs,
  lib,
  pkgs,
  username,
  ...
}:

let
  llamaSwapConfig = pkgs.writeText "llama-swap.yaml" (
    builtins.readFile ../../../../llama-swap/config.yaml
  );

  # Official ik_llama CUDA package
  ikLlamaBase = inputs.ik_llama.packages.${pkgs.stdenv.hostPlatform.system}.cuda;

  # Match the known-good Linux Mint build.
  ikLlama = ikLlamaBase.overrideAttrs (
    oldAttrs:
    let
      overriddenFlags = [
        "-DGGML_NATIVE"
        "-DCMAKE_CUDA_ARCHITECTURES"
        "-DGGML_CUDA_F16"
        "-DGGML_CUDA_USE_GRAPHS"
        "-DCMAKE_BUILD_TYPE"
      ];

      existingFlags = builtins.filter (
        flag: !(lib.any (prefix: lib.hasPrefix prefix flag) overriddenFlags)
      ) (oldAttrs.cmakeFlags or [ ]);
    in
    {
      cmakeFlags = existingFlags ++ [
        (lib.cmakeBool "GGML_NATIVE" true)
        (lib.cmakeBool "GGML_CUDA_F16" true)
        (lib.cmakeBool "GGML_CUDA_USE_GRAPHS" true)
        (lib.cmakeFeature "CMAKE_CUDA_ARCHITECTURES" "89") # ! FIX: Only for RTX 40xx
        (lib.cmakeFeature "CMAKE_BUILD_TYPE" "Release")
      ];

      # Permit -march=native in the Nix compiler wrapper.
      preConfigure = ''
        export NIX_ENFORCE_NO_NATIVE=0
        ${oldAttrs.preConfigure or ""}
      '';

      # Build specifically for this laptop's CPU.
      preferLocalBuild = true;
      allowSubstitutes = false;
    }
  );

  llamaSwapExe = lib.getExe config.services.llama-swap.package;

  port = 8080;
  listenAddress = "0.0.0.0";
in
{
  environment.systemPackages = [
    ikLlama
  ];

  services.llama-swap = {
    enable = true;

    inherit listenAddress port;

    # Tailscale firewall access configured separately
    openFirewall = false;

    # Use our own YAML instead of generated settingss
    settings = { };
    validateConfigFile = false;
  };

  # Configure the llama-swap systemd service
  systemd.services.llama-swap = {
    # Make ik_llama's llama-server available to llama-swap
    path = [
      ikLlama
    ];

    serviceConfig = {
      ExecStartPre = [
        "${llamaSwapExe} -validate -config=${llamaSwapConfig}"
      ];

      ExecStart = lib.mkForce "${llamaSwapExe} -config=${llamaSwapConfig} -listen=${listenAddress}:${toString port}";

      # Run as regular user for home-directory model access
      DynamicUser = lib.mkForce false;
      User = username;

      # NVIDIA device permissions
      SupplementaryGroups = [
        "video"
      ];

      # Models are readable, but the service cannot modify home
      ProtectHome = lib.mkForce "read-only";

      # Preserve host user/group permissions for GPU access
      PrivateUsers = lib.mkForce false;

      # Allow CUDA runtime code generation
      MemoryDenyWriteExecute = lib.mkForce false;

      # Allow model's memory to be locked (up to 20GB)
      LimitMEMLOCK = "20G";
    };
  };
}
