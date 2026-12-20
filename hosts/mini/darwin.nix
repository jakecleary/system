{ pkgs, rex, bio, nixpkgs-unstable, nixpkgsConfig, ... }:
let
  unstable = import nixpkgs-unstable {
    system = pkgs.stdenv.hostPlatform.system;
    config = nixpkgsConfig;
  };
  rexPkg = rex.packages.${pkgs.stdenv.hostPlatform.system}.rex;
  t3Pkg = pkgs.callPackage ../../pkgs/t3code.nix { };
  t3Port = 3773;
  home = bio.system.homeDirectory;
  # Shared by the Rex and T3 Code daemons, so agents/shells find our tools.
  daemonPath = "/etc/profiles/per-user/${bio.system.username}/bin:/run/current-system/sw/bin:/nix/var/nix/profiles/default/bin:/opt/homebrew/bin:/usr/local/bin:/usr/bin:/bin:/usr/sbin:/sbin";
in
{
  # Headless server: stay awake, come back after power cuts.
  power.sleep.computer = "never";
  power.restartAfterPowerFailure = true;

  # Keep Remote Login (sshd) on: it's the only way in, including unlocking
  # FileVault over ssh after a reboot.
  services.openssh.enable = true;

  # Logins allowed from these keys (public halves only; private keys stay in
  # Proton Pass). Complements anything already in ~/.ssh/authorized_keys.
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
      PATH = daemonPath;
      TERMINFO_DIRS = "${rexPkg}/share/terminfo:";
    };
    RunAtLoad = true;
    KeepAlive = true;
    StandardOutPath = "${home}/Library/Logs/rex-server.log";
    StandardErrorPath = "${home}/Library/Logs/rex-server.log";
  };

  # T3 Code server, started at boot and running as our user. Unlike Rex it has
  # no embedded tailnet node: it listens on loopback only, and the system
  # tailscaled publishes it at https://mini.<tailnet>.ts.net (below).
  # State lives in ~/.t3, shared with the `t3` CLI (`t3 auth ...`, pairing).
  # (`t3 service install` would make a LaunchAgent, which only runs while logged in.)
  launchd.daemons.t3code-server.serviceConfig = {
    ProgramArguments = [
      "${t3Pkg}/bin/t3" "serve"
      "--host" "127.0.0.1"
      "--port" (toString t3Port)
      "--no-browser"
      home
    ];
    UserName = bio.system.username;
    GroupName = "staff";
    WorkingDirectory = home;
    EnvironmentVariables = {
      HOME = home;
      USER = bio.system.username;
      SHELL = "${pkgs.fish}/bin/fish";
      PATH = daemonPath;
      DO_NOT_TRACK = "1";
    };
    RunAtLoad = true;
    KeepAlive = true;
    StandardOutPath = "${home}/Library/Logs/t3code-server.log";
    StandardErrorPath = "${home}/Library/Logs/t3code-server.log";
  };

  # Publish it on the tailnet over HTTPS (tailscaled keeps this across restarts;
  # re-applied on every switch). Non-fatal: tailscaled may not be logged in yet.
  system.activationScripts.postActivation.text = ''
    echo "publishing T3 Code over Tailscale Serve..."
    ${pkgs.coreutils}/bin/timeout 30 ${unstable.tailscale}/bin/tailscale serve --bg --https=443 http://127.0.0.1:${toString t3Port} >/dev/null \
      || echo "warning: tailscale serve for T3 Code failed; see docs/t3code.md" >&2
  '';
}
