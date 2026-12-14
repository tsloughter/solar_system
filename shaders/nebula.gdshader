shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

#include "noise.gdshaderinc"
#include "galaxy.gdshaderinc"

vec3 spiral(vec2 uv, vec2 p, float cloud, float lace) {
	float r = length(p);
	float arm = arms(p);
	float ridge = smoothstep(-0.3,1.0,arm);
	float fade = (1.0-smoothstep(0.48,1.04,r))*smoothstep(0.03,0.32,r);
	vec3 disk = (vec3(0.16,0.19,0.31) + blue*(0.18+0.7*ridge))*fade;
	disk *= (0.46+cloud*0.92+lace*0.45)*(1.0-0.84*bell((arm-0.34)*5.0));
	disk += rose*fade*ridge*1.7*smoothstep(0.28,0.73,lace);
	float core = r;
	if (shape == MILKY) core = length(rotate_point(p,-0.58)*vec2(0.73,1.76));
	disk += gold*(0.73*bell(core*4.6)+0.22*bell(r*2.3)) + vec3(1.0,0.88,0.75)*bell(core*11.0);
	if (shape == WHIRLPOOL) {
		vec2 q = uv-vec2(0.833,0.337);
		float buddy = length(q*vec2(1.0,0.74));
		float lane = q.y-0.45*q.x+cloud*0.035+0.04;
		disk += gold*(0.74*bell(buddy*12.0)+0.19*bell(buddy*6.0))+vec3(0.9)*bell(buddy*40.0);
		disk *= 1.0-0.64*bell(lane*68.0)*bell(buddy*10.0);
		disk += rose*bell(length(uv-vec2(0.219,0.697))*30.0)*(0.9+1.6*lace);
	}
	if (shape == PINWHEEL) {
		disk += blue*bell(length(uv-vec2(0.35,0.19))*13.0)*(0.6+lace);
		disk += vec3(0.5,0.94,1.0)*bell(length(uv-vec2(0.169,0.666))*38.0)*(1.25+lace);
	}
	return disk;
}

vec3 edge_on(vec2 p, float cloud, float lace) {
	float r = length(p);
	if (shape == SOMBRERO) {
		float lane = p.y-0.052+0.096*p.x*p.x;
		float disk = bell(p.x*1.44)*bell(p.y*24.0);
		float center = bell(r*4.0)+0.36*bell(r*2.2);
		vec3 light = vec3(0.84,0.8,0.94)*center+vec3(1.0,0.82,0.63)*disk*(0.89+lace*0.22);
		float dust = bell((lane+lace*0.006)*56.0)*(1.0-smoothstep(0.55,0.88,abs(p.x)));
		return light*exp(-vec3(2.7,3.8,5.2)*dust*(1.0+cloud));
	}
	float height = abs(p.y);
	float plume = bell(p.x/(0.15+height*0.5))*bell(height*2.4);
	vec3 wind = rose*plume*(0.55+cloud+lace*0.59);
	vec3 disk = blue*bell(p.x*1.56)*bell(p.y*7.8)*(0.85+cloud);
	vec3 burst = gold*bell(length(p*vec2(2.8,10.0)))*(1.45+lace);
	return wind+(disk+burst)*(1.0-0.79*bell((p.y+cloud*0.095)*22.0));
}

vec3 cartwheel(vec2 uv, vec2 p, float cloud, float lace) {
	float r = length(p);
	float angle = atan(p.y,p.x+0.00001);
	float spokes = pow(0.5+0.5*sin(17.0*angle+3.0*r+cloud),5.0);
	vec3 wheel = vec3(1.0,0.42,0.52)*(bell(r*7.5)+0.89*bell((r-0.22)*14.0));
	wheel += (rose*spokes+blue*0.33)*bell((r-0.52)*2.85)*(0.43+cloud);
	wheel += (blue+vec3(0.28,0.03,0.0))*bell((r-0.84)*8.8)*(0.88+lace);
	wheel += rose*bell((r-0.92)*19.0)*(0.9+cloud+lace);
	vec2 a = rotate_point(uv-vec2(0.15,0.46),-0.45)*vec2(16.0,26.0);
	vec2 b = rotate_point(uv-vec2(0.23,0.30),0.27)*vec2(11.0,18.0);
	wheel += blue*bell(length(a))*0.7 + vec3(1.0,0.73,0.6)*bell(length(a)*3.8);
	wheel += (rose+blue*0.24)*bell(length(b))*(0.8+cloud+lace+0.43*arms(b));
	wheel += vec3(1.0,0.7,0.5)*bell(length(b)*4.4);
	return wheel;
}

vec3 nursery(vec2 p, float cloud, float lace) {
	float r = length(p);
	float filaments = bell((cloud+0.34*lace)*5.5);
	vec3 light;
	if (shape == ORION) {
		float veil = p.x+0.23+0.33*p.y+0.44*cloud;
		light = mix(blue,rose,smoothstep(-0.36,0.38,p.x+cloud))*(0.65+cloud+0.4*lace);
		light += gold*(filaments*0.36+1.3*bell(r*3.7));
		light *= smoothstep(-0.48,0.04,veil);
		light += rose*bell(length(p-vec2(-0.24,-0.52))*9.0);
	} else {
		vec2 q = p-vec2(0.13,0.24);
		float tendrils = sin(9.0*atan(q.y,q.x+0.00001)+cloud*5.0+length(q)*6.0);
		light = mix(vec3(0.22,0.54,0.78),gold,0.5+cloud)*(0.33+lace+0.5*filaments);
		light *= 0.7+0.34*tendrils;
		light += blue*(1.0+cloud)*bell(length(q)*3.7);
	}
	return light*(1.0-smoothstep(0.3,1.1,r+cloud*0.28));
}

void fragment() {
	vec2 p = centered(UV);
	vec2 flow = turbulence(p*4.3 + 0.014*clock);
	vec2 knots = turbulence(p*23.0 + flow*2.7);
	float lace = turbulence(p*91.0 + knots*3.0).x;
	float cloud = flow.y*0.64 + knots.y*0.72;
	vec2 warp = flow*0.041 + knots*0.016;
	vec3 light;
	if (shape <= PINWHEEL) light = spiral(UV,p+warp,cloud,lace);
	else if (shape <= CIGAR) light = edge_on(p+warp*0.14,cloud,lace);
	else if (shape == CARTWHEEL) light = cartwheel(UV,p+warp,cloud,lace);
	else light = nursery(p+warp,cloud,lace);
	vec2 edge = smoothstep(vec2(0.0),vec2(0.09),min(UV,1.0-UV));
	ALBEDO = max(light,vec3(0.0));
	ALPHA = edge.x*edge.y*brightness;
}
