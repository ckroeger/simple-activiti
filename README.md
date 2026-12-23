<p align="center">
  <img src="https://raw.githubusercontent.com/ckroeger/simple-activiti/main/.github/logo.png" alt="Simple Activiti Logo" width="180"/>
</p>

# Simple Activiti

Simple Activiti is a lightweight, open-source Java application that simulates mouse activity to prevent your computer 
from going idle or triggering screen savers and auto-locks. It offers two operation modes: a simple periodic mouse 
movement and a more natural, human-like random movement within a configurable area.

## Features

- **Simple Mode (1):** Moves the mouse by a small amount at regular intervals.
- **Natural Mode (2):** Moves the mouse in a smooth, random, and human-like pattern within a defined area.
- **Tray Mode:** Runs in the system tray / menu bar; switch movement on/off and choose the mode from the tray menu.
- **Autostart:** Install scripts for Windows, Linux and macOS start Simple Activiti in tray mode at login.
- **User Activity Detection:** Pauses automatic movement if the user moves the mouse, and resumes after a period of inactivity.
- **Configurable:** Easily adjust movement intervals, ranges, and delays via code.
- **Cross-platform:** Runs anywhere Java is supported (Windows, macOS, Linux/X11).
- **Wayland fallback:** On Linux Wayland sessions an idle/sleep inhibitor is used instead of mouse movement (see [Linux: Wayland vs. X11](#linux-wayland-vs-x11)).

## Usage

### Requirements
- Java 8 or higher

### Build

```sh
mvn package
```

### Run

```sh
java -jar target/simple-activiti-*.jar [mode]
```

- `mode` (optional):
  - `1` - Simple mode (default: moves mouse every second)
  - `2` - Natural mode (moves mouse in a random area)
- `--tray` / `-t` (optional): start in [tray mode](#tray-mode)
- `-q` (optional): quiet mode, suppresses log output (the Wayland warning is still printed to `stderr`)

On Wayland the mode is ignored, see [Linux: Wayland vs. X11](#linux-wayland-vs-x11).

Example:

```sh
java -jar target/simple-activiti-1.0-SNAPSHOT.jar 2
```

## Tray Mode

```sh
java -jar target/simple-activiti-*.jar --tray        # natural mode (default)
java -jar target/simple-activiti-*.jar 1 --tray      # simple mode
```

On Windows, use `javaw` instead of `java` to start it without a console window.

Simple Activiti then runs as an icon in the system tray (Windows notification area, macOS menu bar, Linux tray).
Movement is active right after the start. The icon shows the state: **green** = active, **grey** = paused. The tooltip
also shows the state and the current mode.

Right-click the icon to open the menu:

| Menu item | Function |
|---|---|
| Bewegung aktiv | Turns mouse movement on/off |
| Modus 1: Einfach | Simple mode |
| Modus 2: Natuerlich | Natural mode |
| Beenden | Exit Simple Activiti |

Changing the mode while movement is active restarts it in the new mode. Double-clicking the icon also turns movement on/off.

If the desktop has no system tray (e.g. GNOME without the *AppIndicator* extension), a warning is printed and Simple
Activiti falls back to the normal console mode. On Wayland the mode items are disabled because only the
[fallback](#behavior-under-wayland) is used.

## Autostart

Two scripts install Simple Activiti in **tray mode** into the autostart of the current user. No admin/root rights are
needed. Both copy the jar to a stable location (so `mvn clean` does not break the autostart) and look for Java via
`JAVA_HOME` first, then `PATH`. Build the jar first with `mvn package`.

### Windows: `install-autostart.ps1`

```powershell
powershell -ExecutionPolicy Bypass -File install-autostart.ps1              # install, starts at next login
powershell -ExecutionPolicy Bypass -File install-autostart.ps1 -StartNow    # install and start right away
powershell -ExecutionPolicy Bypass -File install-autostart.ps1 -Mode 1      # use simple mode
powershell -ExecutionPolicy Bypass -File install-autostart.ps1 -Uninstall   # remove again
```

| Parameter | Description |
|---|---|
| `-Jar <path>` | Jar to install. Default: newest `target\simple-activiti-*.jar` |
| `-Mode 1\|2` | Mode at startup. Default: `2` |
| `-StartNow` | Start Simple Activiti right after installing |
| `-Uninstall` | Remove the shortcut and the installed jar |

What it does:

- copies the jar to `%LOCALAPPDATA%\simple-activiti\simple-activiti.jar`
- creates the shortcut `Simple Activiti.lnk` in the Startup folder (`shell:startup`), which runs
  `javaw.exe -jar ...\simple-activiti.jar <mode> --tray` without a console window

`-ExecutionPolicy Bypass` is only needed if your system blocks unsigned scripts.

### Linux / macOS: `install-autostart.sh`

```sh
./install-autostart.sh                 # install, starts at next login
./install-autostart.sh --start-now     # install and start right away
./install-autostart.sh --mode 1        # use simple mode
./install-autostart.sh --uninstall     # remove again
```

| Option | Description |
|---|---|
| `--jar <path>` | Jar to install. Default: newest `target/simple-activiti-*.jar` |
| `--mode 1\|2` | Mode at startup. Default: `2` |
| `--start-now` | Start Simple Activiti right after installing |
| `--uninstall` | Remove the autostart entry and the installed jar |

What it does:

| | Linux | macOS |
|---|---|---|
| Installed jar | `~/.local/share/simple-activiti/simple-activiti.jar` | `~/Library/Application Support/simple-activiti/simple-activiti.jar` |
| Autostart entry | `~/.config/autostart/simple-activiti.desktop` (XDG autostart) | `~/Library/LaunchAgents/org.github.ckroeger.simple-activiti.plist` (LaunchAgent) |

To update to a new version, build it and run the install script again (exit the running instance via the tray menu first).

## Linux: Wayland vs. X11

The mouse movement is done with `java.awt.Robot`. This works on Windows, macOS and Linux with an **X11** session.
Under **Wayland** (default on current Ubuntu), Java runs via XWayland and cannot move the global mouse pointer. Wayland
forbids this for security reasons, and `Robot` fails silently: the program runs, but the pointer does not move.

### Behavior under Wayland

Simple Activiti detects a Wayland session at startup (`XDG_SESSION_TYPE` / `WAYLAND_DISPLAY`) and

1. prints a warning to `stderr` (also visible with `-q`),
2. switches to a **fallback**: every 30 seconds it calls

   ```sh
   systemd-inhibit --what=idle:sleep --who=simple-activiti --why=aktiv sleep 60
   ```

   Each lock lasts 60 seconds, so the locks overlap and there is no gap. Locks are released when the program ends.
   No root privileges are required.

Differences compared to X11:

| | X11 / Windows / macOS | Wayland (fallback) |
|---|---|---|
| Mouse pointer moves | yes | **no** |
| Modes `1` / `2` | yes | ignored |
| Prevents screen lock / idle / suspend | yes (via input activity) | yes (via inhibit lock) |
| Keeps "presence" status in Teams, Slack, ... | yes | **no** (they need real input) |
| Requires | Java | Java, `systemd-inhibit` (systemd) |

If `systemd-inhibit` is not available, the program falls back to trying `java.awt.Robot` anyway.

### Alternative: use X11

To get real mouse movement on Ubuntu, log out and select **"Ubuntu on Xorg"** via the gear icon on the login screen.
Check with `echo $XDG_SESSION_TYPE` (should print `x11`). Permanently: set `WaylandEnable=false` in
`/etc/gdm3/custom.conf` and restart GDM.

## Why?

Simple Activiti is useful for:
- Preventing screen savers or auto-locks during long-running tasks
- Keeping remote desktop sessions alive
- Simulating presence for testing or demonstration purposes

## Logo

The logo represents a mouse pointer in motion, symbolizing the application's core functionality: keeping your system active by simulating mouse movement.

<p align="center">
  <img src="https://raw.githubusercontent.com/ckroeger/simple-activiti/main/.github/logo.png" alt="Simple Activiti Logo" width="120"/>
</p>

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.

---

Made with ❤️ by [ckroeger](https://github.com/ckroeger)

