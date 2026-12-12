shader_type canvas_item;
// Barrera protectora sobre la plaza: cúpula translúcida que se disuelve (progreso 0 -> 1).
uniform float progreso : hint_range(0.0, 1.0) = 0.0;
uniform vec4 color_borde : source_color = vec4(0.82, 0.74, 1.0, 1.0);
uniform vec4 color_relleno : source_color = vec4(0.45, 0.3, 0.85, 0.2);

float hash(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 d = (UV - vec2(0.5, 1.0)) / vec2(0.5, 1.0);
	float r = length(d);
	float dentro = 1.0 - smoothstep(0.97, 1.0, r);
	float borde = smoothstep(0.9, 0.985, r) * dentro;
	float brillo = noise(UV * vec2(70.0, 16.0) + vec2(TIME * 0.4, 0.0));
	float k = noise(UV * vec2(90.0, 24.0));
	float vivo = step(progreso, k);
	float canto = (1.0 - step(progreso + 0.07, k)) * vivo;
	vec3 col = color_relleno.rgb * (0.7 + 0.5 * brillo) + color_borde.rgb * borde;
	float a = (color_relleno.a * (0.6 + 0.8 * brillo) * dentro * (0.3 + 0.7 * r) + borde * 0.55) * vivo;
	canto *= step(0.001, progreso);
	col = mix(col, vec3(1.0, 0.97, 1.0), canto);
	a = max(a, canto * dentro);
	COLOR = vec4(col, a);
}
