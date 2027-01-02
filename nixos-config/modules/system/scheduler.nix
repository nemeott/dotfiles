{
  config,
  lib,
  pkgs,
  ...
}:

# Defaults (tuned from the scx_benchmark results on Icarus):
#   power-saver -> scx_cake               lowest idle draw
#   balanced    -> scx_bpfland -m auto    responsive beside background builds
#   performance -> none (kernel default)  max throughput, no scx overhead

let
  cfg = config.services.scx-profile-switch;

  # One bash `case` branch per configured profile: `power-saver) target='…';;`
  profileCases = lib.concatStringsSep "\n" (
    lib.mapAttrsToList (
      profile: spec: "      ${profile}) target=${lib.escapeShellArg spec};;"
    ) cfg.profiles
  );

  scxProfileSwitch = pkgs.writeShellScript "scx-profile-switch" ''
    set -uo pipefail

    log() { logger -t scx-profile-switch -- "$*" 2>/dev/null || echo "$*"; }

    last_profile=""

    # Stop whatever is running, then run the scheduler described by $2
    # Scheduler name with or without arguments or "none" for the kernel default
    # $1 is the profile name, used for logging.
    apply_target() {
      local profile="$1" target="$2" sched args
      scxctl stop >/dev/null 2>&1 || true
      read -r sched args <<< "$target"
      if [ -z "$sched" ] || [ "$sched" = "none" ]; then
        log "$profile: kernel default scheduler"
        return 0
      fi
      local ok=1
      if [ -n "$args" ]; then
        scxctl start -s "$sched" --args="$args" && ok=0
      else
        scxctl start -s "$sched" && ok=0
      fi
      if [ "$ok" = 0 ]; then
        log "$profile: $target"
      else
        log "$profile: FAILED to start '$target'"
      fi
    }

    apply_profile() {
      local profile target
      profile="$(powerprofilesctl get 2>/dev/null)" || return 0
      [ "$profile" = "$last_profile" ] && return 0
      last_profile="$profile"
      case "$profile" in
    ${profileCases}
        *)
          log "unknown profile '$profile'"
          return 0
          ;;
      esac
      apply_target "$profile" "$target"
    }

    # The unit cannot order itself after power-profiles-daemon (PPD ships
    # Before=multi-user.target, which cycles with our WantedBy=multi-user.target),
    # so wait for PPD's D-Bus name to appear instead. Bounded so a broken or
    # absent PPD cannot hang the watcher.
    waited=0
    until powerprofilesctl get >/dev/null 2>&1; do
      sleep 1
      waited=$((waited + 1))
      if [ "$waited" -ge 30 ]; then
        log "power-profiles-daemon not available after 30s; will apply on next profile change"
        break
      fi
    done

    apply_profile

    # React to power-profile changes. PPD emits PropertiesChanged on its object when ActiveProfile changes.
    PPD_MATCH="type='signal',interface='org.freedesktop.DBus.Properties',member='PropertiesChanged',path='/org/freedesktop/UPower/PowerProfiles'"
    dbus-monitor --system "$PPD_MATCH" 2>/dev/null |
      while IFS= read -r _sig; do
        apply_profile
      done
  '';
in
{
  options.services.scx-profile-switch = {
    profiles = lib.mkOption {
      type = lib.types.attrsOf lib.types.str;
      default = {
        power-saver = "scx_cake";
        balanced = "scx_bpfland -m auto";
        performance = "none";
      };
      description = ''
        Mapping of power-profiles-daemon profile to the sched-ext scheduler to run.
        Each value is a scheduler name optionally followed by arguments
        (e.g. "scx_bpfland -m auto"), or "none" (or the empty string) to run no
        sched-ext scheduler and fall back to the kernel default.
      '';
      example = lib.literalExpression ''
        {
          power-saver = "scx_cake";
          balanced = "scx_bpfland";
          performance = "none";
        }
      '';
    };
  };

  config = {
    assertions = [
      {
        assertion = builtins.all (p: builtins.hasAttr p cfg.profiles) [
          "power-saver"
          "balanced"
          "performance"
        ];
        message = ''
          services.scx-profile-switch.profiles must define the power-saver, balanced, and performance profiles.
        '';
      }
    ];

    # scx_loader provides the daemon + scxctl; the watcher picks the scheduler, so don't let scx_loader auto-start one at boot
    services.scx-loader = {
      enable = true;
      config.default_mode = "Auto"; # Generate config to prevent error messages
    };

    systemd.services.scx-profile-switch = {
      description = "Match the sched-ext scheduler to the power profile";
      wantedBy = [ "multi-user.target" ];
      # NOTE: deliberately NOT ordered after power-profiles-daemon.service: PPD
      # ships Before=multi-user.target, and After=PPD + WantedBy=multi-user.target
      # makes systemd report an ordering cycle and drop this unit's start job at
      # boot. The script waits for PPD's D-Bus name itself instead.
      after = [
        "scx_loader.service"
        "dbus.service"
      ];
      requires = [ "scx_loader.service" ];
      path = with pkgs; [
        scx-loader # scxctl
        power-profiles-daemon # powerprofilesctl
        dbus # dbus-monitor
        util-linux # logger
      ];
      serviceConfig = {
        Type = "simple";
        ExecStart = "${scxProfileSwitch}";
        Restart = "always";
        RestartSec = 5;
      };
    };
  };
}
