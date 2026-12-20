# TODO: rfkill unblock wlan just in case (happens every so often)
# https://nixos.wiki/wiki/Encrypted_DNS

{ lib, config, ... }:

let
  secrets = import ../../secrets.nix;

  hostname = config.networking.hostName;
  captiveInterface = config.networking.captiveInterface;
in
{
  imports = [ ./cake-autorate-module.nix ];

  options.networking.captiveInterface = lib.mkOption {
    type = lib.types.str;
    example = "wlp2s0";
    description = "Wi-Fi interface used for captive portal detection and login.";
  };

  config = {
    # Dedicated Chrome instance to log into captive portals without messing with DNS settings
    programs.captive-browser = {
      enable = true;
      interface = captiveInterface;
    };

    # Use correct regulatory domain for WiFi (default is global which is more restrictive)
    boot.extraModprobeConfig = ''
      options cfg80211 ieee80211_regdom=US
    '';

    # Boot while network manager is loading (don't wait for it to finish setting up)
    systemd.services.NetworkManager-wait-online.enable = false;

    networking = {
      # hostName is set by the host config (icarus/configuration.nix)

      # TODO: Disable DNS with keybind or script/service

      # Enable networking
      dhcpcd.enable = false; # Disable dhcpcd since we are using NetworkManager
      networkmanager = {
        enable = true;
        dns = "systemd-resolved";
        wifi.powersave = true;
      };

      firewall = {
        enable = true;

        allowedTCPPorts = [
          # 3000 # npx serve
          53317 # LocalSend
          5037 # ADB
        ];
        allowedUDPPorts = [ 53317 ]; # LocalSend
      };
    };

    services = {
      # TODO: Convert to systemd service to allow toggling DNS?
      # Set /etc/systemd/resolved.conf to use NextDNS with DNS over TLS
      resolved = {
        enable = true;
        settings.Resolve =
          let
            host = lib.strings.toSentenceCase hostname;
            next-dns-id = secrets."next-dns-id";
          in
          {
            DNS = [
              "45.90.28.0#${host}-${next-dns-id}.dns.nextdns.io"
              "45.90.30.0#${host}-${next-dns-id}.dns.nextdns.io"
              "2a07:a8c0::#${host}-${next-dns-id}.dns.nextdns.io"
              "2a07:a8c1::#${host}-${next-dns-id}.dns.nextdns.io"
            ];
            Domains = [
              "~."
              "~msu.edu"
            ];

            DNSOverTLS = "yes"; # Switch to opportunistic if bad ISP and WiFi block DoT port
            DNSSEC = "no"; # Can cause issues with certain sites
            Cache = "yes";

            # DNS over HTTPS not yet supported by systemd-resolved
            # Wait for https://github.com/systemd/systemd/pull/31537 and corresponding support in NixOS
            # services.resolved.DNSOverHTTPS = "true";
          };
      };

      cake-autorate = {
        enable = true;
        # TODO: Not needed in some locations?
        autoStart = false; # Start the systemd service

        interface = captiveInterface;

        percent = 95; # Percentage of the speeds to use
        download = {
          min = 5000; # Third to half of worst speed
          base = 50000;
          speed = 537500; # Mesaured download speed
        };
        upload = {
          min = 5000;
          base = 50000;
          speed = 209400; # Measured upload speed
        };
      };
    };
  };
}
