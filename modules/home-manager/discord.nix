{config, ...}: {
  programs.discord.enable = true;
  # Discord rewrites this file at runtime, replacing the symlink
  home.file."${config.xdg.configHome}/discord/settings.json".force = true;
}
