# Prompt for consent before creating/deleting/renaming a git branch, pushing, changing remote config, discarding
# uncommitted changes (restore, reset <file>), or writing to GitHub. Destructive variants are blocked by block-dangerous-git.nix.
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
        name = "claude-ask-dangerous-git";
        runtimeInputs = [pkgs.jq pkgs.gnugrep];
        text = ''
          cmd=$(jq -r '.tool_input.command // ""')
          # `git`, then global options (-C dir, -c k=v, --no-pager, --git-dir=x), then the subcommand. Patterns start at
          # the subcommand, so arguments like `git add restore.sh` don't match.
          git='\bgit(\s+-[^-[:space:];&|][^[:space:];&|]*(\s+[^-[:space:];&|]+)?|\s+--[^[:space:];&|]+)*\s+'
          # [^;&|]* keeps a match within one command.
          patterns=(
            "$git"'branch\s+[^-;&|[:space:]]'
            "$git"'branch\b[^;&|]*\s(-[dDmMcCf]|--(delete|move|copy|force))\b'
            "$git"'(checkout|worktree\s+add)\b[^;&|]*\s(-[bB]|--orphan)\b'
            "$git"'switch\b[^;&|]*\s(-[cC]|--create|--force-create|--orphan)\b'
            "$git"'push\b'
            "$git"'remote\s+(add|remove|rm|rename|set-url|set-head|set-branches|prune|update)\b'
            "$git"'config\b[^;&|]*\s(branch|remote)\.'
            "$git"'restore\b'
            "$git"'reset\b'
            '\bgh\s+[a-z-]+\s+(create|merge|close|reopen|delete|edit|comment|review|ready|sync|rename|archive|unarchive|fork|transfer|lock|unlock|pin|unpin|upload|set|remove|add|enable|disable|run|cancel|rerun)\b'
            '\bgh\s+api\b[^;&|]*\s(-X|--method|-f|-F|--field|--raw-field|--input)\b'
          )
          for p in "''${patterns[@]}"; do
            if grep -qE "$p" <<<"$cmd"; then
              jq -n '{hookSpecificOutput: {hookEventName: "PreToolUse", permissionDecision: "ask", permissionDecisionReason: "This changes a git branch, remote or GitHub, or discards uncommitted changes. Claude needs your explicit consent."}}'
              exit 0
            fi
          done
        '';
      });
    }
  ];
}
