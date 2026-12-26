# Shared NixOS laptop configuration for icarus + artemis
{ pkgs, ... }:

{
  imports = [
    # Modules
    ../modules/desktop/catppuccin.nix
    # ../modules/desktop/cinnamon.nix
    ../modules/desktop/greeter.nix
    ../modules/desktop/niri.nix
    ../modules/desktop/noctalia.nix
    # ../modules/desktop/umbriel.nix
    ../modules/desktop/vicinae.nix
    ../modules/hardware/audio.nix
    ../modules/network/networking.nix
    ../modules/system/brightness-control.nix
    ../modules/system/user.nix

    # Packages
    ../modules/packages/ai/pi.nix
    ../modules/packages/apps/messaging.nix
    ../modules/packages/apps/productivity.nix
    ../modules/packages/browsers/firefox.nix
    ../modules/packages/browsers/helium-browser.nix
    ../modules/packages/browsers/zen-browser.nix
    ../modules/packages/cli/cli.nix
    ../modules/packages/core/base.nix
    ../modules/packages/core/fonts.nix
    ../modules/packages/core/nix.nix
    ../modules/packages/dev/dev.nix
    ../modules/packages/media/media.nix
    ../modules/packages/tools/tailscale.nix
  ];

  fileSystems."/".options = [
    "noatime" # Disable access time updates for better performance (not usually needed by modern programs)
    "commit=15" # Flush ext4 journal to disk less to reduce write operations (5s default)
  ];

  # Bootloader
  boot = {
    loader = {
      systemd-boot.enable = true;
      efi.canTouchEfiVariables = true;
    };

    # Applied at boot time
    kernelParams = [
      "nmi_watchdog=0" # Disable NMI watchdog for performance improvement (less CPU usage)
      "pcie_aspm.policy=powersupersave" # Enable PCIe ASPM for better power saving (less power usage)
      "rcu_nocbs=all" # VERY IMPORTANT FOR LOWERING tick_nohz_handler USAGE (went from ~1000 to ~300 idle)
      "rcutree.enable_rcu_lazy=1" # Enable lazy RCU for +5-10% battery savings (slightly worse disk I/O)
      "transparent_hugepage=madvise" # Reduce memory usage
    ];

    # Applied at runtime
    kernel.sysctl = {
      # Power-saving dirty writeback settings (less disk writes)
      "vm.dirty_writeback_centisecs" = 5000;
      "vm.dirty_expire_centisecs" = 5000;
      "vm.laptop_mode" = 5; # Enable laptop mode for better power saving (less disk writes)
    };

    extraModprobeConfig = ''
      # Power saving for Intel HDA audio (used with power-profiles-daemon)
      options snd_hda_intel power_save=1 power_save_controller=Y
    '';
  };

  # Battery draw under load much less than default from my testing (https://github.com/nemeott/scx_benchmark)
  # Also helps latency for interactive workloads
  services.scx-loader = {
    enable = true;
    # scheduler = "scx_bpfland";
    config.default_sched = "scx_cake";
    # scheduler = "scx_cosmos";
    # extraArgs = [ "-m powersave" ]; # TODO: Switch when battery mode switches
    # scheduler = "scx_lavd";
    # extraArgs = [ "--autopower" ];
    # scheduler = "scx_pandemonium";
  };

  # Profile Linux kernel modules to help build minimal config later
  environment.systemPackages = [ pkgs.modprobed-db ];
  systemd = {
    packages = [ pkgs.modprobed-db ];

    # Auto start the services
    user = {
      services.modprobed-db = {
        wantedBy = [ "default.target" ];
        path = with pkgs; [
          kmod
          coreutils
          gawk
          gnugrep
          gnused
          findutils
          getent
        ];
        serviceConfig.ExecStart = [
          "" # Clear hardcoded /usr/bin path
          "${pkgs.modprobed-db}/bin/modprobed-db storesilent" # systemctl --user cat modprobed-db | rg 'Exec|Type'
        ];
      };
      timers.modprobed-db.wantedBy = [ "timers.target" ];
    };
  };
  # TODO: Check these: https://github.com/NotAShelf/bunker-patches/blob/08f95845ae8b3749453a0ac16ca581aab2028af3/module.nix#L888

  systemd = {
    # Faster restarts (no waiting for long processes)
    user.settings.Manager = {
      DefaultTimeoutStopSec = 10;
      DefaultTimeoutStartSec = 10;
    };

    # Hibernate after 60 minutes of suspend
    sleep.settings.Sleep.HibernateDelaySec = "1h";
  };
  services = {
    # logind.settings.Login = {
    #   HandleLidSwitch = "suspend-then-hibernate";
    #   HandleLidSwitchExternalPower = "suspend-then-hibernate";
    # };

    # Auto-nice daemon to improve responsiveness and reduce lag during resource-heavy workloads
    ananicy = {
      enable = true;
      package = pkgs.ananicy-cpp;
      rulesProvider = pkgs.ananicy-rules-cachyos;
    };

    # ! TODO: Disable systemd-oomd?
    earlyoom.enable = true; # Better OOM handling

    udev.extraRules = ''
      # Udev rule to set PCI and USB power control to auto for better power management (used with power-profiles-daemon)
      ACTION=="add", SUBSYSTEM=="pci", TEST=="power/control", ATTR{power/control}="auto"
      ACTION=="add", SUBSYSTEM=="usb", TEST=="power/control", ATTR{power/control}="auto"

      # Disable auto for Wireless Logitech mouse (fixes lag after not using mouse for a while)
      ACTION=="add", SUBSYSTEM=="usb", ATTR{idVendor}=="046d", ATTR{idProduct}=="c548", TEST=="power/control", ATTR{power/control}="on"
    '';

    # Enable power-profiles-daemon for power management
    power-profiles-daemon.enable = true;
    upower.enable = true; # Let Noctalia-shell detect battery status

    # Enable removable media management
    udisks2.enable = true; # Disk management
    devmon.enable = true; # Automatic device mounting
    gvfs.enable = true; # Userspace virtual filesystem

    # More efficient time synchronization for laptops
    chrony.enable = true;
  };

  # Bluetooth
  hardware.bluetooth = {
    enable = true;
    powerOnBoot = false; # Don't power on Bluetooth by default
  };

  # # Enable CUPS to print documents.
  # services.printing.enable = true;

  # # Enable thunderbolt management with bolt
  # environment.systemPackages = [ pkgs.bolt ];
  # services.hardware.bolt.enable = true;
  # # Enroll device with: boltctl enroll DEVICE
  # # Temporarily add device with: boltctl authorize DEVICE

  # programs.gnupg.agent = {
  #   enable = true;
  #   enableSSHSupport = true;
  # };

  # Enable the OpenSSH daemon.
  # services.openssh.enable = true;

  # Set time zone and select internationalisation properties
  time.timeZone = "America/New_York";

  nix.settings.experimental-features = [
    "nix-command"
    "flakes"
  ];
}
