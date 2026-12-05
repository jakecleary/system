{ config, ... }:
{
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
