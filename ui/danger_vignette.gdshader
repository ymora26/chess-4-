shader_type canvas_item;
// Красная пульсирующая виньетка по краям экрана: коронованный под ударом.

uniform float amount : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 d = abs(UV - 0.5) * 2.0;
	float edge = max(pow(d.x, 3.0), pow(d.y, 3.0)) * 0.6 + pow(length(UV - 0.5) * 1.35, 4.0) * 0.6;
	float pulse = 0.8 + 0.2 * sin(TIME * 5.0);
	COLOR = vec4(0.75, 0.02, 0.0, clamp(edge, 0.0, 1.0) * amount * pulse * 0.85);
}
