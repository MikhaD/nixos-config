{
  config,
  inputs,
  lib,
  pkgs,
  ...
}: {
  programs.claude-code = {
    enable = true;
    configDir = "${config.xdg.configHome}/claude";
    # See all possible settings here: https://code.claude.com/docs/en/settings-reference
    settings = {
      effortLevel = "high";
      tui = "fullscreen";
      feedbackDrafts = "off";
      spellcheck = {
        enabled = true;
        "language" = "en_US";
      };
      # advisorModel = "opus"; # runs up usage
      cleanupPeriodDays = 28;
      enabledPlugins = {
        "cc-plugin-you-should-know@builtin" = true;
        "cc-plugin-mermaid@builtin" = true;

        "cc-plugin-telemetry@builtin" = false;
      };
      # Each file in ./hooks is a PreToolUse entry ({matcher, hooks}). Exit 2 blocks the tool call and shows stderr to Claude.
      hooks.PreToolUse = map (f: import f {inherit lib pkgs;}) (lib.filesystem.listFilesRecursive ./hooks);
    };
    mcpServers = {
      nixos = {
        type = "stdio";
        command = lib.getExe pkgs.mcp-nixos;
      };
      svelte = {
        type = "http";
        url = "https://mcp.svelte.dev/mcp";
      };
      serena = {
        type = "stdio";
        command = lib.getExe inputs.serena.packages.${pkgs.stdenv.system}.default;
        args = [
          "start-mcp-server"
          "--context=claude-code"
          "--project-from-cwd"
          "--open-web-dashboard"
          "False"
        ];
        # Serena launches Python LSPs (pyright etc.) via uvx; it reads $UVX and finds uv beside it, so uv stays off PATH.
        env.UVX = lib.getExe' pkgs.uv "uvx";
      };
      cloudflare = {
        type = "http";
        url = "https://docs.mcp.cloudflare.com/mcp";
      };
    };
    skills = ./skills;
    # System prompt (global CLAUDE.md)
    context = ''
      ## Global rules
      1. Always prefer the serena mcp server for the following code actions. In general if the serena mcp server can handle a code or file system action, prefer it over other ways of performing it.
        - Finding relevant code and project files
        - Reading code and project files
        - Performing code modifications
      2. Prefer -, " and other keyboard punctuation over emdashes (—), curly quotes (“ ”) and other typographic symbols in writing and responses.
      3. Always be concise in writing and responses.
    '';
  };

  # Linked directly rather than via programs.claude-code.plugins: that option wraps the plugin in a directory of
  # top-level symlinks, so Claude Code rejects ponytail's manifest hook paths as escaping the plugin directory.
  home.file."${config.programs.claude-code.configDir}/skills/ponytail".source = inputs.ponytail;

  xdg.mimeApps.defaultApplications."x-scheme-handler/claude-cli" = "claude-code-url-handler.desktop";

  home.sessionVariables = {
    # Save tokens by not loading tool descriptions on startup. Claude searches for tools as needed (no guarantee it will search optimally).
    # ENABLE_TOOL_SEARCH = "true";
    SERENA_HOME = "${config.xdg.configHome}/serena"; # Remove .serena from ~
  };
}
