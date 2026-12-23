#!/usr/bin/env sh
# Installs (or removes) Simple Activiti in tray mode in the autostart of the current user.
#
#   Linux: ~/.config/autostart/simple-activiti.desktop (XDG autostart, GNOME/KDE/XFCE/...)
#   macOS: ~/Library/LaunchAgents/org.github.ckroeger.simple-activiti.plist (LaunchAgent)
#
# The jar is copied to a stable location so 'mvn clean' does not break the autostart.
# No root privileges are required.
#
# Usage: ./install-autostart.sh [--jar <path>] [--mode 1|2] [--start-now] [--uninstall]

set -eu

SCRIPT_DIR=$(cd "$(dirname "$0")" && pwd)
JAR=""
MODE=2
START_NOW=0
UNINSTALL=0

usage() {
    sed -n '2,10p' "$0" | sed 's/^# \{0,1\}//'
    exit "${1:-0}"
}

while [ $# -gt 0 ]; do
    case "$1" in
        --jar) [ $# -ge 2 ] || usage 1; JAR=$2; shift 2 ;;
        --mode) [ $# -ge 2 ] || usage 1; MODE=$2; shift 2 ;;
        --start-now) START_NOW=1; shift ;;
        --uninstall) UNINSTALL=1; shift ;;
        -h|--help) usage 0 ;;
        *) echo "Unknown option: $1" >&2; usage 1 ;;
    esac
done

case "$MODE" in
    1|2) ;;
    *) echo "Invalid mode: $MODE (use 1 or 2)" >&2; exit 1 ;;
esac

case "$(uname -s)" in
    Darwin)
        OS=mac
        INSTALL_DIR="$HOME/Library/Application Support/simple-activiti"
        LABEL=org.github.ckroeger.simple-activiti
        ENTRY="$HOME/Library/LaunchAgents/$LABEL.plist"
        ;;
    Linux)
        OS=linux
        INSTALL_DIR="${XDG_DATA_HOME:-$HOME/.local/share}/simple-activiti"
        ENTRY="${XDG_CONFIG_HOME:-$HOME/.config}/autostart/simple-activiti.desktop"
        ;;
    *)
        echo "Unsupported OS: $(uname -s). On Windows use install-autostart.ps1." >&2
        exit 1
        ;;
esac
INSTALLED_JAR="$INSTALL_DIR/simple-activiti.jar"

if [ "$UNINSTALL" -eq 1 ]; then
    if [ "$OS" = mac ] && [ -f "$ENTRY" ]; then
        launchctl unload "$ENTRY" 2>/dev/null || true
    fi
    if [ -f "$ENTRY" ]; then
        rm -f "$ENTRY"
        echo "Removed autostart entry: $ENTRY"
    else
        echo "No autostart entry found: $ENTRY"
    fi
    rm -rf "$INSTALL_DIR"
    echo "Removed $INSTALL_DIR"
    exit 0
fi

# Locate the jar: newest target/simple-activiti-*.jar next to this script
if [ -z "$JAR" ]; then
    JAR=$(ls -t "$SCRIPT_DIR"/target/simple-activiti-*.jar 2>/dev/null | head -n 1 || true)
    if [ -z "$JAR" ]; then
        echo "No jar found in $SCRIPT_DIR/target. Build it with 'mvn package' or pass --jar <path>." >&2
        exit 1
    fi
fi
[ -f "$JAR" ] || { echo "Jar not found: $JAR" >&2; exit 1; }

# Locate java (prefer JAVA_HOME, then PATH)
if [ -n "${JAVA_HOME:-}" ] && [ -x "$JAVA_HOME/bin/java" ]; then
    JAVA="$JAVA_HOME/bin/java"
else
    JAVA=$(command -v java || true)
fi
[ -n "$JAVA" ] || { echo "java not found. Install Java 8+ and set JAVA_HOME or add it to PATH." >&2; exit 1; }

mkdir -p "$INSTALL_DIR" "$(dirname "$ENTRY")"
cp -f "$JAR" "$INSTALLED_JAR"

if [ "$OS" = linux ]; then
    cat > "$ENTRY" <<EOF
[Desktop Entry]
Type=Application
Name=Simple Activiti
Comment=Keeps the computer active (tray mode)
Exec="$JAVA" -jar "$INSTALLED_JAR" $MODE --tray
Terminal=false
X-GNOME-Autostart-enabled=true
EOF
else
    cat > "$ENTRY" <<EOF
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>Label</key>
    <string>$LABEL</string>
    <key>ProgramArguments</key>
    <array>
        <string>$JAVA</string>
        <string>-jar</string>
        <string>$INSTALLED_JAR</string>
        <string>$MODE</string>
        <string>--tray</string>
    </array>
    <key>RunAtLoad</key>
    <true/>
</dict>
</plist>
EOF
fi

echo "Installed jar:    $INSTALLED_JAR"
echo "Autostart entry:  $ENTRY"
echo "Command:          \"$JAVA\" -jar \"$INSTALLED_JAR\" $MODE --tray"

if [ "$START_NOW" -eq 1 ]; then
    if [ "$OS" = mac ]; then
        launchctl load "$ENTRY"
    else
        nohup "$JAVA" -jar "$INSTALLED_JAR" "$MODE" --tray >/dev/null 2>&1 &
    fi
    echo "Simple Activiti started (see the tray icon)."
else
    echo "Simple Activiti will start at the next login (use --start-now to start it right away)."
fi
