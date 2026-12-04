shader_type canvas_item;
// Затемнение экрана обучения с «окном» вокруг того, о чём рассказывает наставник,
// и пульсирующей золотой рамкой по краю окна.

uniform vec2 rect_size = vec2(1280.0, 720.0);
// Окно: x, y, ширина, высота (в пикселях этого ColorRect). Ширина 0 — окна нет.
uniform vec4 hole = vec4(0.0);
uniform float radius = 14.0;
uniform float dim = 0.68;
uniform vec3 ring_color = vec3(1.0, 0.82, 0.3);

float sd_round_box(vec2 p, vec2 b, float r) {
	vec2 q = abs(p) - b + vec2(r);
	return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void fragment() {
	vec2 px = UV * rect_size;
	vec3 col = vec3(0.02, 0.01, 0.05);
	float a = dim;
	if (hole.z > 1.0 && hole.w > 1.0) {
		vec2 c = hole.xy + hole.zw * 0.5;
		float d = sd_round_box(px - c, hole.zw * 0.5, min(radius, min(hole.z, hole.w) * 0.5));
		a = dim * smoothstep(0.0, 8.0, d);
		float pulse = 0.65 + 0.35 * sin(TIME * 4.0);
		float ring = (1.0 - smoothstep(0.0, 2.5, abs(d - 3.0))) * pulse;
		col = mix(col, ring_color, ring);
		a = max(a, ring);
	}
	COLOR = vec4(col, a);
}
