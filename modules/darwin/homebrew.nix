{ config, ... }:
{
  homebrew = {
    enable = true;
    onActivation.cleanup = "zap";
    # Makes sure nix-darwin.homebrew is aware of all declared taps (otherwise it tries to delete them!)
    taps = builtins.attrNames config.nix-homebrew.taps;
    brews = [];
    # Shared by every host (including the headless mini).
    # Desktop-only apps go in homebrew-personal.nix.
    casks = [
      "bitwarden"
      "docker-desktop"
      "google-chrome"
      "raycast"
    ];
  };
}
