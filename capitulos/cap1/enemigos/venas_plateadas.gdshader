shader_type canvas_item;

// Corrupción del Velo (capa superior, ver venas_overlay.gd). Sin ruido continuo:
//  1) grado de color posterizado (gris-violeta frío, luces plateadas)
//  2) cristalización: parches angulosos de cristal plata anclados a coordenadas
//     locales del sprite (hombro, espalda, mejilla...), con faceta clara/oscura,
//     borde claro y contorno de sombra; crecen con `intensidad`
//  3) glitch: bandas de 1-2 texels que se desplazan 1 texel de forma intermitente
//     + borde de luz que pulsa en pasos
//  4) ojos: brillo plata (o vacíos si `oscurecer_ojos`)
// Todo cuantizado a la rejilla de texels. Solo escribe sobre píxeles opacos.

uniform float intensidad : hint_range(0.0, 1.0) = 0.6;
uniform vec4 color_vena : source_color = vec4(0.788, 0.827, 0.878, 1.0); // plata #C9D3E0
uniform float desaturacion : hint_range(0.0, 1.0) = 0.4;
uniform float velocidad_pulso : hint_range(0.0, 8.0) = 2.0;
uniform float oscurecer_ojos : hint_range(0.0, 1.0) = 0.0;
uniform float brillo_ojos : hint_range(0.0, 1.0) = 0.0;
uniform vec2 ojos_pos = vec2(0.0, -40.0);   // posición local (texels) de los ojos
uniform float ojos_radio = 14.0;            // radio en texels
uniform float escala_vena : hint_range(0.02, 1.0) = 0.045; // (compat) sin uso
uniform float grosor_vena : hint_range(0.01, 0.5) = 0.05;  // (compat) sin uso
uniform float escala_cristal : hint_range(0.1, 4.0) = 1.0; // 1 = sprite de ~240 texels (goblin); menor para sprites chicos
uniform float flip = 1.0;                   // -1 si el sprite está espejado

varying vec2 lp;

const vec3 INDIGO = vec3(0.078, 0.047, 0.161);   // #140c29
const vec3 VIOLETA = vec3(0.549, 0.278, 0.851);  // #8c47d9
const vec3 LAVANDA = vec3(0.643, 0.549, 0.941);  // #a48cf0

// Cristales: x, y (texels locales), tamaño, ángulo; umbral de intensidad aparte
const int N = 9;
const vec4 CR[9] = vec4[](
	vec4(30.0, -50.0, 15.0, 0.5),    // hombro
	vec4(-30.0, -34.0, 12.0, -0.6),  // espalda
	vec4(18.0, -54.0, 6.0, 0.9),     // mejilla
	vec4(-6.0, -4.0, 14.0, 0.2),     // pecho/torso
	vec4(30.0, 8.0, 9.0, -0.4),      // costado
	vec4(-24.0, 44.0, 12.0, 0.7),    // muslo
	vec4(24.0, 62.0, 10.0, -0.3),    // pierna
	vec4(-44.0, -2.0, 8.0, 0.9),     // brazo
	vec4(8.0, 28.0, 8.0, -0.8)       // cadera
);
const float TH[9] = float[](0.15, 0.2, 0.3, 0.4, 0.5, 0.6, 0.7, 0.8, 0.9);

float h11(float x) {
	return fract(sin(x * 127.1 + 311.7) * 43758.5453);
}

void vertex() {
	lp = VERTEX;
}

// Valor de forma de un cristal: <1 dentro. Punta arriba, base más ancha.
float forma(vec2 p, vec4 c, float k) {
	vec2 d = p - c.xy;
	float s = sin(c.w), co = cos(c.w);
	vec2 q = vec2(co * d.x + s * d.y, -s * d.x + co * d.y);
	float sz = c.z * k;
	float arriba = max(-q.y, 0.0) * 0.55;
	float abajo = max(q.y, 0.0) * 1.7;
	return (abs(q.x) * 1.35 + arriba + abajo) / sz;
}

vec3 rampa(float l) {
	// 4 niveles: sombra índigo, gris-violeta, lavanda apagado, plata
	float q = floor(clamp(l, 0.0, 0.999) * 4.0);
	if (q < 1.0) return mix(INDIGO, VIOLETA, 0.12);
	if (q < 2.0) return mix(INDIGO, LAVANDA, 0.34);
	if (q < 3.0) return mix(LAVANDA, color_vena.rgb, 0.45);
	return color_vena.rgb;
}

void fragment() {
	vec2 ps = TEXTURE_PIXEL_SIZE;
	vec2 uvq = (floor(UV / ps) + 0.5) * ps;
	vec2 tp = floor(lp);
	float t = TIME * velocidad_pulso;
	float paso = floor(t * 1.5);                 // ritmo lento de pulso, en pasos
	float pulso = floor(2.0 + 2.0 * sin(t * 0.9)) / 4.0; // 0..1 en 4 niveles

	// Glitch: banda de 2 texels que se desplaza 1 texel, solo a veces
	float ventana = floor(TIME * 7.0);
	float activo = step(0.86, h11(ventana)) * step(0.1, intensidad);
	float fila_g = floor(h11(ventana + 7.0) * 160.0) - 90.0;
	float en_banda = activo * step(abs(floor(tp.y * 0.5) * 2.0 - fila_g), 2.0);
	float dx = (h11(ventana + 3.0) > 0.5 ? 1.0 : -1.0) * ps.x;
	vec4 tex0 = texture(TEXTURE, uvq);
	vec4 tex1 = texture(TEXTURE, uvq + vec2(dx * en_banda, 0.0));

	if (tex0.a < 0.05 && tex1.a < 0.05) {
		COLOR = vec4(0.0);
	} else if (tex0.a < 0.05) {
		// texel "robado" por el desplazamiento: eco plata/violeta
		COLOR = vec4(mix(VIOLETA, color_vena.rgb, 0.5), 0.8);
	} else {
		vec4 tex = tex0;
		float lum = dot(tex.rgb, vec3(0.299, 0.587, 0.114));
		vec3 rgb = rampa(lum * 1.15);
		float a = tex.a * desaturacion;

		// Cristales
		vec2 pc = vec2(tp.x * flip, tp.y) / escala_cristal;
		float k = 0.6 + 0.4 * intensidad;
		for (int i = 0; i < N; i++) {
			if (intensidad >= TH[i]) {
				vec4 c = CR[i];
				float ph = float(i) * 1.7;
				float f = forma(pc, c, k);
				if (f < 1.0) {
					// facetas: izquierda clara, derecha sombreada (en espacio espejado)
					float lado = pc.x - c.x;
					vec3 col = lado < 0.0 ? mix(color_vena.rgb, vec3(1.0), 0.12) : mix(LAVANDA, VIOLETA, 0.55);
					// núcleo que brilla con pulso por pasos, desfasado por cristal
					float pc_ = floor(2.0 + 2.0 * sin(t * 0.9 + ph)) / 4.0;
					if (f < 0.42) col = mix(col, vec3(1.0), 0.25 + 0.55 * pc_);
					// borde claro superior
					if (f > 0.78 && pc.y - c.y < 0.0) col = vec3(0.93, 0.96, 1.0);
					rgb = col;
					a = tex.a;
				} else if (f < 1.0 + 1.6 / (c.z * k * escala_cristal)) {
					// contorno de sombra (1-2 texels) para despegar el cristal del cuerpo
					rgb = INDIGO;
					a = tex.a;
				}
			}
		}

		// Borde de luz pulsante en el contorno (opaco con vecino transparente)
		float v = texture(TEXTURE, uvq + vec2(ps.x, 0.0)).a * texture(TEXTURE, uvq - vec2(ps.x, 0.0)).a
				* texture(TEXTURE, uvq + vec2(0.0, ps.y)).a * texture(TEXTURE, uvq - vec2(0.0, ps.y)).a;
		float borde = step(v, 0.5) * step(0.1, intensidad);
		vec3 col_borde = mix(VIOLETA, color_vena.rgb, pulso);
		rgb = mix(rgb, col_borde, borde * 0.85);
		a = max(a, tex.a * borde * (0.55 + 0.4 * pulso));

		// Banda glitch: aclara los texels de la banda con tinte frío
		if (en_banda > 0.5) {
			rgb = mix(rgb, color_vena.rgb, 0.55);
			a = max(a, tex.a * 0.9);
		}

		// Ojos
		vec2 op = vec2(ojos_pos.x * flip, ojos_pos.y);
		float d = distance(tp, op);
		float cerca = step(d, ojos_radio);
		float vacio = cerca * step(0.42, lum) * oscurecer_ojos;
		float brillo = cerca * step(0.55, lum) * brillo_ojos * (1.0 - oscurecer_ojos);
		rgb = mix(rgb, vec3(0.04, 0.03, 0.10), vacio);
		a = max(a, tex.a * vacio);
		rgb = mix(rgb, vec3(0.95, 0.98, 1.0), brillo);
		a = max(a, tex.a * brillo);

		COLOR = vec4(rgb, a);
	}
}
