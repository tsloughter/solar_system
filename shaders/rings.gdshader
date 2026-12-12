shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform sampler2D rings : source_color, filter_linear_mipmap;
varying vec3 pos;
varying vec3 sunlight;

void vertex() {
	pos = VERTEX;
	sunlight = normalize((inverse(MODEL_MATRIX) * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
}

void fragment() {
	vec4 band = texture(rings, vec2((length(pos)-1.2)/1.08, 0.5));
	ALBEDO = pow(band.rgb, vec3(0.65))*vec3(1.46, 1.36, 1.18);
	ALPHA = min(1.0, band.a*1.15);
	if (dot(pos, sunlight) < 0.0) {
		ALBEDO *= mix(0.17, 1.0, smoothstep(0.94, 1.04, length(cross(pos, sunlight))));
	}
}
