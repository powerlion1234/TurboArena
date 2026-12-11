shader_type spatial;
render_mode cull_front, unshaded;

// Outline fuer Kanten-Meshes (Boxen, Zylinder): Vertices werden vom Mittelpunkt aus nach aussen geschoben.
uniform vec4 outline_color : source_color = vec4(0.07, 0.04, 0.14, 1.0);
uniform float thickness = 0.04;

void vertex() {
	vec3 dir = VERTEX;
	if (length(dir) > 0.0001) {
		VERTEX += normalize(dir) * thickness * 1.6;
	}
}

void fragment() {
	ALBEDO = outline_color.rgb;
}
