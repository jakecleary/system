{ config, lib, pkgs, rex, ... }:
let
  rexPkg = config.programs.rex.package;

  # What `rex skill setup --agent claude` would install, generated at build time
  # from the pinned rex so it can't drift (~/.claude is read-only under nix).
  # The skill is a stub that defers to `rex __internal skill`, so its guide
  # always matches the installed CLI.
  rexClaudeSkill = pkgs.runCommand "rex-claude-skill" { } ''
    export HOME=$TMPDIR CLAUDE_CONFIG_DIR=$TMPDIR/claude
    mkdir -p $CLAUDE_CONFIG_DIR
    echo '{}' > $CLAUDE_CONFIG_DIR/settings.json
    ${rexPkg}/bin/rex --autostart=false skill setup --agent claude >/dev/null
    cp -r $CLAUDE_CONFIG_DIR/skills/rex $out
  '';
in
{
  imports = [ rex.homeManagerModules.default ];

  # `rex` CLI + xterm-rex terminfo, from the official flake.
  # Also adds Rex's ssh guard to ~/.ssh/config (via programs.ssh).
  programs.rex.enable = true;

  # Rex's agent integration for Claude Code: the skill, plus the SessionStart
  # hook that tells Claude about its Rex environment (same command
  # `rex skill setup` writes, so `rex skill status` reports it as current).
  programs.claude-code = {
    skills.rex = rexClaudeSkill;
    settings.hooks.SessionStart = [
      {
        hooks = [
          {
            type = "command";
            command = "/bin/sh -c 'rex __internal session-start --agent claude --feature-session-naming=false 2>/dev/null || true'";
            timeout = 5;
          }
        ];
      }
    ];
  };
}
