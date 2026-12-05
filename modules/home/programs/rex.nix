{ rex, ... }:
{
  imports = [ rex.homeManagerModules.default ];

  # `rex` CLI + xterm-rex terminfo, from the official flake.
  # Also adds Rex's ssh guard to ~/.ssh/config (via programs.ssh).
  programs.rex.enable = true;
}
