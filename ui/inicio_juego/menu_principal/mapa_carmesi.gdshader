shader_type canvas_item;
// Convierte lo que hay detrás (el fondo del abismo) en una rampa monocroma carmesí según su brillo.
uniform sampler2D pantalla : hint_screen_texture, filter_nearest;
uniform float contraste = 2.1;
uniform vec4 c0 : source_color = vec4(0.035, 0.004, 0.012, 1.0);
uniform vec4 c1 : source_color = vec4(0.20, 0.015, 0.035, 1.0);
uniform vec4 c2 : source_color = vec4(0.52, 0.03, 0.07, 1.0);
uniform vec4 c3 : source_color = vec4(0.74, 0.06, 0.12, 1.0);
uniform vec4 c4 : source_color = vec4(0.96, 0.30, 0.34, 1.0);

void fragment() {
	vec3 s = texture(pantalla, SCREEN_UV).rgb;
	float l = clamp(dot(s, vec3(0.3, 0.5, 0.2)) * contraste, 0.0, 1.0);
	vec3 c;
	if (l < 0.25) c = mix(c0.rgb, c1.rgb, l / 0.25);
	else if (l < 0.5) c = mix(c1.rgb, c2.rgb, (l - 0.25) / 0.25);
	else if (l < 0.75) c = mix(c2.rgb, c3.rgb, (l - 0.5) / 0.25);
	else c = mix(c3.rgb, c4.rgb, (l - 0.75) / 0.25);
	COLOR = vec4(c, 1.0);
}
