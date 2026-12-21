shader_type spatial;
render_mode unshaded;
// Toon-Look wie toon.gdshader, aber mit Textur (fuer importierte Modelle)

uniform sampler2D tex : source_color, filter_linear_mipmap, repeat_disable;
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float bright = 1.18;
uniform float rim_power = 2.4;
uniform float rim_amount = 0.2;
uniform vec3 light_dir = vec3(-0.42, 0.82, 0.38);
uniform vec3 shade_tint : source_color = vec3(0.62, 0.58, 0.84);

varying vec3 wn;

void vertex() {
	wn = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec3 N = normalize(wn);
	vec3 L = normalize(light_dir);
	float d = dot(N, L);
	float band = smoothstep(-0.1, 0.22, d) * 0.5 + smoothstep(0.38, 0.7, d) * 0.5;
	vec3 base = texture(tex, UV).rgb * bright;
	vec3 shadow = base * shade_tint;
	vec3 lit = base * vec3(1.07, 1.04, 0.97);
	vec3 col = mix(shadow, lit, band);
	col *= 0.93 + 0.13 * N.y;
	vec3 V = normalize(VIEW);
	vec3 Nv = normalize(NORMAL);
	float rim = pow(1.0 - clamp(dot(Nv, V), 0.0, 1.0), rim_power);
	col += vec3(rim) * rim_amount * (0.5 + 0.5 * band);
	ALBEDO = mix(col, vec3(1.0), flash);
}
