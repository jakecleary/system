{ lib, ... }:
{
  # ~/.ssh/config is generated. This repo is public, so private/work hosts go in
  # ~/.ssh/config.local (unmanaged, included last so generated blocks still apply).
  programs.ssh = {
    enable = true;
    enableDefaultConfig = false;
    includes = lib.mkAfter [ "~/.ssh/config.local" ];
  };
}
