shader_type canvas_item;
// Перекраска под цвет анте: яркость (светотень) остаётся, оттенок берётся из tint.

uniform vec4 tint : source_color = vec4(1.0);
// 0 — исходные цвета, 1 — полностью в оттенке tint.
uniform float amount : hint_range(0.0, 1.0) = 0.6;

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	vec3 w = vec3(0.299, 0.587, 0.114);
	float lum = dot(c.rgb, w);
	vec3 col = clamp(tint.rgb * (lum / max(dot(tint.rgb, w), 0.001)), 0.0, 1.0);
	COLOR = vec4(mix(c.rgb, col, amount), c.a);
}