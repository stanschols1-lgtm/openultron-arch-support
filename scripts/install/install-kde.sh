#!/usr/bin/env bash
# install-kde.sh — Install Ultron's KDE Plasma desktop integration.
# Copies the .desktop entry and icon to the standard XDG locations.
# Run after the main Ultron install completes.
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/../.." && pwd)"
DESKTOP_FILE="$ROOT_DIR/packaging/linux/ultron.desktop"
ICON_SRC="$ROOT_DIR/assets/ultron-logo.png"

echo "Installing KDE Plasma desktop integration..."

# 1. Install the .desktop file
mkdir -p "$HOME/.local/share/applications"
cp "$DESKTOP_FILE" "$HOME/.local/share/applications/ultron.desktop"
chmod +x "$HOME/.local/share/applications/ultron.desktop"
echo "  -> .desktop file installed."

# 2. Install the icon (optional; skip if not present)
ICON_DIR="$HOME/.local/share/icons/hicolor/512x512/apps"
mkdir -p "$ICON_DIR"
if [[ -f "$ICON_SRC" ]]; then
  cp "$ICON_SRC" "$ICON_DIR/ultron.png"
  echo "  -> icon installed (512x512)."
else
  echo "  -> icon not found at $ICON_SRC; skipping icon install."
fi

# 3. Refresh desktop database (optional)
if command -v update-desktop-database >/dev/null 2>&1; then
  update-desktop-database "$HOME/.local/share/applications" 2>/dev/null || true
fi

# 4. Refresh icon cache (optional)
if command -v gtk-update-icon-cache >/dev/null 2>&1; then
  gtk-update-icon-cache -f -t "$HOME/.local/share/icons/hicolor" 2>/dev/null || true
fi

echo ""
echo "Done. Ultron should now appear in the KDE application menu under Utilities."
echo "You may need to log out and back in for the icon to refresh."
