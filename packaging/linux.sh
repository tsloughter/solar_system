#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."

app_id=org.solarexplorer.SolarExplorer
output="$PWD/dist/solar-explorer-linux-x86_64"
work=$(mktemp -d)
trap 'rm -rf -- "$work"' EXIT
app="$work/solar-explorer"
bundle="$work/flatpak"
mkdir -p dist "$app"

godot --headless --import 2>&1 | tee "$work/import.log"
godot --headless --export-release Linux "$app/solar-explorer" 2>&1 | tee "$work/export.log"
chmod +x "$app/solar-explorer"

# Godot can exit successfully even when a script or resource failed to load.
(
    cd "$app"
    timeout 30 ./solar-explorer --headless --max-fps 60 --quit-after 450 2>&1 | tee "$work/startup.log"
)
if grep 'ERROR:' "$work"/*.log; then
    exit 1
fi

sed -n '/^## Credits/,$ { s|assets/OFL.txt|OFL.txt|; p; }' README.md > "$app/CREDITS.md"
cp assets/OFL.txt "$app/"
for notice in LICENSE COPYRIGHT; do
    curl -fsSL --retry 3 "https://raw.githubusercontent.com/godotengine/godot/4.7.2-stable/$notice.txt" \
        -o "$app/GODOT-$notice.txt"
done
tar -C "$work" -czf "$output.tar.gz" solar-explorer

# The export is already compiled. Stage it directly without installing a build SDK.
install -Dm755 "$app/solar-explorer" "$bundle/files/bin/solar-explorer"
install -Dm644 -t "$bundle/files/share/doc/$app_id" "$app"/*.txt "$app/CREDITS.md"
install -Dm644 packaging/solar-explorer.desktop "$bundle/files/share/applications/$app_id.desktop"
install -Dm644 packaging/solar-explorer.svg "$bundle/files/share/icons/hicolor/scalable/apps/$app_id.svg"
cat > "$bundle/metadata" <<EOF
[Application]
name=$app_id
runtime=org.freedesktop.Platform/x86_64/25.08
sdk=org.freedesktop.Sdk/x86_64/25.08
EOF
flatpak build-finish --no-inherit-permissions --command=solar-explorer \
    --socket=wayland --socket=fallback-x11 --share=ipc --device=dri --socket=pulseaudio "$bundle"
flatpak build-export "$work/repo" "$bundle" stable
flatpak build-bundle --runtime-repo=https://dl.flathub.org/repo/flathub.flatpakrepo \
    "$work/repo" "$output.flatpak" "$app_id" stable
