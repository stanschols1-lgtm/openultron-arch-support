# Ultron Rust Installer (Experimental)

This folder contains an experimental Rust-based installer for Ultron on Arch Linux / CachyOS.

## Status

This is an **experimental** version. It is a work-in-progress and **not** the primary installation method.
For production use, use the bash `install.sh` at the repository root.

## Building

```bash
cd rust
cargo build
./target/debug/ultron-installer --yes --skip-official --mode=B
```

## Features

- [x] System package installation via pacman
- [x] KDE Plasma desktop integration
- [x] Background service (systemd) mode
- [x] AppImage mode
- [ ] Full parity with bash install.sh
- [ ] CI testing
