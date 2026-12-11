shader_type spatial;
render_mode unshaded;

varying vec3 wpos;

uniform vec3 col_a : source_color = vec3(0.47, 0.80, 0.32);
uniform vec3 col_b : source_color = vec3(0.42, 0.74, 0.28);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 g = floor(wpos.xz / 2.5);
	float c = mod(g.x + g.y, 2.0);
	vec3 col = mix(col_a, col_b, c);
	vec2 cell = floor(wpos.xz * 1.6);
	float h = hash(cell);
	if (h > 0.93) {
		col *= 0.93;
	}
	ALBEDO = col;
}
