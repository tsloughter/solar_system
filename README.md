# Solar Explorer

## Linux downloads

Download either x86-64 package from a GitHub release. Both include the game, engine, and offline assets.

**Tarball** (no installation):

```sh
tar -xzf solar-explorer-linux-x86_64.tar.gz
./solar-explorer/solar-explorer
```

**Flatpak** (uses the Freedesktop 25.08 runtime from Flathub):

```sh
flatpak install --user ./solar-explorer-linux-x86_64.flatpak
flatpak run org.solarexplorer.SolarExplorer
```

## Running from source

Run `./play.sh` from this directory. It uses Godot 4 (installed natively or via Flatpak) and imports the local assets on first launch. Alternatively, open `project.godot` in Godot 4.7 and press **F5**. No network connection or Blender installation is needed to play.

On Wayland desktops, `play.sh` gives the Godot Flatpak access to the active Wayland socket for that launch only, so it can run without XWayland.

The original browser version is preserved on `web-viewer`. With a clean working tree, run `git switch web-viewer` and open `index.html`. Run `git switch main` to return to the Godot version.

An offline voice introduces the Sun at startup and says each world's name and a short fact when you arrive. Flying away stops the voice. If you queue another flight, the voice waits until you reach the final stop.

| Key | Action |
| --- | --- |
| **D** / **A** | Fly to the next / previous world, wrapping between Neptune and the Sun |
| **Arrow keys** | Orbit the current world. Hold to keep moving. |
| **R** | Hear the current world's introduction again |
| **Space** | Pause or resume the rotating worlds and animated surfaces. Flights still work. |
| **F** | Enter or leave full screen |

You can also drag to orbit, choose a thumbnail for a direct flight, or use the on-screen buttons. During a flight, additional A/D taps select a follow-on destination without interrupting the current flight.

The Sun, planets, rings and asteroid belt share a 3D scene. The camera arcs past the departure world and approaches the next one, passing through the asteroid belt between Mars and Jupiter. Positions, distances, radii, rotation speeds, atmospheric motion and solar flares are illustrative, not a live simulation.

## Editing

`art/solar.blend` contains the models and layout. Export it as `assets/solar.glb` after edits, retaining object names, hierarchy and transforms. `art/build.py` regenerates **both** files from scratch, overwriting edits. To run it with Blender 5.2:

```sh
flatpak run org.blender.Blender --background --factory-startup --python-exit-code 1 --python "$PWD/art/build.py"
flatpak run org.godotengine.Godot --headless --path "$PWD" --import
```

`./play.sh --headless --script res://tests/flight.gd --max-fps 60 --quit-after 600` exercises camera paths, queued travel, and narration.

## Publishing

Publish a GitHub release or prerelease from a tag containing `.github/workflows/release.yml`. The workflow builds the tagged commit, saves both packages as Actions artifacts, and attaches them to the release. Drafts and tag pushes alone do not trigger it.

To build locally on x86-64 Linux, run `bash packaging/linux.sh` with Godot 4.7.2 (`godot` on `PATH`), its Linux release template, Flatpak, and curl installed. The script downloads Godot's license notices and writes both packages to `dist/`.

## Credits

- Sun, planet, cloud, night, ring and Milky Way textures: [Solar System Scope](https://www.solarsystemscope.com/textures/), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The viewer lights, colors and animates the 2K maps. The 8K Milky Way panorama was resized and color adjusted. Navigation thumbnails were rendered with the original viewer.
- Solar detail: [NASA/SDO and the AIA science team](https://sdo.gsfc.nasa.gov/data/), AIA 304 angstrom image from 2026-12-12 15:09 UTC, cropped and converted to a grayscale intensity map.
- Nunito: The Nunito Project Authors, [SIL Open Font License 1.1](assets/OFL.txt).
- English narration: generated locally with [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) using the `af_heart` voice. Only the finished recordings are needed for playback.
