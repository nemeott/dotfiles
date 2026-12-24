# Artemis: ROG Zephyrus G14 GA402XV (ASUS)
{
  # xkb model for the ASUS laptop keyboard
  services.xserver.xkb = {
    model = "asus_laptop";
    layout = "us";
    variant = "";
  };

  services.keyd = {
    enable = true;

    keyboards.internal = {
      ids = [
        "0b05:19b6"
      ];

      settings = {
        main = {
          capslock = "leftmeta";
        };
      };
    };
  };
}

