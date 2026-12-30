shader_type canvas_item;
// Ilustraciones de 1024x576, 480x270 o 448x252 a cualquier tamaño de ventana: cada pixel del
// dibujo queda nítido y solo se mezcla el borde, así no salen pixeles de
// distinto ancho cuando la escala no es entera.

uniform sampler2D art : source_color, filter_linear, repeat_disable;
uniform vec2 frames = vec2(4.0, 2.0);

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	vec2 size = vec2(textureSize(art, 0));
	vec2 px = UV * size;
	vec2 scale = max(1.0 / max(fwidth(px), vec2(0.0001)), vec2(1.0));
	vec2 edge = 0.5 - 0.5 / scale;
	vec2 d = fract(px) - 0.5;
	vec2 p = floor(px) + (d - clamp(d, -edge, edge)) * scale + 0.5;
	// sin tomar color del cuadro vecino
	vec2 cell = size / frames;
	vec2 origin = floor(px / cell) * cell;
	p = clamp(p, origin + 0.5, origin + cell - 0.5);
	COLOR = vec4(texture(art, p / size).rgb, 1.0) * tint;
}
