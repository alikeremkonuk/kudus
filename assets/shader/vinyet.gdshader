shader_type canvas_item;

uniform float yogunluk : hint_range(0.0, 1.0) = 0.32;
uniform float hasar_nabiz : hint_range(0.0, 1.0) = 0.0;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float r = length(uv * vec2(1.18, 1.0)) * 1.45;
	float kenar = smoothstep(0.45, 1.15, r);
	vec3 karanlik = vec3(0.06, 0.04, 0.05);
	vec3 kirmizi = vec3(0.68, 0.08, 0.06);
	float a_dark = kenar * yogunluk;
	float a_hit = smoothstep(0.32, 0.95, r) * hasar_nabiz * 0.72;
	vec3 col = mix(karanlik, kirmizi, clamp(a_hit * 2.0, 0.0, 1.0));
	COLOR = vec4(col, clamp(a_dark + a_hit, 0.0, 0.85));
}
