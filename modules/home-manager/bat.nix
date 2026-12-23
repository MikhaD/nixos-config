{
  lib,
  pkgs,
  ...
}: {
  programs.bat = {
    enable = true;
    config = {
      # Each settings is equivalent to one of bat's cli flags. See `bat --help` for all options
      theme = "Visual Studio Dark+";
      tabs = "2";
      # `--mouse --wheel-lines=3` enables mouse support in less (which bat uses as a pager), so you can scroll with the
      # mouse in things like man and bat while in tmux, which would usually intercept scroll events
      # -r enables raw control characters, which is needed for Nerd Fonts to work properly
      # -F causes less to automatically exit if the content fits on one screen, making it behave like cat in that case
      pager = "less -r -F --mouse --wheel-lines=3";
    };
    themes."Visual Studio Dark+" = {
      src = pkgs.fetchFromGitHub {
        owner = "vidann1";
        repo = "visual-studio-dark-plus";
        rev = "01ee1e8e0dc578f3b4e8c0dbb6aa0279b4a26a40";
        sha256 = "1psxdmm58sjkcg72gnqym4dwhf4ci9hxfb5k1vx7hsjiz6lm1pg6";
        meta.license = lib.licenses.unfree;
      };
      file = "Visual Studio Dark+.tmTheme";
    };
  };
}
