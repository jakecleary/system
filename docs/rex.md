# Rex + Tailscale setup

- **mini** runs the Rex server headless. A launchd daemon starts it at boot as `jake`, and it joins the tailnet as its own node called `rex`.
- **air** runs Rex.app. The app comes from `pkgs/rex-app.nix`, and Tailscale.app comes from the `tailscale-app` cask.
- The **iPhone** uses the Rex and Tailscale apps from the App Store.
- Both Macs get the `rex` CLI and its terminfo from the official flake (`modules/home/programs/rex.nix`).

Clients reach the server at `https://rex.<tailnet>.ts.net`. Nothing listens on the LAN.

## 1. Tailscale admin console (once)

Go to <https://login.tailscale.com/admin/dns>:

1. Enable **MagicDNS**.
2. Under **HTTPS Certificates**, click **Enable HTTPS**. Rex's tailnet node needs this to serve `https://rex.<tailnet>.ts.net`.

Note your tailnet name, shown on the same page (e.g. `tail1234.ts.net`).

## 2. MacBook Air

The host is now selected by hostname (`air`). Before this change the Air was built from `.#mini`.

```bash
sudo darwin-rebuild switch --flake ~/Developer/src/github.com/jakecleary/system
```

Then:

1. Open **Tailscale** from /Applications. Allow the VPN configuration and system extension when macOS asks, then log in.
2. Open **Rex** from `~/Applications/Home Manager Apps`.
3. Run `rex terminfo setup` once. It writes the per-account guard file that the generated `~/.ssh/config` already includes.

## 3. Mac mini

Bootstrap it like any machine in the README (Xcode CLT, Nix, clone this repo). This assumes the mini's user is `jake`, uid 501, as in `bio.nix`.

```bash
sudo darwin-rebuild switch --flake ~/Developer/src/github.com/jakecleary/system#mini
```

Set the mini's LocalHostName to `mini` (System Settings → General → Sharing) and later rebuilds can drop the `#mini`.

### Join the system node to the tailnet (for ssh/admin)

```bash
sudo tailscale up
```

Open the printed URL and log in. For ssh, also turn on System Settings → General → Sharing → **Remote Login**. You can then `ssh jake@mini` from anywhere on the tailnet.

### Sign in the Rex server's own node

The daemon is already running. Its first-run login link is in the log:

```bash
rex server status
```

```bash
tail -f ~/Library/Logs/rex-server.log
```

Open the link and approve it. A machine named **rex** then appears in the admin console.

In the admin console, choose **Disable key expiry** for both `mini` and `rex` so they stay logged in.

By default Rex only admits the node owner, meaning devices logged into the same Tailscale account. Your Air and iPhone qualify.

## 4. iPhone

1. Install **Tailscale** from the App Store and log in with the same account.
2. Install **Rex** (iOS 26+): <https://apps.apple.com/us/app/rex-by-superlogical/id6813649254>
3. Add a host: `https://rex.<tailnet>.ts.net`.

## 5. Connect from the Air

- **App:** Add Remote Host… → `https://rex.<tailnet>.ts.net`
- **CLI:** `rex hosts add mini https://rex.<tailnet>.ts.net`, then `rex -S mini ls`

## Maintenance

| What | How |
| --- | --- |
| Update the server/CLI | `nix flake update rex`, then rebuild |
| Update Rex.app | Bump `version`/`build`/`hash` in `pkgs/rex-app.nix` (instructions in the file). Sparkle auto-update is disabled because the app lives in the nix store. |
| Server logs | `~/Library/Logs/rex-server.log` on the mini |
| Restart server | `sudo launchctl kickstart -k system/org.nixos.rex-server` |

### Caveat

The server runs as a boot-time daemon, not inside your GUI login session. Shells in Rex sessions on the mini therefore have no access to the GUI login session, so things like `pbcopy`, `open`, and Keychain prompts may not work there.

If that becomes a problem, you can switch to `launchd.user.agents` with auto-login. That requires FileVault to be off.
