shader_type canvas_item;

uniform float parlama : hint_range(0.0, 1.0) = 0.0;
uniform vec4 parlama_renk : source_color = vec4(1.0, 0.96, 0.85, 1.0);

void fragment() {
	vec4 c = texture(TEXTURE, UV) * COLOR;
	c.rgb = mix(c.rgb, parlama_renk.rgb, parlama);
	COLOR = c;
}
