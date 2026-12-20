{ lib, ... }:
{
  # ~/.ssh/config is generated. This repo is public, so private/work hosts go in
  # ~/.ssh/config.local (unmanaged, included last so generated blocks still apply).
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    includes = lib.mkAfter [ "~/.ssh/config.local" ];

    # Hosts every machine needs (public names only). Keys come from the agent:
    # Proton Pass on the air, forwarded to the mini (`rex forward ssh-agent`).
    settings = {
      # planopticon.uk's server (deploys, `mise live-db`).
      "planopticon" = {
        HostName = "planopticon.uk";
        User = "deploy";
      };
    };
  };
}
