#!/bin/sh
set -eu
cd "$(dirname "$0")"

run_godot() {
    if command -v godot4 >/dev/null; then
        godot4 --path "$PWD" "$@"
    elif command -v godot >/dev/null; then
        godot --path "$PWD" "$@"
    elif [ -n "${WAYLAND_DISPLAY:-}" ] && [ -S "${XDG_RUNTIME_DIR:-}/$WAYLAND_DISPLAY" ]; then
        flatpak run --socket=wayland --nosocket=x11 org.godotengine.Godot \
            --display-driver wayland --path "$PWD" "$@"
    else
        flatpak run org.godotengine.Godot --path "$PWD" "$@"
    fi
}

if [ ! -f .godot/uid_cache.bin ] || [ explorer.tscn -nt .godot/uid_cache.bin ]; then
    run_godot --headless --import
fi
run_godot "$@"
