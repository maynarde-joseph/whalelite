// The seabed: sand heaved into dunes in the vertex shader, caustics of
// light rippling over it from the surface above.
shader_type spatial;

uniform vec3 sand : source_color = vec3(0.78, 0.66, 0.5);
uniform float caustic_strength = 0.6;
uniform float depth = 50.0;

varying vec3 world;

float wave(vec2 p) {
	return sin(p.x * 0.05) * cos(p.y * 0.04) * 3.0 + sin((p.x + p.y) * 0.13) * 0.8;
}

void vertex() {
	vec3 w = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	VERTEX.y += wave(w.xz);
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

float caustic(vec2 p, float t) {
	vec2 q = p * 0.12;
	float c = 0.0;
	for (int i = 0; i < 3; i++) {
		q += vec2(sin(q.y * 1.7 + t * 0.9), cos(q.x * 1.3 - t * 0.7));
		c += abs(sin(q.x + q.y));
	}
	return pow(1.0 - c / 3.0, 6.0);
}

void fragment() {
	float n = fract(sin(dot(floor(world.xz * 2.0), vec2(12.9898, 78.233))) * 43758.5453);
	ALBEDO = sand * (0.85 + 0.15 * n);
	ROUGHNESS = 1.0;
	float fall = clamp(1.4 - depth / 120.0, 0.15, 1.0);
	EMISSION = vec3(0.7, 0.9, 1.0) * caustic(world.xz, TIME) * caustic_strength * fall;
}
