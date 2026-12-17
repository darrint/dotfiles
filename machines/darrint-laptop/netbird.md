# NetBird client on darrint-laptop (Omarchy)

Self-hosted management: **https://nb.thompsons.space** (not NetBird Cloud).

## Install

AUR binary package (no Go compile):

```bash
omarchy pkg aur add netbird-bin
# or rebuild: makepkg -f in an AUR checkout of netbird-bin, then
# sudo pacman -U netbird-bin-*-x86_64.pkg.tar.zst
sudo systemctl enable --now netbird@netbird
```

Unit is `netbird@.service`; the instance name `netbird` matches the default socket `unix:///var/run/netbird/netbird.sock`.

## Connect

Do **not** copy `~/.config/netbird/` from backups. Log in fresh:

```bash
netbird up \
  --management-url https://nb.thompsons.space \
  --allow-server-ssh \
  --enable-ssh-local-port-forwarding \
  --enable-ssh-remote-port-forwarding \
  --enable-ssh-sftp \
  --ssh-jwt-cache-ttl 360
```

Same flags as the old NixOS `netbird-up` helper. A setup key from the dashboard can be passed as `--setup-key <key>` if you do not want the browser login.

## SSH

Two different SSH servers:

| Path | Port | Auth |
| --- | --- | --- |
| OpenSSH `sshd` | 22 | keys in `~/.ssh/authorized_keys` |
| NetBird JWT SSH | **22022** | SSO / `netbird ssh` |

`netbird ssh` defaults to port 22. This laptop’s NetBird SSH is on **22022**, so use:

```bash
netbird ssh -p 22022 darrint-laptop
```

Without `-p 22022`, JWT hits OpenSSH and the session can appear to succeed while you never leave the client.

The AUR unit sets `ProtectHome=yes`, which makes NetBird SSH unable to `cd /home/darrint` (`su: cannot change directory`). Override:

```bash
sudo mkdir -p /etc/systemd/system/netbird@netbird.service.d
sudo tee /etc/systemd/system/netbird@netbird.service.d/allow-home.conf >/dev/null <<'EOF'
[Service]
ProtectHome=no
EOF
sudo systemctl daemon-reload
sudo systemctl restart netbird@netbird
```

OpenSSH on 22 (key auth):

```bash
sudo systemctl enable --now sshd
sudo ufw limit 22/tcp comment "omarchy-sshd"
sudo ufw allow from 100.70.0.0/16 to any port 22 proto tcp comment "NetBird SSH"
ssh darrint@darrint-laptop.netbird.selfhosted
```

## Check

```bash
netbird version
systemctl is-active netbird@netbird
systemctl is-active sshd
netbird status
```

## Notes

- Kernel WireGuard is fine on this laptop (WSL needed userspace; this host does not).
- Leftover `~/.config/netbird/` from NixOS is stale; ignore or delete after a successful `netbird up`.
- Credentials stay out of git (1Password / dashboard setup key).
