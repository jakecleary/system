{ pkgs, rex, bio, nixpkgs-unstable, nixpkgsConfig, ... }:
let
  unstable = import nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config = nixpkgsConfig;
  };
  rexPkg = rex.packages.${pkgs.stdenv.hostPlatform.system}.rex;
  home = bio.system.homeDirectory;
in
{
  # Headless server: stay awake, come back after power cuts.
  power.sleep.computer = "never";
  power.restartAfterPowerFailure = true;

  # Keep Remote Login (sshd) on: it's the only way in, including unlocking
  # FileVault over ssh after a reboot.
  services.openssh.enable = true;

  # Logins allowed from these keys (public halves only; private keys stay in
  # Bitwarden). Complements anything already in ~/.ssh/authorized_keys.
  users.users.${bio.system.username}.openssh.authorizedKeys.keyFiles = [
    ../../keys/jake-air.pub
  ];

  # System tailscaled (open-source daemon, runs before login) for ssh / admin.
  # One-off: `sudo tailscale up --ssh`
  services.tailscale.enable = true;
  # Stable lags on security releases (26.05 had 1.98 / 1.104.5; 1.104.7 fixes a CVE).
  services.tailscale.package = unstable.tailscale;

  # Rex server, started at boot (no login needed) and running as our user.
  # It joins the tailnet as its own embedded node "rex" (https://rex.<tailnet>.ts.net),
  # so clients don't depend on the system tailscaled above.
  # Same socket as a manually started server (~/Library/Application Support/rex/server.sock),
  # so the local `rex` CLI talks to it too.
  launchd.daemons.rex-server.serviceConfig = {
    ProgramArguments = [
      "${rexPkg}/bin/rex" "server" "run"
      "--tailscale"
      "--tailscale-hostname" "rex"
      "--log-max-size" "50MiB"
    ];
    UserName = bio.system.username;
    GroupName = "staff";
    WorkingDirectory = home;
    EnvironmentVariables = {
      HOME = home;
      USER = bio.system.username;
      SHELL = "${pkgs.fish}/bin/fish";
      PATH = "/etc/profiles/per-user/${bio.system.username}/bin:/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin";
      TERMINFO_DIRS = "${rexPkg}/share/terminfo:";
    };
    RunAtLoad = true;
    KeepAlive = true;
    StandardOutPath = "${home}/Library/Logs/rex-server.log";
    StandardErrorPath = "${home}/Library/Logs/rex-server.log";
  };
}
