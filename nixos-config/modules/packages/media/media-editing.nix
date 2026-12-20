{ pkgs, ... }:

{
  environment.systemPackages = with pkgs; [
    # Image editing
    gimp-with-plugins # Image editor (gmic, lighting, resynthisizer)
    inkscape # Vector graphics editor
    # inkscape-with-extensions
    # aseprite # Pixel art editor and animator

    # Audio editing
    audacity # Audio editor

    # Video editing
    # davinci-resolve

    # Music
    musescore
    muse-sounds-manager
    musescore-evolution # MuseScore 3.7 evolution (fork of musescore 3.6.2 with various fixes)
    # TODO: add this
    # audiveris
  ];
}
