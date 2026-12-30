# Ultron on Arch Linux / CachyOS (KDE Plasma)

This guide covers installing and running Ultron on Arch Linux and CachyOS with the KDE Plasma desktop.

## Prerequisites

- Arch Linux or CachyOS (x86_64 or aarch64)
- KDE Plasma desktop (Wayland or X11)
- Internet access
- At least 4 GB RAM (8 GB recommended for local models)

## One-shot install

Run the Arch-specific installer, then the official Ultron installer:

```bash
# 1. Install system dependencies (pacman)
bash scripts/install/install-arch.sh

# 2. (Optional) Install KDE desktop integration (menu icon, autostart)
bash scripts/install/install-kde.sh
```

Or, if you already have the dependencies, run the official installer directly:

```bash
curl -fsSL https://raw.githubusercontent.com/codeWithNitish01/OpenUltron/main/scripts/install/install.sh | bash
```

## System packages (manual)

If you prefer to install packages yourself:

```bash
sudo pacman -S --noconfirm \
  git curl python nodejs npm \
  portaudio libnotify espeak-ng \
  libayatana-appindicator \
  xorg-xwayland kde-cli-tools
```

Then install `uv`:

```bash
pip install --break-system-packages uv
```

## Running Ultron

From the repo folder:

```bash
./Start Ultron.sh
```

Or, after installing via the official installer:

```bash
ultron
```

## KDE Plasma notes

- **Tray icon**: Ultron uses pystray with the AppIndicator backend. On KDE Plasma this shows in the system tray as a StatusNotifierItem. Install `libayatana-appindicator` for best results.
- **Notifications**: On Linux, Ultron falls back to `notify-send` (works in KDE Plasma). Install `libnotify`.
- **Wayland / X11**: The floating orb (Tk) runs on X11. On a Wayland session it uses XWayland automatically. If the orb appears as a dark square, ensure XWayland is running (`xorg-xwayland` package).
- **Autostart**: The installer writes `~/.config/autostart/ultron.desktop` with KDE-specific keys (`X-KDE-autostart-after=panel`).
- **Voice**: Install `espeak-ng` for the offline voice fallback.

## Troubleshooting

| Symptom | Fix |
|---|---|
| Tray icon missing in KDE | Install `libayatana-appindicator` and restart Plasma. |
| Orb is a dark square | Ensure `xorg-xwayland` is installed; log out and back in on X11. |
| `notify-send` not found | Install `libnotify`. |
| PortAudio error | Install `portaudio`; check `~/.openjarvis/desktop.log`. |
| Node.js not found | Install `nodejs` and `npm` from pacman. |

## Uninstall

```bash
ultron-uninstall
```

Or remove `~/.openjarvis` manually.
