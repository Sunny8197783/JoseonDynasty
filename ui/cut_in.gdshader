shader_type canvas_item;
// 화면의 색을 빼 흑백의 수묵화로 만든다. much는 빠진 정도(0~1)

uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float much = 0.0;

void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float light = dot(seen, vec3(0.30, 0.59, 0.11));
	light = smoothstep(0.05, 0.92, light);
	vec3 paper = mix(vec3(0.10, 0.09, 0.105), vec3(0.945, 0.918, 0.86), light);
	COLOR = vec4(mix(seen, mix(paper, vec3(0.945, 0.918, 0.86), 0.18), much), 1.0);
}
