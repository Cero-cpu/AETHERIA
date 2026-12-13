// Utilidades para que un shader se vea pixel art.
// uso:  #include "res://sistemas/juice/pixelar.gdshaderinc"
//   vec2 uv = pixelar_uv(UV, celdas);      // celdas = nº de píxeles del efecto a lo ancho / alto
//   COLOR = posterizar(COLOR, 5.0);        // colores por canal + borde duro (sin degradados suaves)

vec2 pixelar_uv(vec2 uv, vec2 celdas) {
	return (floor(uv * celdas) + 0.5) / celdas;
}

vec4 posterizar(vec4 c, float niveles) {
	c.rgb = floor(c.rgb * niveles + 0.5) / niveles;
	c.a = step(0.4, c.a);
	return c;
}
