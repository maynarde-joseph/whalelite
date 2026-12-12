// The sea's surface seen from below: a bright, rippling ceiling of light
// (and from above, while breaching, a sheet of blue).
shader_type spatial;
render_mode cull_disabled, unshaded, blend_mix, depth_draw_never, shadows_disabled;

uniform vec3 light_colour : source_color = vec3(0.75, 0.95, 1.0);
uniform vec3 top_colour : source_color = vec3(0.1, 0.4, 0.6);

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = world.xz * 0.06;
	float r = sin(p.x * 3.0 + TIME * 0.8) * sin(p.y * 2.6 - TIME * 0.6) + sin((p.x - p.y) * 5.0 + TIME);
	float bright = 0.55 + 0.25 * r;
	if (FRONT_FACING) {
		ALBEDO = top_colour * (0.8 + 0.2 * r);
		ALPHA = 0.85;
	} else {
		ALBEDO = light_colour * bright;
		ALPHA = 0.55 + 0.25 * r;
	}
}
