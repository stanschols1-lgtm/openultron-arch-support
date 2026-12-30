#!/usr/bin/env bash
# install.sh — One-shot installer for Ultron on Arch Linux / CachyOS (KDE Plasma).
# Runs install-arch.sh (system deps + official installer) then install-kde.sh (desktop integration).
#
# Usage:
#   bash scripts/install/install.sh [--yes] [--skip-official]
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "$0")" && pwd)"

# Forward flags to install-arch.sh
ARGS=()
for arg in "$@"; do
  ARGS+=("$arg")
done

echo "=== Ultron one-shot installer (Arch / CachyOS KDE) ==="

# 1. System packages + official installer
bash "$SCRIPT_DIR/install-arch.sh" "${ARGS[@]}"

# 2. KDE desktop integration
bash "$SCRIPT_DIR/install-kde.sh"

echo ""
echo "=== All done! Run ./Start Ultron.sh to launch. ==="
