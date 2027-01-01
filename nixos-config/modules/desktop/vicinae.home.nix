{ inputs, pkgs, ... }:

{
  imports = [ inputs.vicinae.homeManagerModules.default ];

  programs.vicinae = {
    enable = true;
    systemd = {
      enable = true;
      autoStart = true;
      environment = {
        USE_LAYER_SHELL = 1;
      };
    };
    settings = {
      close_on_focus_loss = true;
      consider_preedit = false;
      pop_to_root_on_close = true;
      tray = {
        enabled = false;
      };
      updates = {
        show_notice = false;
      };
      font = {
        rendering = "qt";
        normal = {
          family = "Noto Sans";
        };
      };
      theme = {
        dark = {
          icon_theme = "Papirus-Dark";
        };
      };
      telemetry = {
        system_info = false;
      };
      favorites = [ ];
      providers = {
        "@knoopx/store.vicinae.github" = {
          preferences = {
            numberOfResults = "50";
            defaultIssueFilter = "my";
            defaultRepositoryFilter = "my";
          };
        };
        "@knoopx/store.vicinae.nix" = {
          preferences = {
            searchUrl = "https://search.nixos.org/backend/latest-48-nixos-unstable/_search";
            homeManagerOptionsUrl = "https://home-manager-options.extranix.com/data/options-master.json";
          };
        };
        "@marcjulian/store.raycast.obsidian" = {
          preferences = {
            vaultPath = "/home/nathan/Obsidian-Vaults";
            configFileName = ".obsidian";
          };
          entrypoints = {
            dailyNoteAppendCommand = {
              enabled = false;
            };
            dailyNoteCommand = {
              enabled = false;
            };
            randomNoteCommand = {
              enabled = false;
            };
          };
        };
        "browser-extension" = {
          enabled = false;
        };
        applications = {
          preferences = {
            defaultAction = "launch";
            launchPrefix = "";
            paths = [ ];
          };
          entrypoints = {
            foot-server = {
              enabled = false;
            };
            footclient = {
              enabled = false;
            };
          };
        };
        clipboard = {
          enabled = false;
          preferences = {
            monitoring = true;
            ignorePasswords = true;
            preserveTagged = true;
            ignoredApps = [ ];
            evictionThreshold = "604800";
            eraseOnStartup = false;
            imageTaggingModel = "none";
          };
        };
        core = {
          entrypoints = {
            report-bug = {
              enabled = false;
            };
            sponsor = {
              enabled = false;
            };
          };
        };
        developer = {
          enabled = false;
          entrypoints = {
            create = {
              enabled = true;
            };
          };
        };
        files = {
          preferences.autoIndexing = false;
        };
        "manage-shortcuts" = {
          enabled = false;
        };
        notes = {
          enabled = false;
          entrypoints = {
            create = {
              enabled = true;
            };
            search = {
              enabled = true;
            };
          };
        };
        snippets = {
          enabled = false;
          preferences = {
            enabled = true;
            undo = true;
            layout = "";
            prePasteDelay = "0";
            keyDelay = "2";
          };
        };
        system = {
          enabled = false;
        };
        theme = {
          enabled = false;
        };
        wm = {
          enabled = false;
        };
      };
      extensions = with inputs.vicinae-extensions.packages.${pkgs.stdenv.hostPlatform.system}; [
        github
        nix
        # zed-recents # Not working
        # TODO: Add Raycast Obsidian
      ];
    };
  };

  home.packages = [
    pkgs.sqlite # For zed-recents
  ];
}
