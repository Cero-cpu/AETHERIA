shader_type canvas_item;
render_mode unshaded;
// Transición en iris estilo pixel art: un círculo que se cierra hasta negro (o se abre)
// centrado en un punto de pantalla. El borde avanza en bloques, nada de bordes suaves.

/// Centro del iris en píxeles del viewport (coordenadas de canvas).
uniform vec2 centro = vec2(576.0, 324.0);
/// Radio actual en píxeles del viewport; 0 = todo tapado, >= radio máximo = nada tapado.
uniform float radio = 2000.0;
/// Tamaño del viewport en píxeles (para convertir UV a coordenadas de canvas).
uniform vec2 tam_viewport = vec2(1152.0, 648.0);
/// Tamaño del bloque de pixel art, en píxeles del viewport.
uniform float bloque = 6.0;
/// Color del iris cerrado.
uniform vec4 color_iris : source_color = vec4(0.0, 0.0, 0.0, 1.0);
/// Anillo fino lavanda en el borde, para darle un toque de paleta (0 = sin anillo).
uniform float anillo = 0.0;
uniform vec4 color_anillo : source_color = vec4(0.643, 0.549, 0.941, 1.0);

void fragment() {
	vec2 p = UV * tam_viewport;
	// Se cuantiza a bloques: el borde del círculo queda en escalones de pixel art.
	vec2 b = (floor(p / bloque) + 0.5) * bloque;
	float d = distance(b, centro);
	if (d <= radio) {
		discard;
	}
	vec4 c = color_iris;
	if (anillo > 0.5 && d <= radio + bloque) {
		c = color_anillo;
	}
	COLOR = c;
}
