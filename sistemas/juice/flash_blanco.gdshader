shader_type canvas_item;
// Flash blanco al recibir daño. `flash` 0 = normal, 1 = silueta blanca.
uniform float flash : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	COLOR.rgb = mix(COLOR.rgb, vec3(1.0), flash);
}
