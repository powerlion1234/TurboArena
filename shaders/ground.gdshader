shader_type spatial;
render_mode unshaded;
// Boden mit fünf Mustern: 0 Sand, 1 Moos und Pflaster, 2 Eisplatten, 3 Hafen-Asphalt, 4 Zuckerfliesen

varying vec3 wpos;

uniform vec3 col_a : source_color = vec3(0.47, 0.80, 0.32);
uniform vec3 col_b : source_color = vec3(0.42, 0.74, 0.28);
uniform vec3 col_c : source_color = vec3(0.3, 0.6, 0.2);
uniform int pattern = 0;
uniform float half_size = 25.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, f.x), mix(c, d, f.x), f.y);
}

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 p = wpos.xz;
	vec2 g = floor(p / 2.5);
	float chk = mod(g.x + g.y, 2.0);
	vec3 col = mix(col_a, col_b, chk);
	if (pattern == 0) {
		float n = vnoise(p * 0.22);
		float rip = sin(p.x * 0.55 + p.y * 0.25 + n * 6.0);
		col = mix(col, col_c, smoothstep(0.82, 0.95, rip) * 0.45);
		col = mix(col, col_c, smoothstep(0.6, 0.8, vnoise(p * 0.7 + 7.0)) * 0.25);
		float sp = hash(floor(p * 2.2));
		if (sp > 0.965) { col = col_c; }
	} else if (pattern == 1) {
		float n = vnoise(p * 0.3);
		col = mix(col, col_c * 0.75, smoothstep(0.55, 0.7, n) * 0.35);
		float path = smoothstep(0.58, 0.64, vnoise(p * 0.16 + 3.0));
		vec2 cell = fract(p * 0.9);
		float edge = step(cell.x, 0.07) + step(cell.y, 0.07);
		vec3 stone = mix(col_c, col_c * 0.82, hash(floor(p * 0.9)));
		stone = mix(stone, stone * 0.7, min(edge, 1.0));
		col = mix(col, stone, path);
		float tuft = hash(floor(p * 1.7));
		if (tuft > 0.95 && path < 0.5) { col = col_b * 0.8; }
	} else if (pattern == 2) {
		vec2 t = fract(p / 5.0);
		float line = step(t.x, 0.025) + step(t.y, 0.025);
		col = mix(col, col_c, min(line, 1.0) * 0.55);
		float shine = smoothstep(0.0, 0.1, fract((p.x + p.y) * 0.09)) * (1.0 - smoothstep(0.1, 0.16, fract((p.x + p.y) * 0.09)));
		col = mix(col, vec3(1.0), shine * 0.35);
		float cr = smoothstep(0.7, 0.74, vnoise(p * 0.5 + 11.0));
		col = mix(col, col_c, cr * 0.35);
	} else if (pattern == 3) {
		vec2 t = abs(fract(p / 5.0) - 0.5);
		float gl = smoothstep(0.485, 0.5, max(t.x, t.y));
		col = mix(col, col_c * 0.9, gl * 0.55);
		float stripe = step(abs(p.y), 0.12) * step(0.5, fract(p.x * 0.35));
		col = mix(col, vec3(0.95, 0.85, 0.3), stripe * 0.8);
		float stripe2 = step(abs(abs(p.y) - 11.0), 0.1) * step(0.5, fract(p.x * 0.35 + 0.25));
		col = mix(col, col_c, stripe2 * 0.6);
		float pd = hash(floor(p * 1.3));
		if (pd > 0.975) { col *= 0.8; }
	} else {
		vec2 c = fract(p / 2.5) - 0.5;
		float dotm = 1.0 - smoothstep(0.17, 0.2, length(c));
		col = mix(col, col_c, dotm * 0.5 * chk);
		float sw = sin(length(p) * 1.3) * 0.5 + 0.5;
		col = mix(col, col_c, smoothstep(0.96, 1.0, sw) * 0.18);
		float sprinkle = hash(floor(p * 3.0));
		if (sprinkle > 0.985) { col = vec3(1.0); }
	}
	float edge2 = smoothstep(half_size - 5.0, half_size + 1.0, max(abs(p.x), abs(p.y)));
	col *= 1.0 - edge2 * 0.22;
	ALBEDO = col;
}
