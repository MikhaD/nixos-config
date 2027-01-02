{
  config,
  lib,
  pkgs,
  ...
}: let
  cfg = config.programs.firefox;
  esc = lib.escapeShellArg;
  # Opens links in the profile that is already running; shows Firefox's profile picker when none or several are.
  # shortcut: "running" means the profile's lock file names a live PID, which a reused PID after a crash can fool.
  openInProfile = pkgs.writeShellApplication {
    name = "firefox-profile-open";
    text = ''
      dir=${esc cfg.configPath}
      firefox=(${lib.getExe cfg.finalPackage} --name firefox-devedition)
      running=()
      ${lib.concatStrings (lib.mapAttrsToList (_: p: ''
          pid=$(readlink "$dir"/${esc p.path}/lock) && kill -0 "''${pid##*+}" 2>/dev/null && running+=(${esc p.name})
        '')
        cfg.profiles)}
      if [ "''${#running[@]}" -eq 1 ]; then
        exec "''${firefox[@]}" -P "''${running[0]}" "$@"
      fi
      exec "''${firefox[@]}" --ProfileManager "$@"
    '';
  };
in {
  programs.firefox = {
    enable = true;
    package = pkgs.firefox-devedition; # Use firefox dev edition
    configPath = "${config.xdg.configHome}/mozilla/firefox";
    # List of policies: https://mozilla.github.io/policy-templates/
    policies = {
      AutofillAddressEnabled = false;
      AutofillCreditCardEnabled = false;
      DefaultDownloadDirectory = "\${HOME}/Desktop";
      DisableFirefoxStudies = true;
      DisableFormHistory = true; # Disable saving information on web forms and the search bar.
      DisablePocket = true;
      DisableTelemetry = true;
      # might prevent dns sink from working
      # DNSOverHTTPS = {
      #   Enabled = true;
      # };
      DontCheckDefaultBrowser = true;
      EnableTrackingProtection = {
        Value = true;
        # Locked = true;
        Cryptomining = true;
        Fingerprinting = true;
        # EmailTracking = true;
        SuspectedFingerprinting = true;
      };
      HardwareAcceleration = true;
      HttpsOnlyMode = "enabled";
      OfferToSaveLogins = false;
      PasswordManagerEnabled = false;
      PromptForDownloadLocation = true;
      # SearchEngines = {
      #   Default = "DuckDuckGo";
      #   PreventInstalls = true; # Force me to add search engines declaratively
      #   Add = [
      #     {};
      #   ];
      # };
      SkipTermsOfUse = true;
    };
    # Old-style profiles (about:profiles / firefox -P), each in a folder named after it.
    profiles = let
      shared = {
        settings = {
          "browser.theme.native-theme" = true; # about:addons "Use Linux system theme"
          "browser.compactmode.show" = true; # Firefox hides the compact option unless this is set
          "browser.uidensity" = 1; # 1 = compact
          "browser.toolbars.bookmarks.visibility" = "always"; # always | newtab | never
          # Toolbar layout, copied from about:config
          # Add-on buttons are named <add-on id>-browser-action; ones not installed in a profile are ignored.
          "browser.uiCustomization.state" = builtins.toJSON {
            placements = {
              widget-overflow-fixed-list = [];
              unified-extensions-area = [
                "tubemod_extension_com-browser-action"
                "sponsorblocker_ajay_app-browser-action"
                "_a4c4eda4-fb84-4a84-b4a1-f7c1cbf2a1ad_-browser-action"
                "_crw-extension-firefox-browser-action"
                "tab-session-manager_sienori-browser-action"
                "cookieautodelete_kennydo_com-browser-action"
                "jid1-kkzogwgsw3ao4q_jetpack-browser-action"
                "addon_darkreader_org-browser-action"
              ];
              nav-bar = [
                "sidebar-button"
                "back-button"
                "forward-button"
                "stop-reload-button"
                "privatebrowsing-button"
                "vertical-spacer"
                "urlbar-container"
                "downloads-button"
                "fxa-toolbar-menu-button"
                "unified-extensions-button"
                "reset-pbm-toolbar-button"
                "ublock0_raymondhill_net-browser-action"
                "support_lastpass_com-browser-action"
                "_60e27487-c779-464c-8698-ad481b718d5f_-browser-action"
              ];
              toolbar-menubar = ["menubar-items"];
              TabsToolbar = [
                "tabbrowser-tabs"
                "new-tab-button"
                "customizableui-special-spring3"
                "alltabs-button"
                "smartwindow-group-tabs-button"
                "ai-window-toggle"
              ];
              vertical-tabs = [];
              PersonalToolbar = [
                "personal-bookmarks"
                "developer-button"
                "preferences-button"
              ];
            };
            seen = [
              "developer-button"
              "profiler-button"
              "screenshot-button"
              "reset-pbm-toolbar-button"
              "smartwindow-group-tabs-button"
              "ai-window-toggle"
              "_a4c4eda4-fb84-4a84-b4a1-f7c1cbf2a1ad_-browser-action"
              "sponsorblocker_ajay_app-browser-action"
              "support_lastpass_com-browser-action"
              "_crw-extension-firefox-browser-action"
              "tab-session-manager_sienori-browser-action"
              "ublock0_raymondhill_net-browser-action"
              "cookieautodelete_kennydo_com-browser-action"
              "jid1-kkzogwgsw3ao4q_jetpack-browser-action"
              "tubemod_extension_com-browser-action"
              "addon_darkreader_org-browser-action"
              "_60e27487-c779-464c-8698-ad481b718d5f_-browser-action"
            ];
            dirtyAreaCache = ["nav-bar" "vertical-tabs" "PersonalToolbar" "toolbar-menubar" "TabsToolbar" "unified-extensions-area"];
            currentVersion = 28;
            newElementCount = 7;
          };
        };
        search = {
          force = true; # Firefox replaces the search config symlink otherwise; settings made in Firefox are lost on switch
          default = "ddg";
          engines = {
            home-manager = {
              name = "Home Manager";
              urls = [{template = "https://home-manager-options.extranix.com/?query={searchTerms}";}];
              icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
              definedAliases = ["@hm"];
            };
            nix-packages = {
              name = "Nix Packages";
              urls = [{template = "https://search.nixos.org/packages?channel=unstable&query={searchTerms}";}];
              icon = "${pkgs.nixos-icons}/share/icons/hicolor/scalable/apps/nix-snowflake.svg";
              definedAliases = ["@nix"];
            };
            npm = {
              name = "npm";
              urls = [{template = "https://www.npmjs.com/search?q={searchTerms}";}];
              definedAliases = ["@npm"];
            };
            google.metaData.alias = "@gg"; # built-in engines take only one alias
            bing.metaData.hidden = true;
            perplexity.metaData.hidden = true;
          };
        };
        # home-manager turns on toolkit.legacyUserProfileCustomizations.stylesheets for this.
        userChrome = ''
          .tabbrowser-tab {
            padding: 0 !important;
          }
          .tab-background {
            border-radius: 5px 5px 0 0 !important;
            margin-block: 0 !important;
          }
        '';
      };
    in {
      # id 0 is the default profile. Developer Edition only starts from a profile with this exact name,
      # otherwise it tries to create one and fails because profiles.ini is read-only.
      Personal =
        shared
        // {
          id = 0;
          name = "dev-edition-default";
        };
      Work = shared // {id = 1;};
    };
  };

  # Same desktop id as the package's entry, so this one replaces it, including for links already set to open in it.
  xdg.desktopEntries.firefox-devedition = {
    name = "Firefox Developer Edition";
    genericName = "Web Browser";
    exec = "${lib.getExe openInProfile} %U";
    icon = "firefox-devedition";
    categories = ["Network" "WebBrowser"];
    mimeType = ["text/html" "text/xml" "application/xhtml+xml" "x-scheme-handler/http" "x-scheme-handler/https"];
    settings.StartupWMClass = "firefox-devedition";
  };
  xdg.mimeApps.defaultApplications = lib.genAttrs [
    "text/html"
    "application/xhtml+xml"
    "application/x-extension-htm"
    "application/x-extension-html"
    "application/x-extension-shtml"
    "application/x-extension-xht"
    "application/x-extension-xhtml"
    "x-scheme-handler/http"
    "x-scheme-handler/https"
    "x-scheme-handler/chrome"
  ] (_: "firefox-devedition.desktop");
}
