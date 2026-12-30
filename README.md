# openultron-arch-support

Arch Linux / CachyOS KDE Plasma support files for OpenUltron.

> **Note:** This project is partially vibecoded. It is tested on Arch Linux and CachyOS only. You should not expect a guaranteed install on distros outside of Arch Linux or Arch-based distros.
>
> **Contributing:** Contributions are welcome and appreciated. If you find a bug or want to improve the install process, please open an issue or pull request on GitHub.

## What this repo contains

- `install.sh` — one-shot installer for Arch Linux / CachyOS with KDE Plasma
- `docs/getting-started/arch-kde.md` — full setup guide and troubleshooting table
- `packaging/linux/ultron.desktop` — KDE-compatible desktop entry
- `packaging/arch/PKGBUILD` — AUR package build recipe
- `.github/workflows/test-arch.yml` — CI smoke test on Arch Linux

## Quick start

```bash
git clone https://github.com/stanschols1-lgtm/openultron-arch-support.git
cd openultron-arch-support
bash install.sh
```

The installer will:

1. Clone the original OpenUltron repo (if not already present)
2. Install system packages via pacman
3. Run the official Ultron installer
4. Set up KDE Plasma desktop integration
5. Ask how you want to run Ultron:
   - **B** — Background service (systemd user service, starts on login)
   - **A** — AppImage (portable executable)

## Non-interactive install

```bash
bash install.sh --yes --skip-official
```

This defaults to background service (B) mode. Use `--mode=A` or `--mode=B` to force a mode.

## Files

| Path | Description |
|------|-------------|
| `install.sh` | One-shot installer |
| `docs/getting-started/arch-kde.md` | Setup guide and troubleshooting |
| `packaging/linux/ultron.desktop` | KDE desktop entry |
| `packaging/arch/PKGBUILD` | AUR package recipe |

## Requirements

- Arch Linux or CachyOS (x86_64 or aarch64)
- KDE Plasma desktop (Wayland or X11)
- Internet access
- At least 4 GB RAM (8 GB recommended for local models)

## System packages installed

- `git`, `curl`, `python`, `nodejs`, `npm`
- `portaudio`, `libnotify`, `espeak-ng`
- `libayatana-appindicator` (KDE tray support)
- `xorg-xwayland` (Wayland → X11 for the orb)
- `kde-cli-tools` (autostart integration)
- `python-pip` (fallback for uv)

## KDE Plasma notes

- **Tray icon**: Uses pystray with AppIndicator backend. Install `libayatana-appindicator`.
- **Notifications**: Falls back to `notify-send`. Install `libnotify`.
- **Wayland / X11**: The floating orb (Tk) runs on X11 via XWayland. If the orb is a dark square, ensure `xorg-xwayland` is installed.
- **Autostart**: The installer writes `~/.config/autostart/ultron.desktop` with KDE-specific keys.
- **Voice**: Install `espeak-ng` for offline voice fallback.

## Troubleshooting

| Symptom | Fix |
|---------|-----|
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

## License

Apache-2.0
