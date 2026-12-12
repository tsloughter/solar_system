# Solar Explorer

Open `index.html` in a browser with WebGL 2 enabled. Keep the `assets` directory and scripts alongside it. The viewer runs offline without a server or build step.

| Key | Action |
| --- | --- |
| **D** / **A** | Next / previous destination, wrapping between Neptune and the Sun |
| **Arrow keys** | Rotate or tilt the view; hold to keep moving |
| **Space** | Pause or resume animation. You can still rotate and travel. |
| **F** | Enter or leave full screen |

You can also drag the globe, choose a thumbnail, or use the on-screen buttons.

The tour follows the planets in order from the Sun. Each world is enlarged to fit the screen. Distances, rotation speeds, atmospheric motion, and solar flares are illustrative, not a live simulation.

## Credits

- Sun, planet, cloud, night, ring and Milky Way textures: [Solar System Scope](https://www.solarsystemscope.com/textures/), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). The viewer lights, colors and animates the 2K maps. The 8K Milky Way background was rotated, resized, cropped and color adjusted.
- Solar detail: [NASA/SDO and the AIA science team](https://sdo.gsfc.nasa.gov/data/), AIA 304 angstrom image from 2026-12-12 15:09 UTC, cropped and converted to a grayscale intensity map. `assets/maps.js` packages the image maps as data URLs so browsers can use them in WebGL from a local file.
- Nunito: The Nunito Project Authors, [SIL Open Font License 1.1](assets/OFL.txt).
