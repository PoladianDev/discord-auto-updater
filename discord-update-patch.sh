#!/usr/bin/env bash
# discord-update-patch.sh
#
# Patches Discord's build_info.json to stop the "update required" nag on Arch Linux.
# Discord ships via AUR and sometimes lags behind the latest version — this script
# checks the Discord update API and bumps the local version number by 1 if needed.
#
# ── Configuration ─────────────────────────────────────────────────────────────
#
# Path to Discord's build_info.json.
# Change this if you're on a different variant:
#   stable:  /opt/discord/resources/build_info.json
#   canary:  /opt/discord-canary/resources/build_info.json
#   ptb:     /opt/discord-ptb/resources/build_info.json
BUILD_INFO="/opt/discord/resources/build_info.json"

# Discord update API endpoint.
# Change "stable" to "canary" or "ptb" if you're on a different release channel.
API_URL="https://discord.com/api/updates/stable?platform=linux"

# Tag used in logs (visible via: journalctl -t discord-patch)
LOG_TAG="discord-patch"

# ── Script ────────────────────────────────────────────────────────────────────

set -euo pipefail

log() { echo "[$LOG_TAG] $*"; logger -t "$LOG_TAG" "$*" 2>/dev/null || true; }
die() { log "ERROR: $*"; exit 1; }

[[ -f "$BUILD_INFO" ]] || die "build_info.json not found at $BUILD_INFO"
command -v jq   &>/dev/null || die "jq is required (sudo pacman -S jq)"
command -v curl &>/dev/null || die "curl is required"

# Read local version from build_info.json
LOCAL=$(jq -r '.version' "$BUILD_INFO") || die "Failed to read local version"
[[ -n "$LOCAL" ]] || die "Version field is empty"

# Fetch latest version from Discord's update API
LATEST=$(curl -fsSL "$API_URL" | jq -r '.name') \
    || die "Failed to fetch version from Discord API"
[[ -n "$LATEST" ]] || die "Got empty version from API"

log "Local: $LOCAL | Latest: $LATEST"

# Nothing to do if already matching
if [[ "$LOCAL" == "$LATEST" ]]; then
    log "Already up to date. Nothing to do."
    exit 0
fi

# Bump the local patch version by 1 (e.g. 0.0.131 → 0.0.132)
IFS='.' read -r MAJOR MINOR PATCH <<< "$LOCAL"
NEW_VERSION="${MAJOR}.${MINOR}.$((PATCH + 1))"

# Write the new version back to build_info.json
jq --arg ver "$NEW_VERSION" '.version = $ver' "$BUILD_INFO" > /tmp/discord_build_info.json \
    && cp /tmp/discord_build_info.json "$BUILD_INFO" \
    && rm /tmp/discord_build_info.json \
    || die "Failed to write patched build_info.json"

log "Patched: $LOCAL → $NEW_VERSION"
