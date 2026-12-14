shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

#include "noise.gdshaderinc"

uniform float brightness;
uniform bool satellite;
varying vec4 style;

void vertex() {
	style = INSTANCE_CUSTOM;
}

void fragment() {
	vec2 p = UV*2.0-1.0;
	p.y /= style.x;
	float r = length(p);
	vec2 clouds = turbulence(p*6.0 + style.w*160.0);
	float angle = atan(p.y,p.x+0.00001) + log(0.18+r)*3.3;
	float arms = smoothstep(-0.42,1.0,cos(angle*2.0+clouds.x));
	vec3 tint = mix(vec3(0.22,0.51,1.0),vec3(1.0,0.41,0.18),style.y);
	vec3 disk = tint*exp(-r*r*3.7)*(0.42+arms+clouds.y);
	vec3 core = vec3(1.0,0.85,0.67)*exp(-r*r*37.0);
	if (satellite) {
		// A patchy dwarf with a bright stellar bar, not another grand spiral.
		vec2 q = p+clouds*0.19;
		disk = tint*(0.6+clouds.y)*exp(-dot(q,q)*3.6);
		core = vec3(0.96,0.86,1.0)*exp(-dot(q*q,vec2(6.0,49.0)))*(0.68+clouds.x);
	}
	ALBEDO = (disk+core)*style.z;
	ALPHA = brightness*(1.0-smoothstep(0.63,1.0,r));
}
