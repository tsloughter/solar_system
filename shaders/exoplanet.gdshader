shader_type spatial;
render_mode unshaded;

#include "noise.gdshaderinc"

uniform bool gas;
uniform vec3 sunward;
varying vec3 local;
varying vec3 light;

void vertex() {
	local = VERTEX;
	light = (VIEW_MATRIX * vec4(sunward, 0.0)).xyz;
}

void fragment() {
	vec3 p = normalize(local);
	vec2 pos = p.xy + p.z*vec2(0.57, -0.36);
	vec2 storm = turbulence(pos*6.0);
	vec3 color;
	if (gas) {
		vec2 wind = turbulence(vec2(pos.x*7.0 + clock*0.25, p.y*84.0) + storm*1.7);
		float band = sin(p.y*35.0 + 0.82*storm.y + 0.4*wind.x);
		color = mix(vec3(0.25,0.43,0.58), vec3(0.82,0.85,0.82), band*0.42 + 0.54 + wind.x*0.35);
		color += vec3(0.2,0.1,0.02)*smoothstep(0.2,0.8,storm.x);
	} else {
		float rock = turbulence(pos*42.0 + storm*2.4).r;
		float ridge = abs(turbulence(pos*11.0 + storm).y + rock*0.3);
		float dust = turbulence(pos*280.0).r;
		color = mix(vec3(0.14,0.10,0.11), vec3(0.89,0.51,0.31), ridge+0.24+rock*0.32);
		color += 0.17*dust;
		color = mix(color, vec3(0.92,0.78,0.64), smoothstep(0.64,1.04,abs(p.y)+0.16*rock));
	}
	float day = dot(NORMAL,light);
	float rim = 1.0-clamp(dot(NORMAL,VIEW), 0.0, 1.0);
	vec3 air = gas ? vec3(0.46,0.79,1.0) : vec3(1.0,0.38,0.16);
	ALBEDO = color*(0.115+pow(max(0.0,day),0.6)) + air*pow(rim,4.5)*max(0.1,day+0.27);
}
