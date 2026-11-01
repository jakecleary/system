{ ... }:
{
  # Tailscale GUI app (menu bar + network extension).
  homebrew.casks = [ "tailscale-app" ];

  # Rex.app lives in the read-only nix store, so Sparkle can't self-update it.
  # Bump pkgs/rex-app.nix instead.
  system.defaults.CustomUserPreferences."com.superlogical.rex" = {
    SUEnableAutomaticChecks = false;
    SUAutomaticallyUpdate = false;
  };
}
