shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never;

uniform float radius = 40.0;
uniform vec4 gas_color : source_color = vec4(0.5, 0.92, 0.2, 0.6);

varying vec3 wpos;

void vertex() {
	wpos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float d = length(wpos.xz);
	if (d < radius || max(abs(wpos.x), abs(wpos.z)) > 25.2) {
		discard;
	}
	float edge = smoothstep(radius, radius + 2.0, d);
	float pulse = 0.5 + 0.5 * sin(TIME * 2.0 + d * 0.7);
	float rim = 1.0 - smoothstep(0.0, 0.7, d - radius);
	vec3 col = gas_color.rgb * (0.82 + 0.18 * pulse) + vec3(rim * 0.35);
	ALBEDO = col;
	ALPHA = gas_color.a * (0.55 + 0.45 * edge);
}
