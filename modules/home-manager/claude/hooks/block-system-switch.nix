# Block switching/activating NixOS or home-manager configs and updating the system or flake inputs.
{
  lib,
  pkgs,
  ...
}: {
  matcher = "Bash";
  hooks = [
    {
      type = "command";
      command = lib.getExe (pkgs.writeShellApplication {
        name = "claude-block-system-switch";
        runtimeInputs = [pkgs.jq pkgs.gnugrep];
        text = ''
          cmd=$(jq -r '.tool_input.command // ""')
          if grep -qE '\b(nixos|darwin)-rebuild\b[^;&|]*\b(switch|boot|test)\b|\b(home-manager|nix-on-droid)\b[^;&|]*\bswitch\b|\bnh\s+(os|home|darwin)\s+(switch|boot|test)\b|switch-to-configuration|(^|[^-[:alnum:]])rebuild\b|install\.sh|\bnix\s+flake\s+(update|lock\s+--update)|nix-channel\s+--update|\bnix-env\s+(-u|--upgrade)|\bnix\s+profile\s+upgrade' <<<"$cmd"; then
            echo "Blocked by hook: Claude may never switch/activate a system or home-manager config, or update the system. Ask the user to run it." >&2
            exit 2
          fi
        '';
      });
    }
  ];
}
