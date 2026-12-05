{ config, lib, ... }:
let
  # The mini's own key (also its GitHub auth + signing key). The GPG signing key
  # only lives on the air, so commits made here are signed over SSH instead.
  sshSigningKey = "${config.home.homeDirectory}/.ssh/id_ed25519.pub";
in
{
  # Workload machine (8 cores / 16 GB): give the container VM more room.
  services.colima.profiles.default.settings = {
    cpu = 6;
    memory = 10;
    disk = 300;
  };

  programs.git.signing = {
    format = "ssh";
    key = lib.mkForce sshSigningKey;
  };

  programs.jujutsu.settings.signing = {
    backend = lib.mkForce "ssh";
    key = lib.mkForce sshSigningKey;
  };
}
