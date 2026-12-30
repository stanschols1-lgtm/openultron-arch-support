#!/usr/bin/env bash
# Start Ultron on Linux (Arch / CachyOS / KDE Plasma and others).
# Run from the repo folder:  ./Start Ultron.sh
set -euo pipefail
cd "$(dirname "$0")"

if [[ ! -x ".venv/bin/python" ]]; then
  echo "[X] Ultron isn't installed in this folder yet: the .venv folder is missing."
  echo
  echo "    Install it with uv (https://docs.astral.sh/uv/), in this folder:"
  echo "      uv sync --extra desktop --extra voice --extra ultron-desktop --extra browser"
  echo "      cd frontend && npm install && cd .."
  echo
  exit 1
fi

# KDE Plasma on Wayland: Tk needs XWayland. Force the X11 backend for the orb.
if [[ "${XDG_SESSION_TYPE:-}" == "wayland" ]]; then
  export GDK_BACKEND=x11
fi

exec .venv/bin/python -m ultron.launcher "$@"
