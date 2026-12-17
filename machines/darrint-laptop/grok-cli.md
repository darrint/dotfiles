# Grok CLI on darrint-laptop

The command `grok` is the unified Grok Build CLI (version starts with `2.`). This is separate from the desktop pacman package `grok-bot`.

Installed 2026-12-08 with xAI’s installer. `grok --version` then reported `2.0.15` on the `unified` channel. The installer writes:

- Binary: `~/.grok/bin/grok` → `agent-host` in `~/.grok/downloads/`
- PATH links: `~/.local/bin/grok`, `~/.local/bin/gork`, `~/.local/bin/agent`
- `~/.grok/config.toml`: `[cli] channel = "unified"` and `installer = "internal"`, plus `[cli.channels.unified]`

Do not commit `~/.grok`. Sign-in and sessions stay there.

## Why mise does not own it

Omarchy’s `/etc/mise/conf.d/omarchy-tools.toml` pins `grok = latest` from `https://x.ai/cli/stable` (the legacy 1.0 line) and auto-updates it. That wrapper is first on `PATH`. A plain `grok update --channel unified` cannot switch a mise install.

`~/.config/mise/config.toml` sets `disable_tools = ["grok"]`. The leftover wrapper then falls through to `~/.local/bin/grok`. Removing that setting puts 1.0.x back in front on the next mise update.

The installer also links `~/.local/bin/cursor-agent` at the unified binary. That link was removed so Omarchy’s mise `cursor-agent` shim stays the `cursor-agent` command. `gork` and `agent` are the unified CLI.

## Restore

After the overlay is copied (so mise’s grok pin is disabled):

```bash
curl -fsSL https://x.ai/cli/unified/install.sh | bash
rm -f ~/.local/bin/cursor-agent
grok --version
```

`grok --version` should start with `2.` and say `[unified]`. Go back with `grok update --legacy-stable`, then drop `disable_tools` so mise can own `grok` again.

Updates: `grok update`. Do not `mise install grok` or `mise use grok@latest`.
