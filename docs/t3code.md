# T3 Code setup

[T3 Code](https://t3.codes) is a GUI for coding agents (Claude Code, Codex, …). It runs the same way as [Rex](rex.md):

- **mini** runs the T3 Code server headless. A launchd daemon starts it at boot as `jake`. It listens on `127.0.0.1:3773` only.
- The mini's **system tailscaled** publishes it at `https://mini.<tailnet>.ts.net` with Tailscale Serve. Unlike Rex, there is no separate tailnet node.
- **air** and **mini** have the desktop app, `T3 Code (Beta).app`. The mini also has the `t3` CLI.
- The **iPhone** uses the T3 Code app from the App Store.

Both packages are built from upstream's signed release files in `pkgs/t3code.nix` and `pkgs/t3code-app.nix`, which are also flake outputs (`nix build .#t3code`). nixpkgs has T3 Code too, but its version lags upstream.

## 1. Prerequisites

The steps in [rex.md](rex.md) are done: MagicDNS and HTTPS certificates are on, and the mini's system node is logged in (`sudo tailscale up`).

The agents run on the mini, using its own CLI logins. Make sure they work there for `jake`:

```bash
claude auth login    # Claude Code
codex login --device-auth   # Codex (ChatGPT); works from a phone
```

`codex` comes from the upstream release packaged in `pkgs/codex.nix` so T3 Code can use newer models. Device-code sign-in has to be turned on first in ChatGPT under **Settings → Security**.

Antigravity (Gemini) runs Google's `agy` CLI, which T3 Code starts with `node`. nixpkgs' `antigravity` is the IDE, which T3 Code doesn't use. On the mini:

- `nodejs` comes from `hosts/mini/home.nix`, so it's on the daemon's PATH.
- `agy` lives in `~/.local/bin`, outside nix, and updates itself. Install it with `curl -fsSL https://antigravity.google/cli/install.sh | bash`. Or use **Settings → Providers → Antigravity → Install**, which puts a T3-managed copy in `~/.t3`.
- **Settings → Providers → Antigravity** sets the sign-in method to **Gemini API key** and holds the key. T3 Code passes the key to `agy` as `GEMINI_API_KEY`. The binary path is set to `~/.local/bin/agy`, because the daemon's PATH doesn't include `~/.local/bin`.

## 2. Mac mini

```bash
sudo darwin-rebuild switch --flake ~/Developer/src/github.com/jakecleary/system
```

This starts the `t3code-server` daemon and runs `tailscale serve --bg --https=443 http://127.0.0.1:3773` during activation. Check both:

```bash
tail -f ~/Library/Logs/t3code-server.log
tailscale serve status
```

## 3. Pair a device

T3 Code doesn't trust tailnet identity on its own. Every device needs a one-time pairing link. On the mini, run:

```bash
t3 auth pairing create --base-url "https://$(tailscale status --json | jq -r '.Self.DNSName | rtrimstr(".")')" --label iphone
```

This prints a `…/pair#token=…` link. Treat it like a password. It expires after 5 minutes, or set `--ttl`. `t3 pair` prints a QR code instead, but that one points at `127.0.0.1`.

- **iPhone:** install T3 Code from the App Store and open the link, or add the environment by URL and code.
- **Air:** open the link in a browser, or in the T3 Code app go to Settings → Environments and add the URL.

Manage devices:

```bash
t3 auth session list
t3 auth session revoke <id>
```

Sessions that go unused for 30 days have to pair again.

## Maintenance

| What | How |
| --- | --- |
| Update | Bump `version`/`hash` in `pkgs/t3code.nix` and `pkgs/t3code-app.nix` (instructions in each file), then rebuild. The in-app and `t3 update` updaters can't write to the nix store. |
| Server logs | `~/Library/Logs/t3code-server.log` on the mini |
| Restart server | `sudo launchctl kickstart -k system/org.nixos.t3code-server` |
| Server state | `~/.t3` (`userdata/` holds settings, threads and auth) |
| Unpublish | `sudo tailscale serve --https=443 off` (and remove the activation script) |

### Caveats

- The server runs as a boot-time daemon, as Rex does, so it has no access to the GUI login session. If an agent can't read its Keychain login, sign it in again from a Rex pane on the mini.
- Telemetry is off: the daemon sets `DO_NOT_TRACK=1`, and the package defaults `T3CODE_TELEMETRY_ENABLED=false`. Leave **Settings → Sharing & access → Publish agent activity** off too, or thread titles are sent to T3's relay.
- A paired device gets terminal and agent control as `jake`. Use `--scope` on `auth pairing create` to grant less.
