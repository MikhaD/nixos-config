# Block git commits and git actions that destroy work or rewrite history.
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
        name = "claude-block-dangerous-git";
        runtimeInputs = [pkgs.jq pkgs.gnugrep];
        text = ''
          cmd=$(jq -r '.tool_input.command // ""')
          # `git`, then global options (-C dir, -c k=v, --no-pager, --git-dir=x), then the subcommand. Patterns start at
          # the subcommand, so arguments like `git mv x-commit.nix y` or `git log --grep reset` don't match.
          git='\bgit(\s+-[^-[:space:];&|][^[:space:];&|]*(\s+[^-[:space:];&|]+)?|\s+--[^[:space:];&|]+)*\s+'
          # [^;&|]* keeps a match within one command.
          patterns=(
            'commit\b'
            # reset with a mode or a commit (HEAD~1, @{1}, a sha) moves the branch; reset <file> only asks (ask-dangerous-git.nix).
            'reset\b[^;&|]*\s(--(hard|soft|mixed|merge|keep)\b|[^-[:space:];&|]*[~^@]|[0-9a-f]{7,40}(\s|$))'
            'clean\b'
            'rebase\b'
            '(filter-branch|filter-repo)\b'
            'checkout\b[^;&|]*\s(--|\.|-f|--force)(\s|$)'
            'switch\b[^;&|]*\s(-f|--force|--discard-changes)\b'
            'stash\s+(drop|clear)\b'
            'push\b[^;&|]*\s(-f|--force|--force-with-lease|--force-if-includes|--mirror|--delete|-d)\b'
            'push\b[^;&|]*\s[+:][^[:space:]]'
            'branch\b[^;&|]*\s(-D|-f|--force)\b'
            'rm\b[^;&|]*\s(-f|--force)\b'
            'worktree\s+remove\b[^;&|]*\s(-f|--force)\b'
            'reflog\s+(expire|delete)\b'
            'update-ref\b[^;&|]*\s-d\b'
            'gc\b[^;&|]*\s--prune'
            'prune\b'
          )
          for p in "''${patterns[@]}"; do
            if grep -qE "$git$p" <<<"$cmd"; then
              echo "Blocked by hook: Claude may never commit, discard work or rewrite git history (matched: $p). Ask the user to run it." >&2
              exit 2
            fi
          done
        '';
      });
    }
  ];
}
