shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;

#include "noise.gdshaderinc"

uniform bool solar;
uniform vec3 star_tint = vec3(0.0);
uniform vec3 air;
varying vec2 point;
varying vec2 light_dir;

void vertex() {
	// Match the apparent silhouette of a sphere even during a close flyby.
	vec3 center = MODELVIEW_MATRIX[3].xyz;
	float radius = length(MODEL_MATRIX[0].xyz);
	vec3 eye = -normalize(center);
	vec3 right = normalize(cross(vec3(0.0, 1.0, 0.0), eye));
	vec3 up = cross(eye, right);
	float apparent = radius / sqrt(max(0.01, 1.0-radius*radius/dot(center, center)));
	point = VERTEX.xy;
	vec3 pos = center + apparent*(point.x*right + point.y*up);
	POSITION = PROJECTION_MATRIX * vec4(pos, 1.0);
	vec3 sun = (VIEW_MATRIX * vec4(-NODE_POSITION_WORLD, 0.0)).xyz;
	light_dir = vec2(dot(sun, right), dot(sun, up))/max(1.0, length(sun));
}

float prominence(vec2 p, float angle, float size, float phase, vec2 flow) {
	float a = angle + 0.04*sin(phase + clock*0.17);
	vec2 q = mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * p;
	q = (q-vec2(1.0, 0.0))/size;
	if (abs(q.y) > 1.8 || q.x < -0.3 || q.x > 2.0) return 0.0;
	float pulse = 0.5 + 0.5*sin(clock*0.74 + phase);
	q.y += q.x*(0.24 + 0.19*sin(clock*0.6 + phase)) + 0.11*flow.x;
	q.x *= 1.15 - 0.34*pulse;
	q.x += 0.15 + 0.12*flow.y;
	float d = length(q);
	float strand = sin(d*61.0 + 2.0*flow.x + 2.0*clock + 4.0*atan(q.y, q.x));
	float arc = exp(-7.0*abs(d-1.0)) * (0.85 + 0.33*strand);
	arc += 0.45 * exp(-13.0*abs(d-0.69));
	return arc * (0.55 + pulse) * max(0.0, 1.0 + 1.25*flow.y);
}

vec3 corona(vec2 p, float h) {
	vec3 glow = vec3(0.48,0.108,0.018)*exp(-h*4.8) + vec3(0.11,0.035,0.006)*exp(-h*1.9);
	if (h > 0.45) return glow;
	vec2 radial = normalize(p);
	vec2 wind = turbulence(radial*16.0 - radial*clock*0.24 + h*6.0);
	vec2 flow = turbulence(p*39.0 + wind*1.7 - radial*clock*1.7);
	float rays = max(0.0, 0.58 + wind.x + 0.35*flow.x);
	glow += vec3(0.69,0.19,0.018)*rays*exp(-h*10.0);
	float flame = exp(-h*(35.0 - 22.0*wind.y)) * max(0.0, 1.0 + flow.y*2.6 + wind.x);
	float arcs = prominence(p, 0.61, 0.155, 0.2, flow)
		+ prominence(p, 2.52, 0.074, 4.1, flow)
		+ prominence(p, 3.39, 0.113, 1.8, flow)
		+ prominence(p, 4.11, 0.058, 3.7, flow)
		+ prominence(p, 5.84, 0.082, 2.4, flow);
	float energy = flame + arcs;
	glow += vec3(1.0,0.28,0.013)*energy + vec3(0.25,0.36,0.085)*energy*energy;
	return glow + vec3(1.0,0.65,0.18)*exp(-130.0*h);
}

void fragment() {
	float h = max(0.0, length(point)-1.0);
	if (solar) {
		ALBEDO = corona(point, h);
		if (star_tint.r > 0.0) {
			ALBEDO = star_tint*ALBEDO.r + vec3(ALBEDO.b);
		}
	} else {
		ALBEDO = air*(0.5*exp(-h*90.0) + 0.08*exp(-h*11.0))*clamp(dot(point, light_dir)+0.42, 0.08, 1.0);
	}
	ALPHA = 1.0;
}
