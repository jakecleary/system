{ config, lib, pkgs, ... }:
let
  # Bitwarden desktop's SSH agent (non-App-Store build).
  bitwardenAgent = "${config.home.homeDirectory}/.bitwarden-ssh-agent.sock";
in
{
  home.packages = [
    (pkgs.callPackage ../../pkgs/rex-app.nix { })
    (pkgs.callPackage ../../pkgs/t3code-app.nix { })
  ];

  # Sign commits with the air key; the private half is served by Bitwarden.
  vcs.sshSigningKey = "${../../keys/jake-air.pub}";

  programs.ssh.settings = {
    # Forward the Bitwarden agent so the mini can use these keys (git push etc.)
    # without storing a private key. `mini` resolves via Tailscale MagicDNS.
    "mini" = {
      ForwardAgent = true;
    };

    # Private keys live in the Bitwarden vault, served by the desktop app's agent
    # (Settings → Enable SSH agent).
    "*" = lib.hm.dag.entryAfter [ "mini" ] {
      IdentityAgent = bitwardenAgent;
    };
  };

  # IdentityAgent only covers ssh itself. Commit signing (ssh-keygen) and agent
  # forwarding go through $SSH_AUTH_SOCK, so point that at Bitwarden too:
  # in shells, and for GUI apps (launchd's environment) at login.
  home.sessionVariables.SSH_AUTH_SOCK = bitwardenAgent;
  launchd.agents.bitwarden-ssh-auth-sock = {
    enable = true;
    config = {
      ProgramArguments = [ "/bin/launchctl" "setenv" "SSH_AUTH_SOCK" bitwardenAgent ];
      RunAtLoad = true;
    };
  };
}
