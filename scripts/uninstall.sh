#!/usr/bin/env bash
set -euo pipefail

UID_NUM="$(id -u)"
PLIST_PATH="$HOME/Library/LaunchAgents/local.ai.context-meter.plist"
TARGET_APP="$HOME/Applications/AIContextMeter.app"

launchctl bootout "gui/$UID_NUM/local.ai.context-meter" >/dev/null 2>&1 || true
rm -f "$PLIST_PATH"
rm -rf "$TARGET_APP"

echo "Uninstalled AIContextMeter.app and removed LaunchAgent."
