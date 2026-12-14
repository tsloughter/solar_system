// Coordinates share the telescope frame so landmarks stay put when comparing views.
uniform int shape;
uniform float brightness = 1.0;
const int MILKY = 0;
const int WHIRLPOOL = 1;
const int PINWHEEL = 2;
const int SOMBRERO = 3;
const int CIGAR = 4;
const int CARTWHEEL = 5;
const int ORION = 6;
const int TARANTULA = 7;

const vec3 blue = vec3(0.32, 0.59, 1.0);
const vec3 gold = vec3(1.0, 0.65, 0.34);
const vec3 rose = vec3(1.0, 0.18, 0.34);

float bell(float r) {
	return exp(-r*r);
}

vec2 rotate_point(vec2 p, float a) {
	return mat2(vec2(cos(a), -sin(a)), vec2(sin(a), cos(a))) * p;
}

vec2 centered(vec2 uv) {
	if (shape == WHIRLPOOL) return (uv-vec2(0.385,0.49))*vec2(2.67,2.08);
	if (shape == PINWHEEL) return (uv-vec2(0.49,0.51))*vec2(2.26,1.89);
	if (shape == CARTWHEEL) return rotate_point((uv-vec2(0.587,0.547))*vec2(2.0,1.84),-0.58)*vec2(1.61,2.06);
	vec2 p = (uv-0.5)*2.0;
	if (shape == SOMBRERO) return rotate_point(p*vec2(1.0,0.556),0.085);
	if (shape == CIGAR) return rotate_point(p*vec2(1.0,0.78),-0.417);
	return p;
}

float arms(vec2 p) {
	float r = length(p);
	float angle = atan(p.y, p.x+0.00001);
	float phase = angle + 3.6*log(r+0.18);
	if (shape == WHIRLPOOL) return cos(2.0*phase-3.28);
	if (shape == PINWHEEL) return cos(3.0*phase+0.6+0.55*sin(5.0*angle));
	return cos(4.0*phase+0.38*sin(2.0*angle));
}

// A smooth density envelope for the individual stars scattered above and below the gas.
vec3 star_density(vec2 uv) {
	vec2 p = centered(uv);
	float r = length(p);
	if (shape <= PINWHEEL) {
		float arm = smoothstep(-0.35,1.0,arms(p));
		vec3 disk = mix(blue,vec3(1.0),arm*0.5)*(0.16+arm*0.95)*(1.0-smoothstep(0.54,1.0,r));
		if (shape == WHIRLPOOL) disk += gold*bell(length(uv-vec2(0.833,0.337))*13.0);
		return disk + gold*bell(r*4.6);
	}
	if (shape == SOMBRERO) return gold*(0.9*bell(r*4.3)+bell(p.y*26.0)*bell(p.x*1.7));
	if (shape == CIGAR) return blue*bell(p.y*7.2)*bell(p.x*1.55);
	if (shape == CARTWHEEL) return blue*bell((r-0.87)*10.0)+rose*bell(r*4.5);
	if (shape == TARANTULA) return blue*(0.26+1.8*bell(length(p-vec2(0.13,0.24))*3.4));
	return vec3(0.8,0.76,1.0)*(0.09+bell(length(p)*2.5));
}
