shader_type canvas_item;

uniform float vignette_intensity : hint_range(0.0, 1.0) = 0.45;
uniform float vignette_softness : hint_range(0.1, 1.0) = 0.55;
uniform vec4 tint_color : source_color = vec4(0.04, 0.05, 0.1, 1.0);
uniform float flicker_amount : hint_range(0.0, 0.25) = 0.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv) * 1.4142;
	float vig = smoothstep(1.0 - vignette_softness, 1.0, dist) * vignette_intensity;
	float flicker = 1.0 - (flicker_amount * (0.5 + 0.5 * sin(TIME * 11.3) * cos(TIME * 4.7)));
	COLOR = vec4(tint_color.rgb, clamp(vig * flicker, 0.0, 0.9));
}
