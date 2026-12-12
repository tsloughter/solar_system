shader_type sky;

uniform sampler2D galaxy : source_color, filter_linear_mipmap;

// Pinpoint stars stay fixed in sky coordinates when the camera turns.
float stars(vec3 ray, float density) {
	vec3 grid = ray*density;
	vec3 cell = fract(floor(grid)*vec3(0.1031, 0.1030, 0.0973));
	cell += dot(cell, cell.yxz + 33.33);
	float seed = fract((cell.x + cell.y)*cell.z);
	float d = length(fract(grid)-0.5);
	return smoothstep(0.89, 1.0, seed) * (exp(-d*d*130.0) + 0.1*exp(-d*d*16.0));
}

void sky() {
	vec3 ray = EYEDIR;
	COLOR = texture(galaxy, SKY_COORDS).rgb;
	COLOR += vec3(0.83, 0.89, 1.0)*stars(ray, 136.0);
	COLOR += vec3(1.0, 0.87, 0.7)*stars(ray, 82.0);
}
