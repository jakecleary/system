{ config, pkgs, ... }:
{
  # T3 Code: the `t3` CLI/server, plus the desktop app. Its Antigravity
  # provider needs `node` on the daemon's PATH. Its Codex provider gates newer
  # models on recent `codex` releases, so that comes from upstream too.
  home.packages = [
    (pkgs.callPackage ../../pkgs/t3code.nix { })
    (pkgs.callPackage ../../pkgs/t3code-app.nix { })
    (pkgs.callPackage ../../pkgs/codex.nix { })
    pkgs.nodejs
  ];

  # Workload machine (8 cores / 16 GB): give the container VM more room.
  services.colima.profiles.default.settings = {
    cpu = 6;
    memory = 10;
    disk = 300;
  };

  # The mini's own on-disk key (also its GitHub auth key), so unattended work
  # (Rex panes, Claude) can sign without an agent or prompt.
  vcs.sshSigningKey = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";
}
