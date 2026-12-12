shader_type spatial;
// The Whale's water beam (whale_boss.gd's second phase): a torrent of
// water rushing out along a tube, its middle bright and white, its sides
// a deep clear blue, streaks of foam spiralling down it. On a cylinder:
// UV.x round it, UV.y along it.
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;

uniform vec3 core_colour : source_color = vec3(0.92, 0.99, 1.0);
uniform vec3 edge_colour : source_color = vec3(0.1, 0.55, 0.95);
// How long the beam is (m: the streaks keep their size), how fast the
// water rushes (m/s), and how strong it is (0 a faint aim line, 1 full).
uniform float beam_length = 100.0;
uniform float flow = 140.0;
uniform float power = 1.0;
uniform float opacity = 0.9;

void fragment() {
	float along = UV.y * beam_length;
	float around = UV.x * TAU;
	// (Foam streaks twisting down it, rushing away from the mouth.)
	float rush = (along - TIME * flow) / 9.0;
	float streak = sin(around * 5.0 + rush * 2.0 + sin(rush * 0.7 + TIME * 4.0) * 1.5) * 0.5 + 0.5;
	streak = smoothstep(0.55, 1.0, streak);
	// Its edge seen side on: deep blue; its middle: white.
	float rim = 1.0 - abs(dot(normalize(NORMAL), normalize(VIEW)));
	vec3 colour = mix(core_colour, edge_colour, smoothstep(0.1, 0.85, rim));
	colour = mix(colour, vec3(1.0), streak * 0.6);
	ALBEDO = colour;
	ALPHA = opacity * power * mix(1.0, 0.45, rim) * (0.8 + 0.2 * streak);
}
