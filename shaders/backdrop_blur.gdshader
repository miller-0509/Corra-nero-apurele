shader_type canvas_item;
// Desenfoque gaussiano uniforme de fondo (backdrop blur) compatible con GL Compatibility (OpenGL 3.3).

uniform sampler2D screen_texture : hint_screen_texture, repeat_disable, filter_linear;
uniform float blur_radius : hint_range(0.0, 12.0) = 5.5;
uniform vec4 tint_color : source_color = vec4(0.05, 0.07, 0.11, 0.42);

void fragment() {
	vec2 px = SCREEN_PIXEL_SIZE * blur_radius;

	// Muestreo en anillo doble (13 puntos) para un desenfoque suave y uniforme.
	vec4 sum = texture(screen_texture, SCREEN_UV) * 0.20;

	// Anillo interior (4 muestras diagonales)
	sum += texture(screen_texture, SCREEN_UV + vec2( px.x,  px.y) * 0.65) * 0.10;
	sum += texture(screen_texture, SCREEN_UV + vec2(-px.x,  px.y) * 0.65) * 0.10;
	sum += texture(screen_texture, SCREEN_UV + vec2( px.x, -px.y) * 0.65) * 0.10;
	sum += texture(screen_texture, SCREEN_UV + vec2(-px.x, -px.y) * 0.65) * 0.10;

	// Anillo exterior (8 muestras radiales)
	sum += texture(screen_texture, SCREEN_UV + vec2( px.x * 1.4,  0.0)) * 0.05;
	sum += texture(screen_texture, SCREEN_UV + vec2(-px.x * 1.4,  0.0)) * 0.05;
	sum += texture(screen_texture, SCREEN_UV + vec2( 0.0,  px.y * 1.4)) * 0.05;
	sum += texture(screen_texture, SCREEN_UV + vec2( 0.0, -px.y * 1.4)) * 0.05;
	sum += texture(screen_texture, SCREEN_UV + vec2( px.x,  px.y) * 1.15) * 0.05;
	sum += texture(screen_texture, SCREEN_UV + vec2(-px.x,  px.y) * 1.15) * 0.05;
	sum += texture(screen_texture, SCREEN_UV + vec2( px.x, -px.y) * 1.15) * 0.05;
	sum += texture(screen_texture, SCREEN_UV + vec2(-px.x, -px.y) * 1.15) * 0.05;

	COLOR = vec4(mix(sum.rgb, tint_color.rgb, tint_color.a), 1.0);
}
