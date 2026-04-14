# discord-update-patch

Automatically fixes the **"Discord needs to update"** blocker on Arch Linux.

Discord installed via the AUR sometimes lags behind the latest release. When it does, Discord refuses to open until you manually edit `build_info.json` to bump the version number. So that's why this script automates that as it runs in the background, checks the Discord update API, and patches the file for you before you ever open the app.

---

## How it works

1. Reads the current version from `/opt/discord/resources/build_info.json`
2. Fetches the latest version from Discord's update API
3. If the local version is behind, bumps it by 1 (e.g. `0.0.131 → 0.0.132`)
4. If already up to date, does nothing

A systemd timer runs it 30 seconds after boot and every 6 hours after that.

---

## Requirements

- Arch Linux (or any systemd-based distro with Discord installed to `/opt/discord`)
- `jq` and `curl`

```bash
sudo pacman -S jq curl
```

---

## Install

```bash
# 1. Copy the script to your PATH
sudo cp discord-update-patch.sh /usr/local/bin/
sudo chmod +x /usr/local/bin/discord-update-patch.sh

# 2. Install the systemd units
sudo cp discord-patch.service discord-patch.timer /etc/systemd/system/

# 3. Enable and start the timer
sudo systemctl daemon-reload
sudo systemctl enable --now discord-patch.timer

# 4. Run it once immediately to confirm it works
sudo systemctl start discord-patch.service
```

---

## Verify it ran

```bash
# Check exit status
systemctl status discord-patch.service

# View logs
journalctl -t discord-patch

# Check timer schedule (last run + next run)
systemctl status discord-patch.timer
```

---

## Customization

### Different Discord variant (Canary / PTB)

Edit the top of `discord-update-patch.sh`:

```bash
# Canary
BUILD_INFO="/opt/discord-canary/resources/build_info.json"
API_URL="https://discord.com/api/updates/canary?platform=linux"

# PTB
BUILD_INFO="/opt/discord-ptb/resources/build_info.json"
API_URL="https://discord.com/api/updates/ptb?platform=linux"
```

### Change how often the timer runs

Edit `discord-patch.timer` and change `OnUnitActiveSec`:

```ini
OnUnitActiveSec=1h   # every hour
OnUnitActiveSec=24h  # once a day
```

Then reload:

```bash
sudo systemctl daemon-reload
```

---

## Uninstall

```bash
sudo systemctl disable --now discord-patch.timer
sudo rm /etc/systemd/system/discord-patch.{service,timer}
sudo rm /usr/local/bin/discord-update-patch.sh
sudo systemctl daemon-reload
```
