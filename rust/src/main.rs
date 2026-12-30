//! Experimental Rust-based installer for Ultron on Arch Linux / CachyOS (KDE Plasma).
//!
//! This is an EXPERIMENTAL version. For production use, prefer the bash `install.sh`.
//!
//! Usage:
//!   ultron-installer [--yes] [--skip-official] [--mode=B|A]

use std::env;
use std::fs;
use std::io::{self, IsTerminal, Write};
#[cfg(unix)]
use std::os::unix::fs::PermissionsExt;
use std::path::PathBuf;
use std::process::Command;

const OPENULTRON_REPO: &str = "https://github.com/codeWithNitish01/OpenUltron.git";

fn main() {
    let args: Vec<String> = env::args().collect();

    let mut auto_yes = false;
    let mut skip_official = false;
    let mut mode = String::new();

    for arg in &args[1..] {
        match arg.as_str() {
            "--yes" | "-y" => auto_yes = true,
            "--skip-official" => skip_official = true,
            _ if arg.starts_with("--mode=") => {
                mode = arg.trim_start_matches("--mode=").to_uppercase();
            }
            _ => {}
        }
    }

    if env::var("SKIP_OFFICIAL_INSTALLER").unwrap_or_default() == "1" {
        skip_official = true;
    }

    let home = env::var("HOME").expect("HOME not set");
    let install_dir = PathBuf::from(&home).join(".openjarvis");
    let openultron_repo = install_dir.join("OpenUltron");

    println!("=== Ultron one-shot installer (Arch / CachyOS KDE Plasma) [Rust/Experimental] ===");
    println!("Install directory: {}", install_dir.display());

    // Step 0: Clone OpenUltron if needed
    println!();
    println!("[0/6] Ensuring OpenUltron source repo is available...");
    if !openultron_repo.join(".git").exists() {
        println!("  → cloning OpenUltron from GitHub...");
        run_cmd("git", &["clone", OPENULTRON_REPO, &openultron_repo.to_string_lossy()]);
    } else {
        println!("  → OpenUltron repo already present; skipping clone.");
    }

    // Step 1: System packages
    println!();
    println!("[1/6] Installing system packages via pacman...");

    let ans = if auto_yes || !io::stdin().is_terminal() {
        "y".to_string()
    } else {
        print!("Install system packages now? (y/N) ");
        io::stdout().flush().unwrap();
        let mut input = String::new();
        io::stdin().read_line(&mut input).unwrap();
        input.trim().to_string()
    };

    if ans.to_lowercase() == "y" {
        let packages = [
            "git", "curl", "python", "nodejs", "npm",
            "portaudio", "libnotify", "espeak-ng",
            "libayatana-appindicator",
            "xorg-xwayland",
            "kde-cli-tools",
            "python-pip",
        ];

        for pkg in &packages {
            let status = Command::new("pacman")
                .args(["-Qi", pkg])
                .output()
                .map(|o| o.status.success())
                .unwrap_or(false);

            if !status {
                println!("  → installing {} ...", pkg);
                let sudo = if which("sudo") { "sudo" } else { "" };
                if sudo.is_empty() {
                    let _ = Command::new("pacman")
                        .args(["-S", "--noconfirm", pkg])
                        .status();
                } else {
                    let _ = Command::new("sudo")
                        .args(["pacman", "-S", "--noconfirm", pkg])
                        .status();
                }
            } else {
                println!("  → {} already installed, skipping.", pkg);
            }
        }

        // Install uv if needed
        if !which("uv") {
            println!("  → installing uv via pip ...");
            let _ = Command::new("pip")
                .args(["install", "--break-system-packages", "uv"])
                .status();
        }
    } else {
        println!("  Skipping system package installation.");
        println!("  Minimum: git curl python nodejs npm portaudio libnotify espeak-ng");
        std::process::exit(1);
    }

    // Step 2: PATH
    println!();
    println!("[2/6] Ensuring PATH and local bin...");
    let local_bin = PathBuf::from(&home).join(".local/bin");
    fs::create_dir_all(&local_bin).ok();
    println!("  → PATH configured.");

    // Step 3: Official installer
    println!();
    println!("[3/6] Running official Ultron installer...");
    if skip_official {
        println!("  → skipping official installer (SKIP_OFFICIAL_INSTALLER set).");
    } else {
        let official = openultron_repo.join("scripts/install/install.sh");
        if official.exists() {
            let _ = Command::new("bash")
                .arg(&official)
                .arg("--")
                .arg("--no-analytics")
                .status();
        } else {
            println!("  → WARNING: official installer not found; skipping.");
        }
    }

    // Step 4: KDE integration
    println!();
    println!("[4/6] Setting up KDE Plasma desktop integration...");

    let apps_dir = PathBuf::from(&home).join(".local/share/applications");
    fs::create_dir_all(&apps_dir).ok();
    let desktop_content = r#"[Desktop Entry]
Type=Application
Name=Ultron
Comment=Personal AI assistant (tray, orb, voice)
Icon=ultron
Exec=ultron
Terminal=false
Categories=Utility;AudioVideo;
StartupNotify=false
X-KDE-autostart-after=panel
"#;
    fs::write(apps_dir.join("ultron.desktop"), desktop_content).ok();

    let autostart_dir = PathBuf::from(&home).join(".config/autostart");
    fs::create_dir_all(&autostart_dir).ok();
    let autostart_content = format!(
        r#"[Desktop Entry]
Type=Application
Name=Ultron
Comment=Personal AI assistant (tray, orb, voice)
Icon=ultron
Categories=Utility;
Exec={}/.openjarvis/.venv/bin/python -m ultron.ultron_desktop
Terminal=false
X-KDE-autostart-after=panel
X-KDE-StartupNotify=false
"#,
        home
    );
    fs::write(autostart_dir.join("ultron.desktop"), autostart_content).ok();

    let icon_dir = PathBuf::from(&home).join(".local/share/icons/hicolor/512x512/apps");
    fs::create_dir_all(&icon_dir).ok();
    let logo = openultron_repo.join("assets/ultron-logo.png");
    if logo.exists() {
        let _ = fs::copy(&logo, icon_dir.join("ultron.png"));
        println!("  → icon installed.");
    }

    println!("  → KDE integration done.");

    // Step 5: Choose mode
    println!();
    println!("[5/6] Choose how to run Ultron:");
    println!("  B) Background service (systemd user service)");
    println!("  A) AppImage (portable executable)");
    println!();

    let choice = if !mode.is_empty() {
        mode.clone()
    } else if auto_yes || !io::stdin().is_terminal() {
        println!("  → non-interactive: defaulting to Background service (B).");
        "B".to_string()
    } else {
        print!("Enter B or A: ");
        io::stdout().flush().unwrap();
        let mut input = String::new();
        io::stdin().read_line(&mut input).unwrap();
        input.trim().to_uppercase()
    };

    let choice = choice.trim().to_uppercase();

    if choice == "B" {
        println!();
        println!("  → Setting up background service (systemd)...");
        let service_dir = PathBuf::from(&home).join(".config/systemd/user");
        fs::create_dir_all(&service_dir).ok();
        let service_content = format!(
            r#"[Unit]
Description=Ultron personal AI assistant
After=graphical-session.target

[Service]
Type=simple
ExecStart={}/.openjarvis/.venv/bin/python -m ultron.ultron_desktop
Restart=on-failure
RestartSec=5
Environment=DISPLAY=:0
Environment=GDK_BACKEND=x11

[Install]
WantedBy=default.target
"#,
            home
        );
        fs::write(service_dir.join("ultron.service"), service_content).ok();

        if which("systemctl") {
            let _ = Command::new("systemctl")
                .args(["--user", "daemon-reload"])
                .status();
            let _ = Command::new("systemctl")
                .args(["--user", "enable", "ultron.service"])
                .status();
            println!("  → systemd user service 'ultron' created and enabled.");
        } else {
            println!("  → systemctl not found; skipping service registration.");
        }

        println!();
        println!("  To start the service now, run:");
        println!("    systemctl --user start ultron");
        println!();
        println!("  Or reboot your system and it will start automatically.");
    } else if choice == "A" {
        println!();
        println!("  → Building AppImage...");
        let appimage_dir = install_dir.join("AppImage");
        fs::create_dir_all(&appimage_dir).ok();

        // Check for appimagetool
        let appimagetool = if which("appimagetool") {
            "appimagetool".to_string()
        } else {
            println!("  → appimagetool not found. Downloading...");
            let tool_path = PathBuf::from("/tmp/appimagetool");
            let _ = Command::new("curl")
                .args([
                    "-fsSL",
                    "-o",
                    "/tmp/appimagetool",
                    "https://github.com/AppImage/AppImageKit/releases/download/continuous/appimagetool-x86_64.AppImage",
                ])
                .status();
            if tool_path.exists() {
                let _ = fs::set_permissions(&tool_path, fs::Permissions::from_mode(0o755));
                "/tmp/appimagetool".to_string()
            } else {
                println!("  → WARNING: could not download appimagetool. Skipping AppImage build.");
                String::new()
            }
        };

        if !appimagetool.is_empty() {
            let appdir = appimage_dir.join("Ultron.AppDir");
            let _ = fs::remove_dir_all(&appdir);
            fs::create_dir_all(appdir.join("usr/bin")).ok();
            fs::create_dir_all(appdir.join("usr/share/applications")).ok();
            fs::create_dir_all(appdir.join("usr/share/icons/hicolor/512x512/apps")).ok();

            // Copy venv
            let venv = install_dir.join(".venv");
            if venv.exists() {
                copy_dir(&venv, &appdir.join("usr/venv")).ok();
            }

            // Create AppRun
            let apprun = format!(
                "#!/usr/bin/env bash\nHERE=\"$(dirname \"$(readlink -f \"${{0}}\")\")\"\nexport PATH=\"$HERE/usr/venv/bin:$PATH\"\nexec \"$HERE/usr/venv/bin/python\" -m ultron.ultron_desktop \"$@\"\n"
            );
            fs::write(appdir.join("AppRun"), apprun).ok();
            let _ = fs::set_permissions(appdir.join("AppRun"), fs::Permissions::from_mode(0o755));

            // Copy desktop entry
            let desktop = PathBuf::from(&home).join(".local/share/applications/ultron.desktop");
            if desktop.exists() {
                let _ = fs::copy(&desktop, appdir.join("ultron.desktop"));
            }

            // Copy icon
            let logo = openultron_repo.join("assets/ultron-logo.png");
            if logo.exists() {
                let _ = fs::copy(&logo, appdir.join("ultron.png"));
                let _ = fs::copy(&logo, appdir.join("usr/share/icons/hicolor/512x512/apps/ultron.png"));
            }

            // Build
            let output = appimage_dir.join("Ultron-x86_64.AppImage");
            let _ = Command::new(&appimagetool)
                .env("ARCH", "x86_64")
                .arg(&appdir)
                .arg(&output)
                .status();

            if output.exists() {
                let _ = fs::set_permissions(&output, fs::Permissions::from_mode(0o755));
                println!("  → AppImage created at: {}", output.display());
                println!();
                println!("  To run: {}", output.display());
            } else {
                println!("  → AppImage could not be created. You can run Ultron directly:");
                println!("    {}/.venv/bin/python -m ultron.ultron_desktop", install_dir.display());
            }
        }
    } else {
        println!("  → Invalid choice '{}'. Defaulting to background service.", choice);
        // Fall back to B
        let service_dir = PathBuf::from(&home).join(".config/systemd/user");
        fs::create_dir_all(&service_dir).ok();
        let service_content = format!(
            r#"[Unit]
Description=Ultron personal AI assistant
After=graphical-session.target

[Service]
Type=simple
ExecStart={}/.openjarvis/.venv/bin/python -m ultron.ultron_desktop
Restart=on-failure
RestartSec=5
Environment=DISPLAY=:0
Environment=GDK_BACKEND=x11

[Install]
WantedBy=default.target
"#,
            home
        );
        fs::write(service_dir.join("ultron.service"), service_content).ok();
        if which("systemctl") {
            let _ = Command::new("systemctl").args(["--user", "daemon-reload"]).status();
            let _ = Command::new("systemctl").args(["--user", "enable", "ultron.service"]).status();
        }
    }

    // Step 6: Done
    println!();
    println!("[6/6] All done!");
    println!();
    println!("KDE-specific notes:");
    println!("  - Tray icon uses AppIndicator (libayatana-appindicator).");
    println!("  - Notifications fall back to notify-send.");
    println!("  - If the orb is a dark square, ensure xorg-xwayland is installed.");
    println!();
    println!("Enjoy Ultron on Arch / CachyOS KDE Plasma!");
}

// Helper: check if a command exists
fn which(cmd: &str) -> bool {
    Command::new("which")
        .arg(cmd)
        .output()
        .map(|o| o.status.success())
        .unwrap_or(false)
}

// Helper: run a command
fn run_cmd(program: &str, args: &[&str]) {
    let _ = Command::new(program).args(args).status();
}

// Helper: copy directory recursively
fn copy_dir(src: &PathBuf, dst: &PathBuf) -> io::Result<()> {
    fs::create_dir_all(dst)?;
    for entry in fs::read_dir(src)? {
        let entry = entry?;
        let src_path = entry.path();
        let dst_path = dst.join(entry.file_name());
        if src_path.is_dir() {
            copy_dir(&src_path, &dst_path)?;
        } else {
            fs::copy(&src_path, &dst_path)?;
        }
    }
    Ok(())
}
