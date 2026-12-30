#!/usr/bin/env bash
# install.sh — One-shot installer for Ultron on Arch Linux / CachyOS (KDE Plasma).
# Clones the original OpenUltron repo if needed, installs system deps, then runs the official installer.
# Then sets up KDE desktop integration.
#
# Usage:
#   bash scripts/install/install.sh [--yes] [--skip-official]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"
OPENULTRON_REPO="${HOME}/.openjarvis/OpenUltron"

# Forward flags to install-arch.sh
ARGS=()
for arg in "$@"; do
  ARGS+=("$arg")
done

echo "=== Ultron one-shot installer (Arch / CachyOS KDE) ==="

# Clone/repo ensure + system packages + official installer
bash "$SCRIPT_DIR/install-arch.sh" "${ARGS[@]}"

# 2. KDE desktop integration
bash "$SCRIPT_DIR/install-kde.sh"

echo ""
echo "=== All done! Run ./Start Ultron.sh from $OPENULTRON_REPO to launch. ==="
