{ pkgs, ... }:
{
  home.packages = [ (pkgs.callPackage ../../pkgs/rex-app.nix { }) ];
}
