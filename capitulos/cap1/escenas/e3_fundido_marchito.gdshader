shader_type canvas_item;
// Fundido horizontal: la capa solo se ve a la derecha de x_ini y llega a opaca en x_fin (coordenadas de mundo).
uniform float x_ini = 450.0;
uniform float x_fin = 1500.0;
varying float wx;

void vertex() {
	wx = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).x;
}

void fragment() {
	COLOR.a *= smoothstep(x_ini, x_fin, wx);
}
