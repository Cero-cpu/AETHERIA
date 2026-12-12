shader_type canvas_item;
// Perspectiva atmosferica para las capas lejanas del parallax: desatura y funde con una
// niebla violeta oscura para que no se confundan con los arboles jugables.
uniform vec4 niebla : source_color = vec4(0.13, 0.12, 0.26, 1.0);
uniform float cantidad : hint_range(0.0, 1.0) = 0.45;
uniform float desaturar : hint_range(0.0, 1.0) = 0.5;
uniform float oscurecer : hint_range(0.0, 1.0) = 0.15;
// Desvanece el borde superior de la capa (0 = sin degradado) para evitar cortes rectos.
uniform float fundido_alto : hint_range(0.0, 0.5) = 0.0;

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float g = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	vec3 c = mix(t.rgb, vec3(g), desaturar);
	c = mix(c, niebla.rgb, cantidad) * (1.0 - oscurecer);
	COLOR = vec4(c * COLOR.rgb, t.a * COLOR.a);
}
