# kernel.nix: slim Clang + Thin LTO kernel, configured from a modprobed-db snapshot.
#
# Workflow:
#   cp ~/.local/share/modprobed-db/modprobed.db ./kernel-modules.db && git add kernel-modules.db
#   nixos-rebuild boot --flake .#<host>     # reboot into it; use `switch` once you trust it
#
# How it works:
#   1. nixpkgs generates the full base config (baseKernel: Clang, Thin LTO, native CPU).
#   2. slimConfig runs the kernel's own `make localmodconfig` on it, using the db plus
#      keepModules below. It has to be a derivation: mapping module names to Kconfig
#      symbols means scanning the kernel source's Makefiles, which Nix evaluation can't do.
#   3. linuxManualConfig builds exactly that config. `config` and `features` are given
#      by hand, the same way nixpkgs' generic.nix does, so nothing is parsed at eval
#      time (no import-from-derivation).
{
  inputs,
  config,
  lib,
  pkgs,
  ...
}:

with inputs.nixpkgs-kernel.legacyPackages.${pkgs.stdenv.hostPlatform.system};

let
  kernel = linux_7_3;
  llvm = llvmPackages_latest;
  localVersion = "-native-thinlto-slim";

  clangStdenv = overrideCC llvm.stdenv (
    # Use LLVM bintools instead of GNU binutils
    llvm.stdenv.cc.override { inherit (llvm) bintools; }
  );

  #
  # User configuration
  #

  # Modules to keep even if modprobed-db never saw them loaded.
  # Key: module name (as in lsmod). Value: why you want it.
  # TODO: Check these
  keepModules = {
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

  # Kconfig symbols to keep by name, for drivers localmodconfig can't map from a
  # module name (it prints "<name> config not found!" in the build log).
  # The build fails if one of these can't be enabled (unmet dependency).
  # TODO: Check these
  keepSymbols = {
    AUTOFS_FS = "systemd automounts";
    INTEL_VSEC = "in the db, but localmodconfig couldn't map intel_vsec";
    INTEL_VBTN = "laptop buttons / tablet mode; in the db, couldn't map intel_vbtn";
  };

  # Options that must still be =y after slimming. Guards against toolchain
  # detection going wrong in the config derivation (a missing tool makes Kconfig
  # silently drop options).
  mustSurvive = [
    "CC_IS_CLANG"
    "LTO_CLANG_THIN"
    "DEBUG_INFO_BTF"
    "X86_NATIVE_CPU"
    "EFI_STUB"
  ];

  # Also keep every module NixOS itself declares (initrd + boot.kernelModules).
  # This is the safety net for boot-critical drivers (nvme, xhci, ...). If
  # evaluation reports infinite recursion, set it to false and add the initrd
  # modules you need to keepModules instead.
  includeNixosDeclared = true;

  #
  # Auto-build
  #

  nixosDeclared = lib.optionals includeNixosDeclared (
    config.boot.initrd.availableKernelModules
    ++ config.boot.initrd.kernelModules
    ++ config.boot.kernelModules
  );

  # localmodconfig reads module names from the first column, so the db is used as-is
  lsmod = writeText "lsmod.txt" (
    lib.replaceStrings [ "-" ] [ "_" ] (
      lib.concatStringsSep "\n" (
        [ (builtins.readFile ./modprobed.db) ] ++ lib.attrNames keepModules ++ nixosDeclared
      )
    )
    + "\n"
  );

  # The unslimmed kernel: used only for its generated .config and its `features`
  baseKernel = kernel.override {
    stdenv = clangStdenv;
    extraMakeFlags = [ "LLVM=1" ];
    ignoreConfigErrors = true; # Rust-dependent options below can't be satisfied
    structuredExtraConfig = with lib.kernel; {
      LOCALVERSION = freeform localVersion;
      X86_NATIVE_CPU = yes;
      LTO_CLANG_THIN = yes;

      # Rust can't be combined with Thin LTO + BTF (init/Kconfig), so leave it out
      RUST = lib.mkOverride 40 unset;
      NOVA_CORE = lib.mkOverride 40 unset;
      DRM_NOVA = lib.mkOverride 40 unset;
      DRM_PANIC_SCREEN_QR_CODE = lib.mkOverride 40 unset;
    };
  };

  # Patterns (after CONFIG_) the final config must contain
  mustHave = map (s: "${s}=y") mustSurvive ++ map (s: "${s}=[ym]") (lib.attrNames keepSymbols);

  slimConfig = clangStdenv.mkDerivation {
    name = "linux-${kernel.version}-slim.config";
    inherit (kernel) src;
    # Kconfig probes the toolchain (pahole for BTF, linker, readelf, ...), so use
    # the same tools the real config and kernel builds get
    nativeBuildInputs =
      (baseKernel.configfile.nativeBuildInputs or [ ])
      ++ (baseKernel.nativeBuildInputs or [ ])
      ++ [
        flex
        bison
        bc
        perl
        pahole
        ripgrep
      ];
    dontConfigure = true;
    dontFixup = true;

    buildPhase = ''
      runHook preBuild
      patchShebangs scripts

      cp ${baseKernel.configfile} .config
      chmod u+w .config
      make LLVM=1 olddefconfig

      # Disable every module not in the list. Prompts for new symbols get Enter
      # (process substitution: stdenv enables pipefail and `yes` dies of SIGPIPE)
      make LLVM=1 LSMOD=${lsmod} localmodconfig < <(yes "" 2>/dev/null)

      # Enable keepSymbols only if off; never turn a built-in (=y) into a module
      ${lib.concatMapStrings (sym: ''
        case "$(scripts/config --state ${sym})" in y|m) ;; *) scripts/config --module ${sym} ;; esac
      '') (lib.attrNames keepSymbols)}
      make LLVM=1 olddefconfig

      for pat in ${lib.escapeShellArgs mustHave}; do
        rg -q "^CONFIG_$pat$" .config || { echo "missing CONFIG_$pat" >&2; exit 1; }
      done
      runHook postBuild
    '';

    installPhase = ''
      runHook preInstall
      cp .config $out
      runHook postInstall
    '';
  };

  slimKernel = (linuxManualConfig.override { stdenv = clangStdenv; }) {
    inherit (kernel) src version;
    modDirVersion = "${kernel.modDirVersion}${localVersion}";
    configfile = slimConfig;
    extraMakeFlags = [ "LLVM=1" ];
    kernelPatches = kernel.kernelPatches or [ ];

    # What nixpkgs' generic.nix tells linuxManualConfig. Without it the kernel
    # looks non-modular (no modules installed, depmod then fails with
    # "Bad version passed .") unless the config is parsed via import-from-derivation.
    config = {
      CONFIG_MODULES = "y";
      CONFIG_FW_LOADER = "m";
    };
    # Advertise what the stock nixpkgs kernel advertises (efiBootStub for
    # systemd-boot, netfilterRPFilter for the firewall, ...)
    features = baseKernel.features or { efiBootStub = true; };
  };
in
{
  options.boot.kernelVariant = lib.mkOption {
    type = lib.types.enum [
      "stock"
      "native-lto-slim"
    ];
    default = "stock";
    description = ''
      Which kernel to boot:
        native-lto-slim - Clang + Thin LTO kernel trimmed to the modprobed-db snapshot (this module's build)
        stock           - Default linux packages from nixpkgs
    '';
  };

  config = lib.mkMerge [
    (lib.mkIf (config.boot.kernelVariant == "stock") {
      # Stock kernel from the pinned nixpkgs-kernel
      boot.kernelPackages = linuxPackages;
    })

    (lib.mkIf (config.boot.kernelVariant == "native-lto-slim") {
      boot.kernelPackages = linuxPackagesFor slimKernel;

      # Inspect the generated config without building the kernel:
      #   nix build .#nixosConfigurations.<host>.config.system.build.slimKernelConfig
      system.build.slimKernelConfig = slimConfig;
    })
  ];
}
