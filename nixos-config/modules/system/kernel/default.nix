# Shared kernel module: stock nixpkgs kernel, or a slim Clang + Thin LTO kernel
# built from a per-host modprobed-db snapshot (see native-lto-slim.nix for how).
#
# Per host:
#   boot.kernelVariant = "native-lto-slim";
#   boot.customKernel.slim.modprobedDb = ./modprobed.db;
#   boot.customKernel.slim.keepSymbols.SYMBOL_NAME = "why";   # host-specific extras (optional)
#
# Refreshing a snapshot (on that host, after normal use):
#   cp ~/.local/share/modprobed-db/modprobed.db hosts/<host>/modprobed.db
#   git add hosts/<host>/modprobed.db
#   nixos-rebuild boot --flake .#<host>     # `switch` once you trust it
{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:

let
  cfg = config.boot.customKernel;
  # kpkgs = inputs.nixpkgs-kernel.legacyPackages.${pkgs.stdenv.hostPlatform.system};
  kpkgs = import inputs.nixpkgs-kernel {
    inherit (pkgs.stdenv.hostPlatform) system;
    config.allowUnfree = true; # Allow unfree for NVIDIA drivers
  };

  # Modules NixOS itself declares (initrd + boot.kernelModules): the safety net
  # for boot-critical drivers (nvme, xhci, ...)
  nixosDeclared = lib.optionals cfg.slim.includeNixosDeclared (
    config.boot.initrd.availableKernelModules
    ++ config.boot.initrd.kernelModules
    ++ config.boot.kernelModules
  );

  # localmodconfig reads module names from the first column, so the db is used as-is
  lsmodText =
    lib.replaceStrings [ "-" ] [ "_" ] (
      lib.concatStringsSep "\n" (
        [ (builtins.readFile cfg.slim.modprobedDb) ] ++ lib.attrNames cfg.slim.keepModules ++ nixosDeclared
      )
    )
    + "\n";

  native-lto-slim = import ./native-lto-slim.nix {
    inherit lib kpkgs lsmodText;
    inherit (cfg) localVersion nativeCpu;
    inherit (cfg.slim) keepSymbols;
    kernel = cfg.base;
  };
in
{
  options.boot = {
    kernelVariant = lib.mkOption {
      type = lib.types.enum [
        "stock"
        "native-lto-slim"
      ];
      default = "stock";
      description = ''
        Which kernel to boot:
          stock           - Unmodified kernel from nixpkgs-kernel
          native-lto-slim - Clang + Thin LTO kernel trimmed to the host's modprobed-db snapshot
      '';
    };

    customKernel = {
      base = lib.mkOption {
        type = lib.types.package;
        default = kpkgs.linux_7_3;
        defaultText = lib.literalExpression "inputs.nixpkgs-kernel.legacyPackages.<system>.linux_7_3";
        description = "Kernel version used by both variants.";
      };

      localVersion = lib.mkOption {
        type = lib.types.str;
        default = "-native-thinlto-slim";
        description = "LOCALVERSION suffix of the slim kernel.";
      };

      nativeCpu = lib.mkOption {
        type = lib.types.bool;
        default = true;
        description = ''
          Build the slim kernel with -march=native (X86_NATIVE_CPU). This tunes for the
          machine that does the BUILD, so build each host's kernel on that host
          (or on an identical CPU).
        '';
      };

      slim = {
        modprobedDb = lib.mkOption {
          type = lib.types.nullOr lib.types.path;
          default = null;
          example = lib.literalExpression "./modprobed.db";
          description = "This host's modprobed-db snapshot. Required for native-lto-slim.";
        };

        keepModules = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = { };
          description = ''
            Modules to keep even if modprobed-db never saw them loaded.
            Name (as in lsmod) -> reason.
          '';
        };

        keepSymbols = lib.mkOption {
          type = lib.types.attrsOf lib.types.str;
          default = { };
          description = ''
            Kconfig symbols to keep by name, for drivers localmodconfig can't map from a
            module name (it prints "<name> config not found!" in the build log).
            Symbol -> reason. The build fails if one can't be enabled (unmet dependency).
          '';
        };

        includeNixosDeclared = lib.mkOption {
          type = lib.types.bool;
          default = true;
          description = ''
            Also keep every module NixOS declares (initrd + boot.kernelModules).
            If evaluation reports infinite recursion, set this to false and add the
            initrd modules you need to keepModules instead.
          '';
        };
      };
    };
  };

  config = lib.mkMerge [
    # Keeps that apply to every host. Hosts add their own under the same options
    # (use new keys; the same key defined twice with different text conflicts).
    {
      boot.customKernel.slim.keepModules = {
        vfat = "EFI system partition and USB sticks";
        exfat = "exFAT SD cards and drives";
        ntfs3 = "Windows partitions";
        udf = "optical media";
        isofs = "ISO images and optical media";
        loop = "loop devices (ISO mounts, AppImages, disk images)";
        dm_crypt = "LUKS";
        usb_storage = "USB mass storage, even if no stick was plugged in when sampled";
        uas = "USB attached SCSI (fast external drives)";
        ipt_rpfilter = "NixOS firewall reverse-path filter (kernel advertises netfilterRPFilter)";
        ip6t_rpfilter = "same, for IPv6";
      };

      boot.customKernel.slim.keepSymbols = {
        AUTOFS_FS = "systemd automounts";
      };
    }

    (lib.mkIf (config.boot.kernelVariant == "stock") {
      boot.kernelPackages = kpkgs.linuxPackagesFor cfg.base;
    })

    (lib.mkIf (config.boot.kernelVariant == "native-lto-slim") {
      assertions = [
        {
          assertion = cfg.slim.modprobedDb != null;
          message = "boot.kernelVariant = \"native-lto-slim\" needs boot.customKernel.slim.modprobedDb (a git-added snapshot).";
        }
      ];

      boot.kernelPackages = native-lto-slim.packages;

      # Inspect the generated config without building the kernel:
      #   nix build .#nixosConfigurations.<host>.config.system.build.slimKernelConfig -L
      system.build.slimKernelConfig = native-lto-slim.slimConfig;
    })
  ];
}
