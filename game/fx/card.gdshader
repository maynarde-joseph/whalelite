// A sinking card: a glowing border the colour of its tier round a dark
// face, always turned to the camera.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled;

uniform vec4 tier : source_color = vec4(1.0, 0.8, 0.3, 1.0);
uniform vec4 face : source_color = vec4(0.05, 0.08, 0.14, 1.0);
uniform float shiny = 0.0;
uniform float blink = 0.0;

void vertex() {
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	MODELVIEW_MATRIX = MODELVIEW_MATRIX * mat4(vec4(length(MODEL_MATRIX[0].xyz), 0.0, 0.0, 0.0),
		vec4(0.0, length(MODEL_MATRIX[1].xyz), 0.0, 0.0), vec4(0.0, 0.0, length(MODEL_MATRIX[2].xyz), 0.0),
		vec4(0.0, 0.0, 0.0, 1.0));
}

void fragment() {
	vec2 e = min(UV, 1.0 - UV);
	float border = step(min(e.x, e.y * 1.4), 0.12);
	vec3 col = mix(face.rgb, tier.rgb * 2.2, border);
	if (shiny > 0.5) {
		col += 0.6 * vec3(0.5 + 0.5 * sin(TIME * 3.0 + UV.x * 9.0), 0.5 + 0.5 * sin(TIME * 3.0 + UV.y * 9.0 + 2.0), 1.0) * border;
	}
	float pulse = 1.0 + 0.25 * sin(TIME * 5.0);
	float b = blink > 0.5 ? step(0.5, fract(TIME * 4.0)) : 1.0;
	ALBEDO = col * pulse * mix(0.25, 1.0, b);
}
