shader_type canvas_item;
// 몸이 위에서부터 먹으로 풀려 아래로 흘러내린다. gone이 0이면 그대로, 1이면 다 풀렸다.

uniform float gone : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D blot : repeat_enable, filter_linear;

void fragment() {
	float grain = texture(blot, UV * vec2(2.2, 0.7)).r;
	float line = mix(0.06, 1.05, gone) + (grain - 0.5) * 0.34;      // 여기보다 위는 이미 풀렸다
	float near = smoothstep(line + 0.30, line, UV.y) * smoothstep(0.0, 0.08, gone);
	vec2 at = UV;
	at.y -= near * near * 0.10;      // 풀리기 직전에 아래로 처진다
	at.x += near * (grain - 0.5) * 0.06;
	vec4 ink = texture(TEXTURE, at);
	ink.rgb = mix(ink.rgb, vec3(0.055, 0.05, 0.06), max(near, 0.35 * smoothstep(0.0, 0.1, gone)));
	ink.a *= smoothstep(line - 0.02, line + 0.03, UV.y);
	COLOR = ink;
}
