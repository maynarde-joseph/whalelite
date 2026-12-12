// A fish conjured from water: see-through, glowing at its edges.
shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;

uniform vec4 colour : source_color = vec4(0.35, 0.8, 1.0, 1.0);
uniform float strength = 1.0;

void fragment() {
	float rim = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
	float ripple = 0.5 + 0.5 * sin(TIME * 6.0 + UV.y * 30.0);
	ALBEDO = colour.rgb * (0.25 + 1.6 * pow(rim, 2.0) + 0.15 * ripple) * strength;
}
