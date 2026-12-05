{ pkgs, ... }:
{
  home.packages = [ (pkgs.callPackage ../../pkgs/rex-app.nix { }) ];

  programs.ssh.matchBlocks = {
    # Forward the Bitwarden agent so the mini can use these keys (git push etc.)
    # without storing a private key. `mini` resolves via Tailscale MagicDNS.
    "mini" = {
      forwardAgent = true;
    };

    # Private keys live in the Bitwarden vault, served by the desktop app's agent
    # (Settings → Enable SSH agent). Path for the non-App-Store (cask) build.
    "*" = {
      identityAgent = "~/.bitwarden-ssh-agent.sock";
    };
  };
}
