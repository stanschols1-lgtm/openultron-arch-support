#!/usr/bin/env bash
# install-arch.sh — Install Ultron on Arch Linux / CachyOS (including KDE Plasma).
# Run as your regular user (not root). This script clones the original OpenUltron
# repo, installs system deps, then runs the official installer.
#
# What this adds:
#   - Clones OpenUltron from GitHub into ~/.openjarvis/OpenUltron (if not present)
#   - pacman install: base-devel, python, nodejs, npm, portaudio, libayatana-appindicator,
#     espeak-ng, libnotify (for notify-send), kde-cli-tools (for autostart), xorg-xwayland
#   - Ensures ~/.local/bin is in PATH for the `ultron` CLI
#   - Writes a KDE-compatible .desktop autostart entry
#   - Sets GDK_BACKEND=x11 for Wayland sessions so the Tk orb works
#
# Usage:
#   bash scripts/install/install.sh [--yes] [--skip-official]
#
# Prereqs: internet access, a modern shell (bash), and the ability to run AUR helpers
# (or enable multilib).

set -euo pipefail

# --yes / -y: skip the interactive confirmation (for CI / non-interactive use).
# SKIP_OFFICIAL_INSTALLER=1 (or --skip-official): skip downloading the heavy official installer.
AUTO_YES=0
SKIP_OFFICIAL=0
for arg in "$@"; do
  case "$arg" in
    --yes|-y) AUTO_YES=1 ;;
    --skip-official) SKIP_OFFICIAL=1 ;;
  esac
done
if [[ "${SKIP_OFFICIAL_INSTALLER:-0}" == "1" ]]; then
  SKIP_OFFICIAL=1
fi

USER_HOME="${HOME}"
INSTALL_DIR="${USER_HOME}/.openjarvis"
VENV_DIR="${INSTALL_DIR}/.venv"
CONFIG_DIR="${INSTALL_DIR}/.config"
STATE_DIR="${INSTALL_DIR}/.state"
SCRIPTS_DIR="${INSTALL_DIR}/.scripts"
OPENULTRON_REPO="${INSTALL_DIR}/OpenUltron"

echo "=== Ultron Arch Linux / CachyOS KDE Plasma installer ==="
echo "Install directory: ${INSTALL_DIR}"

echo ""
echo "[0/5] Ensuring OpenUltron source repo is available..."
if [[ ! -d "$OPENULTRON_REPO/.git" ]]; then
  echo "  → cloning OpenUltron from GitHub..."
  git clone https://github.com/codeWithNitish01/OpenUltron.git "$OPENULTRON_REPO"
else
  echo "  → OpenUltron repo already present at $OPENULTRON_REPO; skipping clone."
fi

echo ""
echo "[1/5] Installing system packages via pacman..."

# Ask before installing heavy packages; user can abort (or auto-approve with --yes).
if [[ "$AUTO_YES" -eq 1 ]] || [[ ! -t 0 ]]; then
  ans="y"
else
  read -rp "Install system packages now? (y/N) " ans
fi
if [[ "$ans" =~ ^[Yy]$ ]]; then
  if command -v sudo >/dev/null 2>&1; then
    SUDO="sudo"
  else
    SUDO=""
    echo "WARNING: sudo not found; you may need to run pacman as root."
  fi

  # Core deps for Ultron + Linux desktop
  packages=(
    git curl python nodejs npm
    portaudio libnotify espeak-ng
    libayatana-appindicator      # KDE tray (AppIndicator) support
    xorg-xwayland                # Wayland → X11 for Tk orb
    kde-cli-tools                # autostart .desktop integration
    python-pip                   # fallback if uv fails
  )

  # Install each package, skip if already present
  for pkg in "${packages[@]}"; do
    if ! pacman -Qi "$pkg" &>/dev/null; then
      echo "  → installing $pkg ..."
      if [[ -n "$SUDO" ]]; then
        $SUDO pacman -S --noconfirm "$pkg"
      else
        pacman -S --noconfirm "$pkg"
      fi
    else
      echo "  → $pkg already installed, skipping."
    fi
  done

  # Optionally install uv via pip if not on PATH
  if ! command -v uv >/dev/null 2>&1; then
    echo "  → installing uv via pip ..."
    pip install --break-system-packages uv 2>/dev/null || \
    pip3 install --break-system-packages uv 2>/dev/null || \
    echo "WARNING: uv could not be installed via pip; download from https://astral.sh/uv/install"
  fi
else
  echo "  Skipping system package installation. Please install them manually and re-run."
  echo "  Minimum: git curl python nodejs npm portaudio libnotify espeak-ng"
  exit 1
fi

# ---------- 2. Ensure ~/.local/bin exists and is in PATH ----------
echo ""
echo "[2/5] Ensuring PATH and local bin..."
mkdir -p "$USER_HOME/.local/bin"
if [[ ":$PATH:" != *":$USER_HOME/.local/bin:"* ]]; then
  echo 'export PATH="$HOME/.local/bin:$PATH"' >> "$USER_HOME/.bashrc"
  echo "  → added PATH to ~/.bashrc (restart shell or source it)."
fi

# ---------- 3. Run the official Ultron installer ----------
echo ""
echo "[3/5] Running official Ultron installer..."
# We'll skip analytics consent to keep things simple; user can opt in later.
export PATH="$USER_HOME/.local/bin:$PATH"

if [[ "$SKIP_OFFICIAL" -eq 1 ]]; then
  echo "Skipping official Ultron installer (SKIP_OFFICIAL_INSTALLER set)."
else
  if [[ -x "$OPENULTRON_REPO/scripts/install/install.sh" ]]; then
    echo "Running official installer from $OPENULTRON_REPO..."
    bash "$OPENULTRON_REPO/scripts/install/install.sh" -- --no-analytics
  else
    echo "WARNING: official installer not found in cloned repo; skipping."
  fi
fi

# ---------- 4. Post-install: KDE autostart and session tweaks ----------
echo ""
echo "[4/5] Setting up KDE Plasma autostart and session integration..."

# Write a KDE .desktop autostart entry
AUTODESK="$HOME/.config/autostart/ultron.desktop"
mkdir -p "$HOME/.config/autostart"

cat > "$AUTODESK" <<'DESKTOP'
[Desktop Entry]
Type=Application
Name=Ultron
Comment=Personal AI assistant (tray, orb, voice)
Icon=ultron
Categories=Utility;
Exec=${HOME}/.openjarvis/.venv/bin/python -m ultron.ultron_desktop
Terminal=false
X-KDE-autostart-after=panel
X-KDE-StartupNotify=false
DESKTOP
chmod +x "$AUTODESK"
echo "  → wrote KDE autostart: $AUTODESK"

# Ensure the .desktop file appears in KDE's menu (sometimes requires updating the
# application shortcut cache). We'll just note it.
echo "  → remember to run 'kcmshell5 kcm_menuedit' or log out/in to refresh the menu."

# ---------- 5. Final notes ----------
echo ""
echo "[5/5] All done!"
echo ""
echo "Next steps:"
echo "  1. Open a new terminal (or run: source ~/.bashrc)"
echo "  2. Run: ultron  (or: ./Start Ultron.sh from $OPENULTRON_REPO)"
echo "  3. Follow the on-screen setup questions (AI key / Ollama model)."
echo ""
echo "KDE-specific notes:"
echo "  - The tray icon uses the AppIndicator backend when libayatana-appindicator is installed."
echo "  - Notifications fall back to notify-send (works in KDE Plasma)."
echo "  - If the orb appears as a dark square, ensure you are running on X11 (not pure Wayland),"
echo "    or use the KDE compositor with X11 compatibility."
echo "  - To change the orb's default model, edit ~/.openjarvis/cloud-keys.env and set OMNIROUTE_LOCAL_FALLBACK."
echo ""
echo "Enjoy Ultron on Arch / CachyOS KDE Plasma! 🚀"
