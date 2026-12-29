# TODO: Remove with pkgs?

{
  description = "My NixOS configuration";

  inputs = {
    # nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-26.05";
    nixpkgs.url = "github:nixos/nixpkgs?ref=nixos-unstable";

    nixpkgs-kernel.url = "github:nixos/nixpkgs?ref=nixos-unstable"; # Separate nixpkgs for kernel (avoid often rebuilds if needed)

    # Need to use special url to use hardware modules not implemented for flakes; might not be needed anymore?
    nixos-hardware.url = "github:NixOS/nixos-hardware/master";
    nixos-hardware.inputs.nixpkgs.follows = "nixpkgs";

    home-manager.url = "github:nix-community/home-manager";
    home-manager.inputs.nixpkgs.follows = "nixpkgs";
    
    uptrail.url = "github:smallv-aaron/uptrail";
    uptrail.inputs.nixpkgs.follows = "nixpkgs";

    nix-index-database.url = "github:nix-community/nix-index-database";
    nix-index-database.inputs.nixpkgs.follows = "nixpkgs";

    catppuccin.url = "github:catppuccin/nix";
    catppuccin.inputs.nixpkgs.follows = "nixpkgs";

    umbriel.url = "github:noctalia-dev/umbriel/cachix";

    noctalia.url = "github:noctalia-dev/noctalia/cachix";
    # noctalia.inputs.nixpkgs.follows = "nixpkgs"; # Disable for binary cache

    zen-browser = {
      url = "github:0xc000022070/zen-browser-flake";
      inputs.nixpkgs.follows = "nixpkgs";
      inputs.home-manager.follows = "home-manager";
    };

    firefox-addons.url = "gitlab:rycee/nur-expressions?dir=pkgs/firefox-addons";
    firefox-addons.inputs.nixpkgs.follows = "nixpkgs";

    helium-flake.url = "github:oxcl/nix-flake-helium-browser";
    helium-flake.inputs.nixpkgs.follows = "nixpkgs";

    multiverse.url = "github:fzakaria/nixpkgs-multiverse";

    models.url = "github:reyamira/models";
    models.inputs.nixpkgs.follows = "nixpkgs"; # TODO: Remove this when they publish to Cachix

    # llm-agents.url = "github:numtide/llm-agents.nix";
    pi-bolt.url = "github:Shrub24/Pi-Bolt.nix";
    pi-bolt.inputs.nixpkgs.follows = "nixpkgs";

    vicinae.url = "github:vicinaehq/vicinae";
    # vicinae.inputs.nixpkgs.follows = "nixpkgs"; # TODO: Binary cache not working
    vicinae-extensions.url = "github:vicinaehq/extensions";
    vicinae-extensions.inputs.nixpkgs.follows = "nixpkgs";

    agent-sandbox.url = "github:archie-judd/agent-sandbox.nix";
    agent-sandbox.inputs.nixpkgs.follows = "nixpkgs";

    ik_llama.url = "github:ikawrakow/ik_llama.cpp";
    ik_llama.inputs.nixpkgs.follows = "nixpkgs";

    comfyui-nix.url = "github:utensils/comfyui-nix";
    # comfyui-nix.inputs.nixpkgs.follows = "nixpkgs"; # Use binary cache

    nixpkgs-cake-autorate.url = "github:nemeott/nixpkgs/cake-autorate-init";
    # nixpkgs-my-yazi-plugins.url = "github:nemeott/nixpkgs/my-yazi-plugins";

    #
    # Android (nix-on-droid)
    #
    nod-nixpkgs.url = "github:NixOS/nixpkgs/nixos-25.11";

    nod-home-manager.url = "github:nix-community/home-manager/release-25.11";
    nod-home-manager.inputs.nixpkgs.follows = "nod-nixpkgs";

    nix-on-droid = {
      url = "github:nix-community/nix-on-droid/testing";
      inputs.nixpkgs.follows = "nod-nixpkgs";
      inputs.home-manager.follows = "nod-home-manager";
    };

    nod-catppuccin.url = "github:catppuccin/nix/release-25.11";
    nod-catppuccin.inputs.nixpkgs.follows = "nod-nixpkgs";
  };

  outputs =
    {
      self,
      nixpkgs,
      nod-nixpkgs,
      ...
    }@inputs:
    let
      username = "nathan";

      mkOverlays = system: [
        (final: prev: {
          cake-autorate = inputs.nixpkgs-cake-autorate.legacyPackages.${system}.cake-autorate;
          # yaziPlugins = inputs.nixpkgs-my-yazi-plugins.legacyPackages.${system}.yaziPlugins;
        })

        # TODO: Remove when fixed: uptrail: https://github.com/NixOS/nixpkgs/issues/607352
        # python3.14 fastmcp 3.4.7: disable failing test_storage_data_structure
        # https://github.com/maxhbr/myconfig/commit/e278d5b0c50132724d9403d4e60ac04351a88835
        (final: prev: {
          python314 = prev.python314.override (old: {
            packageOverrides = prev.lib.composeExtensions (old.packageOverrides or (_: _: { })) (
              pyFinal: pyPrev: {
                fastmcp = pyPrev.fastmcp.overridePythonAttrs (old: {
                  disabledTests = (old.disabledTests or [ ]) ++ [ "test_storage_data_structure" ];
                });
              }
            );
          });
        })

        # TODO: Remove when fixed
        # glab-tui 0.9.1: disable failing test config::test_missing_config_presets
        (final: prev: {
          glab-tui = prev.glab-tui.overrideAttrs (old: {
            checkFlags = (old.checkFlags or [ ]) ++ [
              "--skip=config::test_missing_config_presets"
            ];
          });
        })
      ];

      mkPkgs =
        nixpkgsInput: system:
        {
          extraOverlays ? [ ],
          extraConfig ? { },
        }:
        import nixpkgsInput {
          inherit system;
          config = {
            allowUnfree = true;
          }
          // extraConfig;
          overlays = mkOverlays system ++ extraOverlays;
        };

      mkHomeManagerModule =
        {
          homePath ? null,
          configPath ? null,
        }:
        {
          home-manager = {
            useGlobalPkgs = true;
            useUserPackages = true;
            backupFileExtension = "backup";
            extraSpecialArgs = { inherit inputs username; };
          }
          // (
            if configPath != null then
              { config = configPath; }
            else
              { users.${username}.imports = [ homePath ]; }
          );
        };
    in
    {
      nixosConfigurations =
        let
          flakePath = "path:/home/${username}/dotfiles";
        in
        {
          icarus = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = { inherit inputs username flakePath; };
            modules = [
              {
                nixpkgs.pkgs = mkPkgs nixpkgs "x86_64-linux" { };

                # Use flake version of nixpkgs for nix shells and others
                nix.registry.nixpkgs.flake = nixpkgs;
              }

              ./nixos-config/hosts/icarus/configuration.nix

              inputs.home-manager.nixosModules.home-manager
              (mkHomeManagerModule { homePath = ./nixos-config/hosts/icarus/home.nix; })
            ];
          };

          artemis = nixpkgs.lib.nixosSystem {
            system = "x86_64-linux";
            specialArgs = { inherit inputs username flakePath; };
            modules = [
              {
                nixpkgs.pkgs = mkPkgs nixpkgs "x86_64-linux" {
                  extraConfig.cudaCapabilities = [ "8.9" ]; # Optimize CUDA packages for 40xx
                };

                # Use flake version of nixpkgs for nix shells and others
                nix.registry.nixpkgs.flake = nixpkgs;
              }

              ./nixos-config/hosts/artemis/configuration.nix

              inputs.home-manager.nixosModules.home-manager
              (mkHomeManagerModule { homePath = ./nixos-config/hosts/artemis/home.nix; })
            ];
          };
        };

      nixOnDroidConfigurations.daedalus =
        let
          flakePath = "path:/data/data/com.termux.nix/files/home/dotfiles";
        in
        inputs.nix-on-droid.lib.nixOnDroidConfiguration {
          pkgs = mkPkgs nod-nixpkgs "aarch64-linux" { };
          extraSpecialArgs = { inherit inputs username flakePath; };
          modules = [
            # Use flake version of nixpkgs for nix shells and others
            { nix.registry.nixpkgs.flake = nod-nixpkgs; }

            ./nixos-config/hosts/daedalus/configuration.nix

            # Home manager
            (mkHomeManagerModule { configPath = ./nixos-config/hosts/daedalus/home.nix; })
          ];
        };
    };
}
