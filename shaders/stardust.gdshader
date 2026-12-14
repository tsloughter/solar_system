shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

#include "galaxy.gdshaderinc"

uniform float clock;
varying vec3 starlight;

void vertex() {
	vec2 uv = INSTANCE_CUSTOM.xy;
	vec2 edge = smoothstep(vec2(0.06), vec2(0.18), min(uv, 1.0-uv));
	vec3 light = star_density(uv)*edge.x*edge.y;
	float pulse = 0.7 + 0.3*sin(clock*1.4 + INSTANCE_CUSTOM.w*500.0);
	starlight = light*pulse*brightness;
	vec3 pos = MODELVIEW_MATRIX[3].xyz;
	float size = 0.022 + 0.112*pow(INSTANCE_CUSTOM.z, 18.0);
	// Diffuse clusters share the stars' depth, so they drift across the gas on approach.
	if (INSTANCE_CUSTOM.w < 0.09) {
		size = 0.14 + 0.37*INSTANCE_CUSTOM.z;
		starlight = light*0.16*brightness;
	}
	pos.xy += VERTEX.xy * size * length(MODEL_MATRIX[0].xyz);
	POSITION = PROJECTION_MATRIX*vec4(pos,1.0);
}

void fragment() {
	ALBEDO = starlight;
	float r = dot(UV-0.5,UV-0.5);
	ALPHA = exp(-r*52.0)+0.16*exp(-r*13.0);
}
