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
    vipsdisp

    # File manager
    nemo-with-extensions

    # Color picker
    wl-color-picker

    # Media editing
    gimp-with-plugins # Image editor (gmic, lighting, resynthisizer)
    inkscape # Vector graphics editor
    # inkscape-with-extensions
    # aseprite # Pixel art editor and animator
    audacity # Audio editor

    # Music
    musescore
    muse-sounds-manager
    musescore-evolution # MuseScore 3.7 evolution (fork of musescore 3.6.2 with various fixes)
    # TODO: add this
    # audiveris
  ];
}
