# KDE Plasma user settings. System-level Plasma setup lives in modules/nixos/desktop-environments/plasma.nix
# Run `nix run github:nix-community/plasma-manager -- rc2nix` to dump current KDE settings as nix.
# Declaring panels makes plasma-manager regenerate plasma-org.kde.plasma.desktop-appletsrc, resetting desktop widgets & icon positions.
{inputs, ...}: {
  imports = [inputs.plasma-manager.homeModules.plasma-manager];

  home.file.".face.icon".source = ../../.assets/profile.png; # profile picture, read by kickoff & lock screen

  programs.plasma = {
    enable = true;

    workspace = {
      lookAndFeel = "org.kde.breezedark.desktop";
      # builtins.path gives the image its own store path that the generation depends on; a bare flake path points into the flake source, which gets GC'd
      wallpaper = builtins.path {
        path = ../../.assets/wallpapers/nix.png;
        name = "nix-wallpaper.png";
      };
    };

    krunner.position = "center";
    kscreenlocker = {
      lockOnResume = true;
      timeout = 15; #               minutes
      passwordRequiredDelay = 30; # seconds
    };
    spectacle.shortcuts = {
      launch = ["Print"]; # default included Meta+Shift+S, moved below
      captureRectangularRegion = ["Meta+Shift+S"];
    };
    fonts.fixedWidth = {
      family = "JetBrainsMono Nerd Font";
      pointSize = 10;
    };

    kwin = {
      edgeBarrier = 0;
      cornerBarrier = true;
    };
    # No plasma-manager option for screen edge actions. Only top-left has a default (overview); 9 = no edge
    configFile.kwinrc.Effect-overview.BorderActivate = 9;

    # IDs are hex, from /proc/bus/input/devices. Each touchpad also exposes a "Mouse" device.
    # input.touchpads = [
    #   {
    #     name = "VEN_27C6:00 27C6:0D45 Touchpad";
    #     vendorId = "27c6";
    #     productId = "0d45";
    #     naturalScroll = true;
    #   }
    #   {
    #     name = "ASUE1307:00 04F3:3279 Touchpad";
    #     vendorId = "04f3";
    #     productId = "3279";
    #     naturalScroll = true;
    #   }
    # ];
    # input.mice = [
    #   {
    #     name = "VEN_27C6:00 27C6:0D45 Mouse";
    #     vendorId = "27c6";
    #     productId = "0d45";
    #     naturalScroll = true;
    #   }
    #   {
    #     name = "ASUE1307:00 04F3:3279 Mouse";
    #     vendorId = "04f3";
    #     productId = "3279";
    #     naturalScroll = true;
    #   }
    # ];

    panels = [
      {
        location = "bottom";
        height = 40;
        floating = true;
        opacity = "translucent";
        hiding = "none";
        widgets = [
          {
            kickoff = {
              icon = "nix-snowflake";
              compactDisplayStyle = true;
              popupHeight = 800; # pixels; no "max" option, Plasma clamps the popup to the screen
              settings.General.systemFavorites = "suspend\\,hibernate\\,reboot\\,shutdown";
            };
          }
          {
            iconTasks = {
              launchers = ["applications:firefox-devedition.desktop"];
              behavior.wheel.switchBetweenTasks = false;
            };
          }
          "org.kde.plasma.marginsseparator"
          {
            systemTray = {
              icons = {
                spacing = "small";
                scaleToFit = true;
              };
              items.hidden = [
                "org.kde.plasma.clipboard"
                "org.kde.plasma.devicenotifier"
                "org.kde.plasma.brightness"
                "org.kde.plasma.mediacontroller"
                "org.kde.kdeconnect"
                "org.kde.merkuro.contact.applet"
              ];
              items.configs."org.kde.plasma.weather".config.Units = {
                pressureUnit = 5010;
                speedUnit = 9001;
                temperatureUnit = 6001;
                visibilityUnit = 2007;
              };
            };
          }
          {
            name = "org.kde.plasma.colorpicker";
            extraConfig = ''
              (widget) => { widget.globalShortcut = "Ctrl+Alt+I"; }
            '';
          }
          {
            digitalClock = {
              date.format = "isoDate";
              font = {
                family = "Noto Sans";
                weight = 400;
              };
            };
          }
          "org.kde.plasma.minimizeall"
        ];
      }
    ];
  };
}
