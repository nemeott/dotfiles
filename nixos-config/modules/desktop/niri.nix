{
  lib,
  pkgs,
  username,
  ...
}:

let
  # PATH for the wrapper script when it runs under the portal's systemd service
  binPath = lib.makeBinPath (
    with pkgs;
    [
      yazi
      foot
      gnused
      coreutils
    ]
  );

  termfilechooserConfig = pkgs.writeText "termfilechooser-config" ''
    [filechooser]
    cmd=${pkgs.xdg-desktop-portal-termfilechooser}/share/xdg-desktop-portal-termfilechooser/yazi-wrapper.sh
    env=TERMCMD='foot --app-id=termfilechooser'
    env=PATH="$PATH:${binPath}:/run/current-system/sw/bin"
    default_dir=$HOME
    open_mode=suggested
    save_mode=last
  '';
in
{
  # Name the generation
  system.nixos.tags = [ "Niri" ];

  # Tiling window manager
  programs.niri.enable = true;

  # Interface with X11 apps
  programs.xwayland.enable = true;

  environment = {
    # Attempt to open compatible apps with Wayland
    sessionVariables.NIXOS_OZONE_WL = "1";

    systemPackages = with pkgs; [
      xwayland-satellite # X11 compatibility for Wayland
    ];
  };

  # Allow screen rotation with Niri
  services.iio-niri = {
    enable = true;
    extraArgs = [ "--lock-rotation" ];
  };

  #
  # Don't turn off computer if lid shut at zero brightness
  #

  # Disable default handling
  services.logind.settings.Login = {
    HandleLidSwitch = "ignore";
    HandleLidSwitchExternalPower = "ignore";
    HandleLidSwitchDocked = "ignore";
  };

  #
  # Yazi + Foot file chooser
  #

  xdg.portal = {
    extraPortals = [ pkgs.xdg-desktop-portal-termfilechooser ];
    config.niri."org.freedesktop.impl.portal.FileChooser" = lib.mkForce "termfilechooser";
  };

  systemd.tmpfiles.rules = [
    "d /home/${username}/.config/xdg-desktop-portal-termfilechooser 0755 ${username} users - -"
    "L+ /home/${username}/.config/xdg-desktop-portal-termfilechooser/config - - - - ${termfilechooserConfig}"
  ];

  systemd.user.services.xdg-desktop-portal-termfilechooser = {
    overrideStrategy = "asDropin"; # Patch the packaged unit instead of replacing it
    path = with pkgs; [
      bash
      coreutils
      gnused
      yazi
      foot
    ];
  };

  # Make the file chooser work with Okular
  environment.sessionVariables.QT_QPA_PLATFORMTHEME = "xdgdesktopportal";
}
