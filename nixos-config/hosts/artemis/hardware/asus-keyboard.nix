{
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

