shader_type canvas_item;
// Recorta una textura (un solo quad) a un circulo con borde suave.
void fragment() {
	float d = distance(UV, vec2(0.5));
	COLOR.a *= smoothstep(0.5, 0.47, d);
}
