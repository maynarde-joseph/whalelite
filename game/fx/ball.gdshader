// A ball of water: a bright core, a clear rim.
shader_type spatial;
render_mode unshaded, blend_add, shadows_disabled, depth_draw_never;

uniform vec4 colour : source_color = vec4(0.4, 0.85, 1.0, 1.0);

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	ALBEDO = colour.rgb * (0.6 + 2.0 * pow(1.0 - rim, 3.0) + rim * 0.8);
}
