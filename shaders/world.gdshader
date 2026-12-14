shader_type spatial;
render_mode unshaded;

#include "noise.gdshaderinc"

uniform int body;
uniform float fill_light = 0.13;
uniform vec3 star_tint = vec3(0.0);
uniform bool supergiant;
uniform vec3 air;
uniform sampler2D surface : source_color, filter_linear_mipmap;
uniform sampler2D plasma : filter_linear_mipmap;
uniform sampler2D clouds : filter_linear_mipmap;
uniform sampler2D lights : source_color, filter_linear_mipmap;
uniform sampler2D rings : filter_linear_mipmap;
varying vec3 local;
varying vec3 sunlight;
varying vec3 axis;

void vertex() {
	local = VERTEX;
	sunlight = normalize((VIEW_MATRIX * vec4(-NODE_POSITION_WORLD, 0.0)).xyz);
	axis = normalize(MODELVIEW_MATRIX[1].xyz);
}

// Longitude wraps at the seam; choose the short derivative for mip selection.
vec3 globe(sampler2D image, vec2 uv) {
	vec2 dx = dFdx(uv), dy = dFdy(uv);
	dx.x -= round(dx.x);
	dy.x -= round(dy.x);
	return textureGrad(image, uv, dx, dy).rgb;
}

vec3 photosphere(vec3 n, vec2 uv, float rim) {
	vec2 pos = n.xy + n.z * vec2(0.23, -0.41);
	vec2 drift = turbulence(pos*7.0 + vec2(0.19, 0.13)*clock);
	vec2 cells = turbulence(pos*45.0 + drift*2.0 - 0.42*clock);
	vec2 warp = drift*0.016 + cells*0.006;
	float base = globe(surface, uv + warp*vec2(0.25, 0.5)).g;
	float filament = mix(texture(plasma, n.zy*0.49 + 0.5 + warp).r,
		texture(plasma, n.xy*0.49 + 0.5 + warp).r, smoothstep(0.1, 0.5, abs(n.z)));
	float heat = 0.29 + 0.54*base + 0.52*filament + 0.15*cells.x + 0.09*drift.x;
	heat += -0.2*rim + 0.52*pow(rim, 11.0);
	if (star_tint.r > 0.0) {
		if (supergiant) {
			// Broad convection cells break up the surface of the red supergiant.
			heat += 0.66*turbulence(pos*2.7 + drift*0.4 + clock*0.046).x;
		}
		return star_tint*(0.43 + heat*0.95) + vec3(0.8)*smoothstep(0.62, 1.3, heat);
	}
	vec3 fire = mix(vec3(0.66, 0.055, 0.006), vec3(1.0, 0.33, 0.008), smoothstep(0.05, 0.51, heat));
	fire = mix(fire, vec3(1.0, 0.8, 0.12), smoothstep(0.44, 0.87, heat));
	fire = mix(fire, vec3(1.0, 1.0, 0.87), smoothstep(0.83, 1.12, heat));
	return fire + vec3(1.0, 0.53, 0.025)*pow(rim, 16.0);
}

vec3 planet(vec3 n, vec3 view, vec2 uv, float rim) {
	float day = dot(n, sunlight);
	float haze = 0.0;
	if (body == 2 || body >= 5) {
		float speed = body == 2 ? -0.011 : 0.006;
		uv.x += sin(uv.y*58.0)*sin(clock*0.28)*0.003 + speed*clock*0.2;
		float longitude = local.x*1.4 + local.z*0.6;
		vec2 eddy = turbulence(vec2(longitude*6.0, uv.y*88.0) + clock*0.15);
		uv += eddy*vec2(0.0025, 0.0008);
		if (body >= 6) {
			vec2 wind = turbulence(vec2(longitude*2.0-clock*0.23, uv.y*165.0) + eddy*0.6);
			haze = 0.04*wind.x + 0.17*smoothstep(0.57, 0.86, wind.y);
		}
	}
	vec3 albedo = globe(surface, uv) + haze;
	vec3 night = vec3(0.0);
	if (body == 3) {
		vec2 sky = uv - vec2(0.003*clock, 0.0);
		float cloud = globe(clouds, sky).r;
		float shadow = globe(clouds, sky - 0.0018).r;
		float sea = smoothstep(0.03, 0.17, albedo.b-albedo.r);
		float glint = pow(max(0.0, dot(n, normalize(sunlight+view))), 42.0);
		albedo += sea*glint*vec3(0.43, 0.43, 0.39);
		albedo = mix(albedo*(1.0-0.38*shadow), vec3(1.0), min(1.0, cloud*1.23));
		night = globe(lights, uv)*(1.0-smoothstep(-0.4, 0.03, day))*(1.0-cloud*0.65);
	} else if (body == 1 || body == 4) {
		float relief = globe(surface, uv + vec2(0.0009, 0.0005)).r - albedo.r;
		albedo *= 1.0 + relief*1.25;
	}
	float shade = 1.0;
	if (body == 6 && abs(dot(axis, sunlight)) > 0.001) {
		float t = -dot(n, axis) / dot(axis, sunlight);
		float r = length(n+t*sunlight);
		if (t > 0.0 && r > 1.2 && r < 2.28) {
			shade -= texture(rings, vec2((r-1.2)/1.08, 0.5)).a*0.68;
		}
	}
	float diffuse = pow(max(0.0, day+0.04), 0.58);
	vec3 color = albedo*(fill_light + 1.04*diffuse*shade) + night;
	return color + air*(pow(rim, 3.0)*0.48 + pow(rim, 12.0)*0.64)*clamp(day+0.48, 0.12, 1.0);
}

void fragment() {
	vec3 p = normalize(local);
	vec2 uv = vec2(0.5 + atan(p.x, p.z)/TAU, 0.5 - asin(clamp(p.y, -1.0, 1.0))/PI);
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = body == 0 ? photosphere(p, uv, rim) : planet(NORMAL, VIEW, uv, rim);
}
