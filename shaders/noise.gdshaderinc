uniform sampler2D noise_map : repeat_enable, filter_linear_mipmap;
uniform float clock;

vec2 grain(vec2 p) {
	return texture(noise_map, p / 256.0).rg - 0.5;
}

vec2 turbulence(vec2 p) {
	return grain(p) + 0.5 * grain(p*2.12) + 0.25 * grain(p*4.34) + 0.13 * grain(p*8.85);
}
