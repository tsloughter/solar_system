async function createRenderer(canvas) {
  const gl = canvas.getContext("webgl2", { antialias: false, depth: false });
  if (!gl) throw new Error("WebGL 2 is unavailable. Enable graphics acceleration in your browser.");

  const program = gl.createProgram();
  function compile(type, source) {
    const shader = gl.createShader(type);
    gl.shaderSource(shader, source);
    gl.compileShader(shader);
    if (!gl.getShaderParameter(shader, gl.COMPILE_STATUS)) {
      throw new Error(gl.getShaderInfoLog(shader));
    }
    gl.attachShader(program, shader);
  }
  compile(gl.VERTEX_SHADER, vertexShader);
  compile(gl.FRAGMENT_SHADER, fragmentShader);
  gl.linkProgram(program);
  if (!gl.getProgramParameter(program, gl.LINK_STATUS)) {
    throw new Error(gl.getProgramInfoLog(program));
  }
  gl.useProgram(program);
  const uniforms = {};
  for (let i = 0; i < gl.getProgramParameter(program, gl.ACTIVE_UNIFORMS); i++) {
    const { name } = gl.getActiveUniform(program, i);
    uniforms[name] = gl.getUniformLocation(program, name);
  }

  const textures = {};
  function texture(name) {
    textures[name] = gl.createTexture();
    gl.bindTexture(gl.TEXTURE_2D, textures[name]);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_MIN_FILTER, gl.LINEAR_MIPMAP_LINEAR);
  }
  await Promise.all(Object.entries(maps).map(async ([name, url]) => {
    const image = new Image();
    image.src = url;
    await image.decode();
    texture(name);
    gl.texParameteri(gl.TEXTURE_2D, gl.TEXTURE_WRAP_T, gl.CLAMP_TO_EDGE);
    gl.texImage2D(gl.TEXTURE_2D, 0, gl.RGBA, gl.RGBA, gl.UNSIGNED_BYTE, image);
    gl.generateMipmap(gl.TEXTURE_2D);
  }));
  texture("noise");
  const noise = Uint8Array.from({ length: 256 * 256 * 2 }, () => Math.random() * 256);
  gl.texImage2D(gl.TEXTURE_2D, 0, gl.RG8, 256, 256, 0, gl.RG, gl.UNSIGNED_BYTE, noise);
  gl.generateMipmap(gl.TEXTURE_2D);

  function bind(name, unit, key) {
    gl.activeTexture(gl.TEXTURE0 + unit);
    gl.bindTexture(gl.TEXTURE_2D, textures[key]);
    gl.uniform1i(uniforms[name], unit);
  }
  bind("clouds", 1, "earth_clouds");
  bind("lights", 2, "earth_nightmap");
  bind("rings", 3, "rings");
  bind("plasma", 4, "plasma");
  bind("noiseMap", 5, "noise");
  gl.enable(gl.BLEND);
  gl.blendFunc(gl.ONE, gl.ONE_MINUS_SRC_ALPHA);

  function resize(width, height) {
    canvas.width = width;
    canvas.height = height;
    gl.viewport(0, 0, width, height);
  }

  function draw(body, time, yaw, pitch, x, y, radius) {
    bind("surface", 0, body.map);
    gl.uniform1i(uniforms.body, body.index);
    gl.uniform1f(uniforms.time, time);
    gl.uniform1f(uniforms.tilt, body.tilt);
    gl.uniform1f(uniforms.pitch, body.pitch + pitch);
    gl.uniform1f(uniforms.turn, body.start + yaw + time * body.spin);
    gl.uniform3fv(uniforms.air, body.air);
    gl.uniform2f(uniforms.center, x*2/canvas.width - 1, 1 - y*2/canvas.height);
    gl.uniform2f(uniforms.scale, radius*2/canvas.width, radius*2/canvas.height);
    gl.uniform1f(uniforms.extent, body.index === 0 ? 3.5 : body.index === 6 ? 2.3 : 1.5);
    gl.drawArrays(gl.TRIANGLE_STRIP, 0, 4);
  }

  function clear() {
    gl.clear(gl.COLOR_BUFFER_BIT);
  }

  function miniature(body) {
    const icon = document.createElement("canvas");
    icon.width = icon.height = 160;
    resize(160, 160);
    clear();
    draw(body, 0, 0, 0, 80, 80, body.index === 6 ? 34 : 64);
    icon.getContext("2d").drawImage(canvas, 0, 0);
    return icon;
  }
  return { resize, draw, clear, miniature };
}
