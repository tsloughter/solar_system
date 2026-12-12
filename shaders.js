// Orthographic rays hit a unit sphere, and (for Saturn) its equatorial plane.
const vertexShader = `#version 300 es
uniform vec2 center;
uniform vec2 scale;
uniform float extent;
out vec2 point;
void main() {
  point = vec2(gl_VertexID & 1, gl_VertexID >> 1) * 2.0 - 1.0;
  point *= extent;
  gl_Position = vec4(center + scale * point, 0.0, 1.0);
}`;

const fragmentShader = `#version 300 es
precision highp float;
in vec2 point;
out vec4 pixel;
uniform int body;
uniform float time, tilt, pitch, turn;
uniform sampler2D surface, clouds, lights, rings, plasma, noiseMap;
uniform vec3 air;
const float PI = 3.14159265;
const vec3 light = vec3(-0.72, 0.35, 0.6);
const int SUN = 0, VENUS = 2, EARTH = 3, MARS = 4, SATURN = 6;

mat2 rotate(float a) {
  float c = cos(a), s = sin(a);
  return mat2(c, -s, s, c);
}

vec2 noise(vec2 p) {
  return texture(noiseMap, p / 256.0).rg - 0.5;
}

vec2 turbulence(vec2 p) {
  return noise(p) + .5 * noise(p*2.12) + .25 * noise(p*4.34) + .13 * noise(p*8.85);
}

vec2 coordinates(vec3 n) {
  return vec2(.5 + atan(n.x, n.z) / (2.0 * PI), .5 - asin(clamp(n.y, -1.0, 1.0)) / PI);
}

// Longitude jumps by one at the seam. Use the short way around for mip selection.
vec3 globe(sampler2D image, vec2 uv) {
  vec2 dx = dFdx(uv), dy = dFdy(uv);
  dx.x -= round(dx.x);
  dy.x -= round(dy.x);
  return textureGrad(image, uv, dx, dy).rgb;
}

// Superimpose fine SDO filaments on the globe without stretching them at the poles.
vec3 photosphere(vec3 n, float rim) {
  vec2 pos = n.xy + n.z * vec2(.23, -.41);
  vec2 drift = turbulence(pos * 7.0 + vec2(.19, .13) * time);
  vec2 cells = turbulence(pos * 45.0 + drift * 2.0 - .42 * time);
  vec2 warp = drift * .016 + cells * .006;
  vec2 uv = coordinates(n);
  float base = globe(surface, uv + warp * vec2(.25, .5)).g;
  float filament = mix(texture(plasma, n.zy*.49 + .5 + warp).r,
                       texture(plasma, n.xy*.49 + .5 + warp).r, smoothstep(.1, .5, abs(n.z)));
  float heat = .20 + .54*base + .52*filament + .15*cells.x + .09*drift.x;
  heat += .09 * (1.0 - rim) - .11 * rim + .52 * pow(rim, 11.0);
  vec3 ember = vec3(.66, .055, .006);
  vec3 fire = mix(ember, vec3(1., .33, .008), smoothstep(.05, .51, heat));
  fire = mix(fire, vec3(1., .80, .12), smoothstep(.44, .87, heat));
  fire = mix(fire, vec3(1., 1., .87), smoothstep(.83, 1.12, heat));
  return fire + vec3(1.,.53,.025) * pow(rim, 16.);
}

// Twisting bundles of plasma along arching magnetic field lines.
float prominence(vec2 p, float angle, float size, float phase, vec2 flow) {
  vec2 q = rotate(angle + .04 * sin(phase + time * .17)) * p;
  q = (q - vec2(1., 0.)) / size;
  if (abs(q.y) > 1.8 || q.x < -.3 || q.x > 2.) return 0.;
  float pulse = .5 + .5 * sin(time*.74 + phase);
  q.y += q.x*(.24 + .19*sin(time*.6 + phase)) + .11*flow.x;
  q.x *= 1.15 - .34*pulse;
  q.x += .15 + .12*flow.y;
  float d = length(q);
  float strand = sin(d*61. + 2.*flow.x + 2.*time + 4.*atan(q.y, q.x));
  float loop = exp(-7.*abs(d-1.)) * (.85 + .33*strand);
  loop += .45 * exp(-13.*abs(d-.69));
  return loop * (.55 + pulse) * max(0., 1. + 1.25*flow.y);
}

vec3 corona(vec2 p, float h) {
  vec3 glow = vec3(.48,.108,.018)*exp(-h*4.8) + vec3(.11,.035,.006)*exp(-h*1.9);
  if (h > .45) return glow;
  vec2 radial = normalize(p);
  vec2 wind = turbulence(radial*16. - radial*time*.24 + h*6.);
  vec2 flow = turbulence(p*39. + wind*1.7 - radial*time*1.7);
  float rays = max(.0, .58 + wind.x + .35*flow.x);
  glow += vec3(.69,.19,.018)*rays*exp(-h*10.);
  float flame = exp(-h * (35. - 22.*wind.y)) * max(.0, 1. + flow.y*2.6 + wind.x);
  float arcs = prominence(p, .61, .155, .2, flow)
             + prominence(p, 2.52, .074, 4.1, flow)
             + prominence(p, 3.39, .113, 1.8, flow)
             + prominence(p, 4.11, .058, 3.7, flow)
             + prominence(p, 5.84, .082, 2.4, flow);
  float energy = flame + arcs;
  glow += vec3(1.,.28,.013)*energy + vec3(.25,.36,.085)*energy*energy;
  return glow + vec3(1.,.65,.18)*exp(-130.*h);
}

vec4 ringAt(vec3 pos) {
  float radius = length(pos);
  if (radius < 1.2 || radius > 2.28) return vec4(0.);
  vec4 ring = texture(rings, vec2((radius - 1.2)/1.08, .5));
  ring.rgb = pow(ring.rgb, vec3(.65))*vec3(1.46, 1.36, 1.18);
  ring.a = min(1., ring.a*1.15);
  return ring;
}

vec3 planet(vec3 n, vec3 local, vec3 axis, float rim) {
  vec2 uv = coordinates(local);
  float day = dot(n, light);
  float haze = 0.;
  if (body == VENUS || body > MARS) {
    float speed = body == VENUS ? -.011 : .006;
    uv.x += sin(uv.y*58.) * sin(time*.28)*.003 + speed*time*.2;
    float longitude = local.x*1.4 + local.z*.6;
    vec2 eddy = turbulence(vec2(longitude*6., uv.y*88.) + time*.15);
    uv += eddy * vec2(.0025,.0008);
    if (body >= SATURN) {
      vec2 wind = turbulence(vec2(longitude*2.-time*.23, uv.y*165.) + eddy*.6);
      haze = .04*wind.x + .17*smoothstep(.57,.86,wind.y);
    }
  }
  vec3 albedo = globe(surface, uv) + haze;
  vec3 night = vec3(0.);
  if (body == EARTH) {
    vec2 sky = uv - vec2(.003*time, 0.);
    float cloud = globe(clouds, sky).r;
    float shadow = globe(clouds, sky - .0018).r;
    float sea = smoothstep(.03,.17,albedo.b-albedo.r);
    float glint = pow(max(0.,dot(n, normalize(light+vec3(0.,0.,1.)))), 42.);
    albedo += sea * glint * vec3(.43,.43,.39);
    albedo = mix(albedo*(1.-.38*shadow), vec3(1.), min(1.,cloud*1.23));
    night = globe(lights, uv) * (1.-smoothstep(-.4,.03,day)) * (1.-cloud*.65);
  } else if (body == 1 || body == MARS) {
    float relief = globe(surface, uv + vec2(.0009,.0005)).r - albedo.r;
    albedo *= 1. + relief * 1.25;
  }
  float shade = 1.;
  if (body == SATURN && abs(dot(axis, light)) > .001) {
    float t = -dot(n,axis) / dot(axis,light);
    if (t > 0.) shade -= ringAt(n+t*light).a * .68;
  }
  float diffuse = pow(max(0., day+.04), .58);
  vec3 color = albedo * (.085 + 1.07*diffuse*shade) + night;
  color += air * (pow(rim, 3.)*.48 + pow(rim, 12.)*.64) * clamp(day+.48,.12,1.);
  return color;
}

void main() {
  float r = length(point);
  float edge = max(fwidth(r), .0001);
  float z = sqrt(max(0., 1. - r*r));
  vec3 axis = vec3(-sin(tilt)*cos(pitch), cos(tilt)*cos(pitch), sin(pitch));
  vec3 normal = vec3(point, z);
  vec3 local = normal;
  local.xy = rotate(tilt)*local.xy;
  local.yz = rotate(pitch)*local.yz;
  local.xz = rotate(turn)*local.xz;
  float disk = 1. - smoothstep(1.-edge,1.,r);
  vec3 color = vec3(0.);
  if (r < 1.) {
    color = body == SUN ? photosphere(local, 1.-z) : planet(normal, local, axis, 1.-z);
  }
  // Premultiplied light outside the limb adds to the stars behind it.
  vec3 halo = vec3(0.);
  if (disk < 1.) {
    float h = max(0., r-1.);
    if (body == SUN) halo = corona(point, h);
    else halo = air * (.5*exp(-h*90.) + .08*exp(-h*11.))
                      * clamp(dot(normal, light)+.42,.08,1.);
  }
  pixel = vec4(mix(halo, color, disk), disk);
  if (body == SATURN && abs(axis.z) > .001) {
    float depth = -dot(point,axis.xy) / axis.z;
    if (r > 1. || depth > z) {
      vec3 pos = vec3(point, depth);
      vec4 ring = ringAt(pos);
      if (dot(pos,light) < 0.) {
        ring.rgb *= mix(.17, 1., smoothstep(.94,1.04,length(cross(pos,light))));
      }
      pixel = mix(pixel, vec4(ring.rgb,1.), ring.a);
    }
  }
}`;
