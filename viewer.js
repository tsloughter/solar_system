const bodies = [
  {
    name: "Sun", fact: "Our very own star!", map: "sun",
    tilt: .1, pitch: .05, start: 0, spin: -.026, air: [0, 0, 0], icon: 1.46
  },
  {
    name: "Mercury", fact: "The closest planet to the Sun.", map: "mercury",
    tilt: 0, pitch: .13, start: 1, spin: -.038, air: [.13, .12, .1], icon: .77
  },
  {
    name: "Venus", fact: "The hottest planet of all.", map: "venus_atmosphere",
    tilt: -.05, pitch: .07, start: 0, spin: .042, air: [.9, .62, .26], icon: 1.05
  },
  {
    name: "Earth", fact: "Our home in space!", map: "earth_daymap",
    tilt: .41, pitch: .22, start: -.35, spin: -.057, air: [.14, .55, 1], icon: 1.15
  },
  {
    name: "Mars", fact: "Red dust covers this rocky world.", map: "mars",
    tilt: .44, pitch: .14, start: 1.16, spin: -.055, air: [.68, .26, .1], icon: .91
  },
  {
    name: "Jupiter", fact: "The biggest planet in our solar system.", map: "jupiter",
    tilt: -.055, pitch: -.07, start: -.43, spin: -.07, air: [.47, .39, .34], icon: 1.53
  },
  {
    name: "Saturn", fact: "Its rings are made of ice and rock.", map: "saturn",
    tilt: .37, pitch: .37, start: 0, spin: -.065, air: [.57, .45, .26], icon: 2.15
  },
  {
    name: "Uranus", fact: "This planet spins on its side!", map: "uranus",
    tilt: 1.71, pitch: -.18, start: 0, spin: -.055, air: [.21, .83, .95], icon: 1.16
  },
  {
    name: "Neptune", fact: "The windiest planet of all.", map: "neptune",
    tilt: .49, pitch: -.21, start: .44, spin: -.065, air: [.12, .35, 1], icon: 1.12
  }
];

const stage = document.querySelector("#stage");
const canvas = document.querySelector("#space");
const statusText = document.querySelector("#status");
const nav = document.querySelector("nav");
const pause = document.querySelector("#pause");
const fullscreen = document.querySelector("#fullscreen");
const keys = new Set();
let renderer, current = 0, paused = false, flight = null;
let time = 0, yaw = 0, pitch = 0, lastFrame = 0;
let centerY, radius, dirty = true;

function scatterStars() {
  const stars = document.querySelector("#stars");
  const ctx = stars.getContext("2d");
  const ratio = Math.min(devicePixelRatio, 2);
  const w = stars.clientWidth, h = stars.clientHeight;
  stars.width = w * ratio;
  stars.height = h * ratio;
  ctx.scale(ratio, ratio);
  for (let i = 0; i < w*h/780; i++) {
    const x = Math.random()*w, y = Math.random()*h;
    const bright = Math.random() ** 5;
    const color = ["#c2d9ff", "#ffffff", "#ffdfae", "#98bcff"][i % 4];
    ctx.globalAlpha = .27 + bright*.73;
    ctx.fillStyle = color;
    ctx.beginPath();
    ctx.arc(x, y, .48 + bright*.84, 0, 2*Math.PI);
    ctx.fill();
    if (bright > .7) {
      const size = bright > .96 ? 10 : 5;
      const glow = ctx.createRadialGradient(x,y,0,x,y,size);
      glow.addColorStop(0, color);
      glow.addColorStop(.2, color + "32");
      glow.addColorStop(.5, color + "0c");
      glow.addColorStop(1, color + "00");
      ctx.fillStyle = glow;
      ctx.fillRect(x-size,y-size,size*2,size*2);
      if (bright > .96) {
        ctx.fillRect(x-.5, y-size, 1, size*2);
        ctx.fillRect(x-size, y-.5, size*2, 1);
      }
    }
  }
}

function resize() {
  scatterStars();
  const ratio = Math.min(devicePixelRatio, 1.75, 2160/innerWidth);
  renderer.resize(Math.round(innerWidth*ratio), Math.round(innerHeight*ratio));
  const padding = parseFloat(getComputedStyle(stage).paddingTop);
  centerY = (stage.clientHeight + padding) * ratio / 2;
  radius = Math.min((stage.clientHeight - padding) * .46, innerWidth * .38) * ratio;
  dirty = true;
}

function select(index, direction = Math.sign(index - current)) {
  if (index !== current) {
    flight = { from: current, time, yaw, pitch, direction, start: performance.now() };
    current = index;
    time = yaw = pitch = 0;
  }
  const body = bodies[current];
  document.querySelector("#name").textContent = current ? body.name : "The Sun";
  document.querySelector("#fact").textContent = body.fact;
  nav.querySelector("[aria-current]")?.removeAttribute("aria-current");
  nav.children[current].setAttribute("aria-current", "true");
  dirty = true;
}

function travel(step) {
  select((current + step + bodies.length) % bodies.length, step);
}

function togglePause() {
  paused = !paused;
  pause.classList.toggle("paused", paused);
  const label = paused ? "Play" : "Pause";
  pause.setAttribute("aria-label", `${label} motion`);
  pause.title = `${label} motion (Space)`;
  document.querySelector("#pause-label").textContent = label;
}

async function toggleFullscreen() {
  if (!document.fullscreenEnabled) return;
  if (document.fullscreenElement) await document.exitFullscreen();
  else await document.documentElement.requestFullscreen();
}

function rotate(dx, dy) {
  yaw -= dx;
  const base = bodies[current].pitch;
  pitch = Math.max(-Math.PI/2 - base, Math.min(Math.PI/2 - base, pitch + dy));
  dirty = true;
}

function controls() {
  document.querySelector("#previous").onclick = () => travel(-1);
  document.querySelector("#next").onclick = () => travel(1);
  pause.onclick = togglePause;
  fullscreen.hidden = !document.fullscreenEnabled;
  fullscreen.onclick = toggleFullscreen;
  document.addEventListener("fullscreenchange", () => {
    const label = document.fullscreenElement ? "Exit full screen" : "Full screen";
    fullscreen.setAttribute("aria-label", label);
    fullscreen.title = `${label} (F)`;
  });

  window.addEventListener("keydown", event => {
    if (event.ctrlKey || event.metaKey || event.altKey) return;
    const key = event.key.toLowerCase();
    if (key.startsWith("arrow")) {
      event.preventDefault();
      if (!event.repeat) {
        keys.add(key);
        rotate(.075 * ((key === "arrowright") - (key === "arrowleft")),
               .075 * ((key === "arrowup") - (key === "arrowdown")));
      }
    } else if (!event.repeat) {
      if (key === "d") travel(1);
      if (key === "a") travel(-1);
      if (key === "f") toggleFullscreen();
      if (key === " ") {
        event.preventDefault();
        togglePause();
      }
    }
  });
  window.addEventListener("keyup", e => keys.delete(e.key.toLowerCase()));
  window.addEventListener("blur", () => keys.clear());
  stage.onpointerdown = e => stage.setPointerCapture(e.pointerId);
  stage.onpointermove = e => {
    if (stage.hasPointerCapture(e.pointerId)) rotate(e.movementX*.007, e.movementY*.007);
  };
}

function draw(index, time, yaw, pitch, offset) {
  const body = bodies[index];
  let size = radius;
  if (body.map === "saturn") {
    // Fit the projected outer ring even when looking down on Saturn's pole.
    const axisY = Math.cos(body.tilt) * Math.cos(body.pitch + pitch);
    const ringHeight = 2.28 * Math.sqrt(1 - axisY*axisY);
    size = Math.min(radius*.76, canvas.width*.205, radius/ringHeight);
  }
  renderer.draw(body, time, yaw, pitch, canvas.width*(.5+offset), centerY,
                size * (1 - Math.abs(offset)*.83));
}

function frame(now) {
  const dt = Math.min(.06, (now-lastFrame)/1000);
  lastFrame = now;
  if (!paused) time += dt;
  if (keys.size) {
    rotate(dt * 1.55 * (keys.has("arrowright") - keys.has("arrowleft")),
           dt * 1.55 * (keys.has("arrowup") - keys.has("arrowdown")));
  }
  if (!paused || dirty || flight) {
    renderer.clear();
    let offset = 0;
    if (flight) {
      const t = Math.max(0, Math.min(1, (now-flight.start)/620));
      const eased = t*t*(3-2*t);
      draw(flight.from, flight.time, flight.yaw, flight.pitch, -flight.direction*eased);
      offset = flight.direction * (1-eased);
      if (t === 1) flight = null;
    }
    draw(current, time, yaw, pitch, offset);
    dirty = false;
  }
  requestAnimationFrame(frame);
}

async function start() {
  renderer = await createRenderer(canvas);
  bodies.forEach((body, index) => {
    body.index = index;
    const button = document.createElement("button");
    const miniature = document.createElement("span");
    miniature.className = "miniature";
    miniature.style.setProperty("--scale", body.icon);
    miniature.append(renderer.miniature(body));
    button.append(miniature, body.name);
    button.onclick = () => select(index);
    nav.append(button);
  });
  statusText.hidden = true;
  controls();
  select(0);
  resize();
  window.addEventListener("resize", resize);
  requestAnimationFrame(frame);
}

start().catch(error => {
  console.error(error);
  statusText.hidden = false;
  statusText.textContent = `Could not start Solar Explorer. ${error.message}`;
});
