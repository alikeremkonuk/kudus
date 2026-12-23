shader_type canvas_item;

uniform vec4 tint : source_color = vec4(1.0, 0.68, 0.25, 0.28);
uniform float hiz = 3.2;

void fragment() {
	vec2 uv = UV - vec2(0.5);
	float dist = length(uv) * 2.0;
	float titreme = 0.88 + 0.12 * sin(TIME * hiz + sin(TIME * hiz * 2.3));
	float mask = smoothstep(1.0, 0.0, dist) * titreme;
	COLOR = vec4(tint.rgb, tint.a * mask * mask);
}
