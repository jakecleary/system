{ rex, ... }:
{
  imports = [ rex.homeManagerModules.default ];

  # `rex` CLI + xterm-rex terminfo, from the official flake.
  programs.rex = {
    enable = true;
    # ~/.ssh/config is hand-managed (not programs.ssh), so the guard can't be
    # injected. Run `rex terminfo setup` once instead.
    sshGuard = false;
  };
}
