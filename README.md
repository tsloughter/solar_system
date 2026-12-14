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

## Choosing a tour

The opening screen reads the choices aloud. Press a number to start, or move between pictures with **A/D** or the **arrow keys** and press **Enter**. Each selection and destination has an offline voice recording.

1. **Solar System** starts at the Sun and visits all eight planets.
2. **Galaxy** starts outside the Milky Way. Press **A** to zoom in on our Solar System and watch all eight planets orbit the Sun. Planet sizes, distances and orbital speeds are adjusted for visibility. Visit Proxima Centauri and its planet Proxima b, see the two suns of Kepler-16b, then visit Betelgeuse and the Orion Nebula. Between stops the camera pulls back to show our whole galaxy and a gold circle marks the next destination. The last two stops are in the smaller galaxy alongside it, the Large Magellanic Cloud: the Tarantula Nebula and the massive star R136a1.
3. **Universe** starts with a sky full of small galaxies. Press **A** to zoom in on the Whirlpool. Each flight returns to that wide view before diving into the next galaxy: Sombrero, Cigar, Pinwheel or Cartwheel. Press **Enter** to find three places in each galaxy, one at a time. A square and a line point out the feature while the voice explains it. The fourth press returns to the whole galaxy.

In Galaxy and Universe, pressing **A** at the last stop returns to the opening view. The view stays there until you choose to fly again.

| Key | Action |
| --- | --- |
| **A** / **D** | Galaxy and Universe: fly to the next / previous stop |
| **D** / **A** | Solar System: fly to the next / previous world |
| **Arrow keys** | Orbit or turn a world, or tilt a galaxy or nebula. Hold to keep moving. |
| **Enter** or **E** / **Q** | In Universe, explore the next / previous place in the current galaxy |
| **P** | Compare a rendered galaxy or nebula with its telescope image (an artist's concept for the Milky Way). Press again to return. The square and narration stay on the same feature. |
| **R** | Listen again, including the current landmark or opening instructions |
| **Space** | Pause or resume the rotating worlds and animated surfaces. Flights still work. |
| **F** | Enter or leave full screen |
| **Esc** or **M** | Return to the tour chooser, even during a flight |

You can also drag to look around, choose a thumbnail or dot for a direct flight, or use the on-screen buttons. Flying away stops the voice. Further A/D taps queue a destination without interrupting the current flight. The voice waits until you reach the final stop.

The Sun, planets, rings and asteroid belt share a 3D scene. The camera arcs past the departure world and approaches the next one, passing through the asteroid belt between Mars and Jupiter. Positions, distances, radii, rotation speeds, atmospheric motion and solar flares are illustrative, not a live simulation.

The galaxies and nebulae are rendered from simulated starlight, gas and dust. The overview maps illustrate changes in scale, not measured positions or distances. **P** shows the telescope image without simulated effects, including processed infrared colors for Webb. If you fly away while viewing an image, it fades back into the model as you leave. We can't photograph the Milky Way from outside, so its reference is labeled as an artist's view. Proxima b and Kepler-16b are real discoveries, but we don't have close-up pictures of them. Their appearances and the star models are illustrations.

## Editing

`art/solar.blend` contains the models and layout. Export it as `assets/solar.glb` after edits, retaining object names, hierarchy and transforms. `art/build.py` regenerates **both** files from scratch, overwriting edits. To run it with Blender 5.2:

```sh
flatpak run org.blender.Blender --background --factory-startup --python-exit-code 1 --python "$PWD/art/build.py"
flatpak run org.godotengine.Godot --headless --path "$PWD" --import
```

`./play.sh --headless --script res://tests/flight.gd --max-fps 60 --quit-after 600` exercises camera paths, queued travel, and narration.

`./play.sh --headless --script res://tests/explorer.gd --max-fps 60 --quit-after 600` exercises keyboard tour selection, flights, narration and landmark alignment. `atlas.gd` stores the stops and landmarks; each landmark uses coordinates measured from the top left of the uncropped image.

## Publishing

Publish a GitHub release or prerelease from a tag containing `.github/workflows/release.yml`. The workflow builds the tagged commit, saves both packages as Actions artifacts, and attaches them to the release. Drafts and tag pushes alone do not trigger it.

To build locally on x86-64 Linux, run `bash packaging/linux.sh` with Godot 4.7.2 (`godot` on `PATH`), its Linux release template, Flatpak, and curl installed. The script downloads Godot's license notices and writes both packages to `dist/`.

## Credits

- Sun, planet, cloud, night, ring and Milky Way textures: [Solar System Scope](https://www.solarsystemscope.com/textures/), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The viewer lights, colors and animates the 2K maps. The 8K Milky Way panorama was resized and color adjusted. Navigation thumbnails were rendered with the original viewer.
- Solar detail: [NASA/SDO and the AIA science team](https://sdo.gsfc.nasa.gov/data/), AIA 304 angstrom image from 2026-12-12 15:09 UTC, cropped and converted to a grayscale intensity map.
- Nunito: The Nunito Project Authors, [SIL Open Font License 1.1](assets/OFL.txt).
- English narration: generated locally with [Kokoro-82M](https://huggingface.co/hexgrad/Kokoro-82M) using the `af_heart` voice. Only the finished recordings are needed for playback.

### Galaxy and Universe images and references

Reference images were resized and re-encoded for offline use. The menu previews are renders of Saturn, the Milky Way and the Cartwheel.

- [Milky Way artist's concept](https://science.nasa.gov/photojournal/our-milky-way-gets-a-makeover-artist-concept/): NASA/JPL-Caltech.
- [Proxima Centauri](https://science.nasa.gov/exoplanets/other-stars-other-worlds/our-nearest-celestial-neighbor-an-exotic-3-star-system/), [Proxima b](https://science.nasa.gov/universe/exoplanets/eso-discovers-earth-size-planet-in-habitable-zone-of-nearest-star/) and [Kepler-16b](https://science.nasa.gov/photojournal/where-the-sun-sets-twice-artist-concept/): NASA facts and visual references, including artist's concepts by ESO/M. Kornmesser and NASA/JPL-Caltech.
- [Betelgeuse and Orion](https://science.nasa.gov/universe/stories/quick-reads/discovering-the-universe-through-the-constellation-orion/): NASA. [Orion Nebula (M42)](https://science.nasa.gov/mission/hubble/science/explore-the-night-sky/hubble-messier-catalog/messier-42/): NASA, ESA, M. Robberto (STScI/ESA) and the Hubble Space Telescope Orion Treasury Project Team.
- [R136 in the Tarantula Nebula](https://science.nasa.gov/asset/hubble/star-cluster-r136-2/): NASA, ESA, P. Crowther (University of Sheffield). [R136a1 mass estimates](https://noirlab.edu/public/news/noirlab2220/): NSF's NOIRLab.
- [Whirlpool (M51) and NGC 5195](https://science.nasa.gov/mission/hubble/science/explore-the-night-sky/hubble-messier-catalog/messier-51/): NASA, ESA, S. Beckwith (STScI) and the Hubble Heritage Team (STScI/AURA).
- [Sombrero (M104)](https://science.nasa.gov/mission/hubble/science/explore-the-night-sky/hubble-messier-catalog/messier-104/): NASA and the Hubble Heritage Team (STScI/AURA).
- [Cigar (M82)](https://science.nasa.gov/mission/hubble/science/explore-the-night-sky/hubble-messier-catalog/messier-82/): NASA, ESA and the Hubble Heritage Team (STScI/AURA). Acknowledgment: J. Gallagher (University of Wisconsin), M. Mountain (STScI) and P. Puxley (NSF).
- [Pinwheel (M101)](https://science.nasa.gov/mission/hubble/science/explore-the-night-sky/hubble-messier-catalog/messier-101/): NASA, ESA, K. Kuntz (JHU), F. Bresolin (University of Hawaii), J. Trauger (JPL), J. Mould (NOAO), Y.-H. Chu (University of Illinois, Urbana) and STScI. CFHT image: Canada-France-Hawaii Telescope/J.-C. Cuillandre/Coelum. NOAO image: G. Jacoby, B. Bohannan, M. Hanna/NOAO/AURA/NSF. See also [star formation in M101](https://science.nasa.gov/asset/hubble/hubble-space-telescope-imaging-of-hot-gas-and-star-birth-in-m101/).
- [Cartwheel (NIRCam and MIRI)](https://science.nasa.gov/asset/webb/cartwheel-galaxy-nircam-and-miri-composite-image/): NASA, ESA, CSA, STScI, Webb ERO Production Team. [Rings, spokes and star formation](https://science.nasa.gov/missions/webb/webb-captures-stellar-gymnastics-in-the-cartwheel-galaxy/): NASA/Webb.
