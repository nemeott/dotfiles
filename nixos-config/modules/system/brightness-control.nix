{
  lib,
  pkgs,
  config,
  ...
}:

{
  options = {
    hardware.backlight.device = lib.mkOption {
      type = lib.types.str;
      description = "Backlight device name (e.g. intel_backlight, nvidia_wmi_ec_backlight)";
    };
  };

  config = {
    environment.systemPackages = with pkgs; [
      brightnessctl
      # Custom brightness control scripts (0%, 1, 1%, 5%, 10%, ...)
      # Change back to --class=backlight if needed
      (writeShellApplication {
        name = "brightness_down";
        runtimeInputs = [ brightnessctl ];
        text = ''
          device="${config.hardware.backlight.device}"
          value=$(brightnessctl --device="$device" -m 2>/dev/null | cut -d, -f3)
          percent=$(brightnessctl --device="$device" -m 2>/dev/null | cut -d, -f4 | sed 's/%//')
          if [ "$value" -le 1 ]; then
              brightnessctl --device="$device" set 0%
          elif [ "$percent" -le 1 ]; then
              brightnessctl --device="$device" set 1
          elif [ "$percent" -le 5 ]; then
              brightnessctl --device="$device" set 1%
          else
              brightnessctl --device="$device" set 5%-
          fi
        '';
      })
      (writeShellApplication {
        name = "brightness_up";
        runtimeInputs = [ brightnessctl ];
        text = ''
          device="${config.hardware.backlight.device}"
          value=$(brightnessctl --device="$device" -m 2>/dev/null | cut -d, -f3)
          percent=$(brightnessctl --device="$device" -m 2>/dev/null | cut -d, -f4 | sed 's/%//')
          if [ "$value" -eq 0 ]; then # 1
              brightnessctl --device="$device" set 1
          elif [ "$percent" -eq 1 ]; then # 3 (comes before 2 in case device only uses brightness scale of 100)
              brightnessctl --device="$device" set 5%
          elif [ "$value" -eq 1 ]; then # 2
              brightnessctl --device="$device" set 1%
          else # 4
              brightnessctl --device="$device" set +5%
          fi
        '';
      })
    ];
  };
}
