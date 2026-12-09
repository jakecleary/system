{ pkgs, nixpkgs-unstable, nixpkgsConfig, ... }:
let
  unstable = import nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config = nixpkgsConfig;
  };
in
{
  programs.gh = {
    enable = true;
    settings = {
      git_protocol = "ssh";
      prefer_editor_prompt = "disabled";
      prompt = "enabled";
      version = 1;
    };
  };

  programs.mise = {
    enable = true;
    package = unstable.mise;
  };

  programs.claude-code = {
    enable = true;
    package = unstable.claude-code;
    # Global instructions, written to ~/.claude/CLAUDE.md.
    context = ../../../dotfiles/CLAUDE.md;
    settings = {
      permissions = {
        allow = [
          "Bash(git status)"
          "Bash(git diff*)"
          "Bash(git log*)"
          "Bash(jj status)"
          "Bash(jj log*)"
          "Bash(jj diff*)"
          "Bash(jj show*)"
          "Bash(jj evolog*)"
          "Bash(jj obslog*)"
          "Read"
          "Grep"
          "Glob"
          "WebSearch"
          "WebFetch"
        ];
        ask = [
          "Bash(sudo*)"
        ];
        deny = [
          "Bash(sudo rm*)"
        ];
      };
    };
  };
}
