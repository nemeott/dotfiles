# Pure builder for the slim Clang + Thin LTO kernel. No NixOS options here;
# default.nix passes in everything.
#
# Steps:
#   1. nixpkgs generates the full config (fullKernel: Clang, Thin LTO).
#   2. slimConfig runs the kernel's own `make localmodconfig` on it. This has to be
#      a derivation: mapping module names to Kconfig symbols means scanning the
#      kernel source's Makefiles, which Nix evaluation can't do.
#   3. linuxManualConfig builds exactly that config. `config` and `features` are
#      given by hand (like nixpkgs' generic.nix does) so nothing is parsed at eval
#      time (no import-from-derivation).
{
  lib,
  kpkgs, # package set to build from (nixpkgs-kernel)
  kernel, # kernel to derive from, e.g. kpkgs.linux_7_3
  localVersion,
  nativeCpu, # -march=native: tunes for the machine doing the BUILD
  lsmodText, # newline-separated module names for localmodconfig
  keepSymbols, # attrset: Kconfig symbol -> reason
}:

let
  inherit (kpkgs)
    bc
    bison
    flex
    linuxManualConfig
    overrideCC
    pahole
    perl
    ripgrep
    writeText
    ;

  llvm = kpkgs.llvmPackages_latest;

  # Clang with LLVM bintools instead of GNU binutils
  clangStdenv = overrideCC llvm.stdenv (llvm.stdenv.cc.override { inherit (llvm) bintools; });

  # Options that must still be =y after slimming. Guards against toolchain
  # detection going wrong (a missing tool makes Kconfig silently drop options).
  mustSurvive = [
    "CC_IS_CLANG"
    "LTO_CLANG_THIN"
    "DEBUG_INFO_BTF"
    "EFI_STUB"
  ]
  ++ lib.optional nativeCpu "X86_NATIVE_CPU";

  # Patterns (after CONFIG_) the final config must contain
  mustHave = map (s: "${s}=y") mustSurvive ++ map (s: "${s}=[ym]") (lib.attrNames keepSymbols);

  lsmod = writeText "lsmod.txt" lsmodText;

  # The unslimmed kernel: used only for its generated .config and its `features`
  fullKernel = kernel.override {
    stdenv = clangStdenv;
    extraMakeFlags = [ "LLVM=1" ];
    ignoreConfigErrors = true; # The Rust-dependent options below can't be satisfied
    structuredExtraConfig =
      with lib.kernel;
      {
        LOCALVERSION = freeform localVersion;
        LTO_CLANG_THIN = yes;

        # Rust can't be combined with Thin LTO + BTF (init/Kconfig)
        RUST = lib.mkOverride 40 unset;
        NOVA_CORE = lib.mkOverride 40 unset;
        DRM_NOVA = lib.mkOverride 40 unset;
        DRM_PANIC_SCREEN_QR_CODE = lib.mkOverride 40 unset;
      }
      // lib.optionalAttrs nativeCpu { X86_NATIVE_CPU = yes; };
  };

  slimConfig = clangStdenv.mkDerivation {
    name = "linux-${kernel.version}-slim.config";
    inherit (kernel) src;

    # Kconfig probes the toolchain (pahole for BTF, linker, readelf, ...), so use
    # the same tools the real config and kernel builds get
    nativeBuildInputs =
      (fullKernel.configfile.nativeBuildInputs or [ ])
      ++ (fullKernel.nativeBuildInputs or [ ])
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

      cp ${fullKernel.configfile} .config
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

    # Without `config`, the kernel looks non-modular (no modules installed, depmod
    # fails with "Bad version passed .") unless the config is parsed via import-from-derivation
    config = {
      CONFIG_MODULES = "y";
      CONFIG_FW_LOADER = "m";
    };
    # Advertise what the stock nixpkgs kernel advertises (efiBootStub for
    # systemd-boot, netfilterRPFilter for the firewall, ...)
    features = fullKernel.features or { efiBootStub = true; };
  };
in
{
  inherit slimConfig slimKernel;
  packages = kpkgs.linuxPackagesFor slimKernel; # what boot.kernelPackages wants
}
