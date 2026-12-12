shader_type canvas_item;
// Capas del Velo: mapa de degradado índigo→violeta→plata, glitch por bandas,
// aberración cromática plateada, desintegración final y destello de golpe.

uniform vec4 marco = vec4(0.0, 0.0, 1.0, 1.0); // límites UV del cuadro actual (x, y, ancho, alto)
uniform vec4 c_sombra : source_color = vec4(0.07, 0.05, 0.22, 1.0);
uniform vec4 c_violeta : source_color = vec4(0.42, 0.30, 0.80, 1.0);
uniform vec4 c_plata : source_color = vec4(0.79, 0.83, 0.88, 1.0);
uniform vec4 c_lavanda : source_color = vec4(0.80, 0.72, 1.0, 1.0);
uniform float fuerza_mapa : hint_range(0.0, 1.0) = 0.9;
uniform float glitch : hint_range(0.0, 1.0) = 0.35;
uniform float amplitud_px = 5.0;
uniform float aberracion_px = 3.0;
uniform float bandas : hint_range(0.0, 1.0) = 0.25;
uniform float energia : hint_range(0.0, 2.0) = 0.0;
uniform float destello : hint_range(0.0, 1.0) = 0.0;
uniform float desintegrar : hint_range(0.0, 1.0) = 0.0;
uniform float alfa_capa : hint_range(0.0, 1.0) = 1.0;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

bool dentro(vec2 uv) {
	return uv.x >= marco.x && uv.x <= marco.x + marco.z && uv.y >= marco.y && uv.y <= marco.y + marco.w;
}
#define MUESTRA(uv_) (dentro(uv_) ? texture(TEXTURE, uv_) : vec4(0.0))

void fragment() {
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec2 uv = UV;
	float fila = floor(uv.y / (px.y * 2.0));
	float paso = floor(TIME * 9.0);
	// glitch: desplaza filas completas
	float r = hash(vec2(fila, paso));
	float activo = step(1.0 - glitch * 0.35, r);
	float barrido = smoothstep(0.0, 0.03, abs(fract(TIME * 0.27 + marco.y) - (uv.y - marco.y) / marco.w));
	float desp = (hash(vec2(fila, paso + 7.0)) - 0.5) * 2.0 * amplitud_px * activo;
	desp += (1.0 - barrido) * amplitud_px * 1.4 * (0.5 + 0.5 * sin(TIME * 40.0)) * step(0.15, glitch);
	uv.x += desp * px.x;

	vec4 t0 = MUESTRA(uv);
	vec2 ab = vec2(aberracion_px * (1.0 + energia * 0.5) * px.x, 0.0);
	float aR = MUESTRA(uv + ab).a;
	float aB = MUESTRA(uv - ab).a;

	float lum = dot(t0.rgb, vec3(0.299, 0.587, 0.114));
	float sat = max(t0.r, max(t0.g, t0.b)) - min(t0.r, min(t0.g, t0.b));
	float k = clamp(lum * 1.35, 0.0, 1.0);
	vec3 grad = k < 0.5 ? mix(c_sombra.rgb, c_violeta.rgb, k * 2.0) : mix(c_violeta.rgb, c_plata.rgb, (k - 0.5) * 2.0);
	vec3 base = mix(t0.rgb, grad, fuerza_mapa);
	float cristal = smoothstep(0.18, 0.4, sat);
	base = mix(base, c_lavanda.rgb * (1.5 + 0.5 * sin(TIME * 3.0)), cristal * (0.75 + energia * 0.25));
	// grietas de energía: realce de bordes claros pulsante
	base += c_lavanda.rgb * energia * 0.18 * smoothstep(0.55, 0.9, lum) * (0.6 + 0.4 * sin(TIME * 5.0 + uv.y * 90.0));

	// bandas horizontales (capas superpuestas)
	float b = step(0.5, fract((uv.y - marco.y) / (px.y * 6.0) * 0.5 + TIME * 0.6));
	base *= 1.0 - bandas * 0.5 * b;
	base += c_plata.rgb * bandas * 0.15 * (1.0 - b) * t0.a;

	vec3 franja_plata = c_plata.rgb * 1.3 * max(aR - t0.a, 0.0);
	vec3 franja_violeta = c_violeta.rgb * 1.4 * max(aB - t0.a, 0.0);
	vec3 col = base * t0.a + franja_plata + franja_violeta;
	float a = max(t0.a, max(aR, aB) * 0.85);

	// desintegración de arriba abajo con borde plateado
	if (desintegrar > 0.0) {
		vec2 f = vec2((UV.x - marco.x) / marco.z, (UV.y - marco.y) / marco.w);
		float n = hash(floor(f * vec2(60.0, 60.0)));
		float d = (1.0 - f.y) * 0.55 + n * 0.45;
		float lim = desintegrar * 1.15;
		if (d < lim) a = 0.0;
		float borde = smoothstep(lim + 0.10, lim, d) * step(lim, d);
		col = mix(col, c_plata.rgb * 2.0, borde);
	}
	col = mix(col, vec3(1.0), destello);
	COLOR = vec4(col, a * alfa_capa);
}
