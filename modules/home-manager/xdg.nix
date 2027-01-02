{...}: {
  home.preferXdgDirectories = true;
  xdg = {
    enable = true;
    # portal.enable = true;
    # portal.extraPortals = [pkgs.kdePackages.xdg-desktop-portal-kde];
    mime.enable = true;
    mimeApps = {
      enable = true;
      # Merged with the defaultApplications each app's own module declares; apps without a module go here.
      defaultApplications = {
        "image/svg+xml" = "org.kde.gwenview.desktop";
        "x-scheme-handler/bruno" = "bruno.desktop";
        "x-scheme-handler/jetbrains" = "jetbrainsd.desktop";
      };
    };

    # XDG Base directories: https://specifications.freedesktop.org/basedir-spec/latest
  };
}
