{ config, lib, pkgs, nixpkgs-unstable, nixpkgsConfig, ... }:
let
  unstable = import nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config = nixpkgsConfig;
  };

  # Proton Pass CLI's SSH agent socket, under the per-user temp dir
  # (`getconf DARWIN_USER_TEMP_DIR`); the name is a suffix of that.
  protonPassSocket = "proton-pass-agent";
in
{
  home.packages = [
    (pkgs.callPackage ../../pkgs/rex-app.nix { })
    (pkgs.callPackage ../../pkgs/t3code-app.nix { })
  ];

  # Sign commits with the air key; the private half is served by Proton Pass.
  vcs.sshSigningKey = "${../../keys/jake-air.pub}";

  # Private keys live in the Proton Pass vault, served by `pass-cli ssh-agent`
  # (run as a launchd agent). One-off: `pass-cli login`.
  # Also sets SSH_AUTH_SOCK in bash/zsh/fish; ssh, commit signing (ssh-keygen)
  # and agent forwarding all go through that.
  services.proton-pass-agent = {
    enable = true;
    # Stable lags well behind (2.0 vs 2.8).
    package = unstable.proton-pass-cli;
    socket = protonPassSocket;
  };

  programs.ssh.settings = {
    # Forward the agent so the mini can use these keys (git push etc.)
    # without storing a private key. `mini` resolves via Tailscale MagicDNS.
    "mini" = {
      ForwardAgent = true;
    };
  };

  # Shells get SSH_AUTH_SOCK from the module above; GUI apps (Sublime Merge,
  # VS Code, ...) take launchd's environment, so set it there at login too.
  launchd.agents.proton-pass-ssh-auth-sock = {
    enable = true;
    config = {
      ProgramArguments = [
        "/bin/sh"
        "-c"
        ''/bin/launchctl setenv SSH_AUTH_SOCK "$(/usr/bin/getconf DARWIN_USER_TEMP_DIR)/${protonPassSocket}"''
      ];
      RunAtLoad = true;
    };
  };
}
