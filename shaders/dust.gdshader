shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled;

uniform vec3 velocity;
varying float fade;

void vertex() {
	vec3 pos = MODELVIEW_MATRIX[3].xyz;
	vec3 travel = (VIEW_MATRIX * vec4(velocity, 0.0)).xyz;
	float distance_to_eye = max(-pos.z, 0.1);
	// A short projected trail points back along the actual camera path.
	vec2 trail = travel.xy + travel.z * pos.xy / distance_to_eye;
	vec2 tangent = normalize(trail + vec2(0.0001));
	vec2 side = vec2(-tangent.y, tangent.x);
	float width = 0.003*distance_to_eye + 0.008;
	pos.xy += side*VERTEX.x*width + tangent*VERTEX.y*(width + length(trail)*0.011);
	POSITION = PROJECTION_MATRIX * vec4(pos, 1.0);
	fade = smoothstep(0.4, 2.0, distance_to_eye)*(1.0-smoothstep(7.0, 28.0, distance_to_eye));
	fade *= smoothstep(0.0, 13.0, length(velocity));
}

void fragment() {
	ALBEDO = vec3(0.68, 0.82, 1.0);
	ALPHA = 0.72 * fade * (1.0-smoothstep(0.0, 0.5, length(UV-0.5)));
}
