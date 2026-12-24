{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    # Media players
    vlc

    # Camera
    cheese

    # CLI media tools
    ffmpeg
    imagemagick

    # Image viewer
    pix

    # File manager
    nemo-with-extensions

    # Color picker
    wl-color-picker
  ];
}
