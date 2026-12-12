shader_type spatial;
render_mode diffuse_toon, specular_disabled;

uniform vec4 albedo : source_color = vec4(1.0);
uniform float flash : hint_range(0.0, 1.0) = 0.0;
uniform float rim_power = 2.5;

void fragment() {
	float rim = pow(1.0 - clamp(dot(normalize(NORMAL), normalize(VIEW)), 0.0, 1.0), rim_power);
	vec3 col = albedo.rgb + vec3(rim) * 0.16;
	ALBEDO = mix(col, vec3(1.0), flash);
	EMISSION = vec3(flash) * 0.6;
	ROUGHNESS = 1.0;
}
