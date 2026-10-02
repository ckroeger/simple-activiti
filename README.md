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
- `-q` (optional): quiet mode, suppresses log output (the Wayland warning is still printed to `stderr`)

On Wayland the mode is ignored, see [Linux: Wayland vs. X11](#linux-wayland-vs-x11).

Example:

```sh
java -jar target/simple-activiti-1.0-SNAPSHOT.jar 2
```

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

