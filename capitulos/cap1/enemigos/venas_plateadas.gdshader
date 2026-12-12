shader_type canvas_item;

// Corrupción del Velo: desatura, marca venas plateadas que pulsan y (opcional)
// vacía los ojos. Pensado como CAPA SUPERIOR sobre el sprite original
// (ver venas_overlay.gd): solo escribe sobre píxeles opacos y deja pasar el
// destello de golpe del enemigo cuando se oculta la capa.
// Todo se cuantiza a la rejilla de texels para respetar el pixel art.

uniform float intensidad : hint_range(0.0, 1.0) = 0.6;
uniform vec4 color_vena : source_color = vec4(0.788, 0.827, 0.878, 1.0); // #C9D3E0
uniform float desaturacion : hint_range(0.0, 1.0) = 0.4;
uniform float velocidad_pulso : hint_range(0.0, 8.0) = 2.0;
uniform float oscurecer_ojos : hint_range(0.0, 1.0) = 0.0;
uniform vec2 ojos_pos = vec2(0.0, -40.0);   // posición local (texels) de los ojos
uniform float ojos_radio = 14.0;            // radio en texels
uniform float escala_vena : hint_range(0.02, 1.0) = 0.045; // frecuencia del ruido por texel
uniform float grosor_vena : hint_range(0.01, 0.5) = 0.05;
uniform float flip = 1.0;                   // -1 si el sprite está espejado

varying vec2 lp;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
			mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p = p * 2.03 + vec2(17.1, 9.7);
		a *= 0.5;
	}
	return v;
}

void vertex() {
	lp = VERTEX;
}

void fragment() {
	// Muestreo cuantizado al centro del texel
	vec2 ps = TEXTURE_PIXEL_SIZE;
	vec2 uvq = (floor(UV / ps) + 0.5) * ps;
	vec4 tex = texture(TEXTURE, uvq);
	if (tex.a < 0.05) {
		COLOR = vec4(0.0);
	} else {
		vec2 tp = floor(lp); // texel local

		// Desaturación hacia un gris azulado (encaja con el índigo del juego)
		float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		vec3 gris = vec3(lum) * vec3(0.86, 0.88, 1.0);

		// Venas: ruido "ridged" (bordes marcados) con fase que viaja => pulso
		float n = fbm(tp * escala_vena);
		float cresta = 1.0 - abs(n * 2.0 - 1.0);
		float pulso = 0.55 + 0.45 * sin(TIME * velocidad_pulso + n * 12.0);
		float umbral = 1.0 - grosor_vena * (0.6 + 0.8 * intensidad);
		float vena = step(umbral, cresta) * step(0.12, intensidad) ;
		float brillo = mix(0.55, 1.0, pulso);
		vec3 col_vena = color_vena.rgb * brillo + vec3(0.0, 0.0, 0.06) * (1.0 - brillo);

		// Ojos vacíos: oscurece píxeles claros cerca de la posición de ojos
		vec2 op = vec2(ojos_pos.x * flip, ojos_pos.y);
		float d = distance(tp, op);
		float en_ojos = step(d, ojos_radio) * step(0.42, lum) * oscurecer_ojos;

		vec3 rgb = gris;
		float a = tex.a * desaturacion;
		rgb = mix(rgb, col_vena, vena);
		a = max(a, tex.a * vena * clamp(intensidad * 1.6, 0.0, 1.0));
		rgb = mix(rgb, vec3(0.04, 0.03, 0.10), en_ojos);
		a = max(a, tex.a * en_ojos);
		COLOR = vec4(rgb, a);
	}
}
