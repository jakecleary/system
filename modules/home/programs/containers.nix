{ config, pkgs, lib, ... }:
let
  cfg = config.services.colima;
in
{
  # Docker CLI (client only on macOS; bundles the compose + buildx plugins).
  home.packages = [ pkgs.docker ];

  # Colima: Docker engine in a Lima VM, started at login by a launchd agent.
  #   colima status / colima ssh / colima stop
  # Changing settings needs a VM restart: `colima restart` (disk can only grow).
  services.colima = {
    enable = true;
    profiles.default = {
      isActive = true;
      isService = true;
      setDockerHost = true;
      settings = {
        cpu = lib.mkDefault 4;
        memory = lib.mkDefault 8; # GiB
        disk = lib.mkDefault 100; # GiB
        arch = "host";
        runtime = "docker";
        # Apple Virtualization.framework, with Rosetta for amd64 images
        vmType = "vz";
        rosetta = true;
        mountType = "virtiofs";
        mountInotify = true;
        autoActivate = true;
      };
    };
  };

  # home-manager's agent PATH only has nix packages, but colima detects Rosetta
  # with `pgrep oahd` (/usr/bin). Without it colima silently falls back to QEMU
  # for amd64. Same PATH as the module, plus the macOS system dirs.
  launchd.agents.colima-default.config.EnvironmentVariables.PATH = lib.mkForce (
    lib.makeBinPath [
      cfg.package
      cfg.perlPackage
      cfg.dockerPackage
      cfg.sshPackage
      cfg.coreutilsPackage
      cfg.curlPackage
      cfg.bashPackage
      cfg.kubectlPackage
      pkgs.darwin.DarwinTools
    ]
    + ":/usr/bin:/bin:/usr/sbin:/sbin"
  );
}
