shader_type canvas_item;
// 머리는 그대로 두고 옷자락과 머리카락만 물결친다. gone이 오르면 먹이 종이에 스며들듯 아래부터 사라진다.

uniform float beat = 0.0;
uniform float gone : hint_range(0.0, 1.0) = 0.0;
// 맞은 순간 온몸이 먹으로 물든다.
uniform float flash : hint_range(0.0, 1.0) = 0.0;
// 칼자국을 따라 두 동강 난 몸이 서로 미끄러진 거리와 칼자국 방향
uniform float slide = 0.0;
uniform vec2 line = vec2(1.0, 0.0);
const vec2 WAIST = vec2(0.5, 0.60);
// 옷자락이 나부끼는 정도. 걷는 귀신은 0
uniform float sway = 1.0;
uniform sampler2D blot : repeat_enable, filter_linear;

varying vec4 tint;

void vertex() {
	tint = COLOR;
}

void fragment() {
	float low = smoothstep(0.40, 0.88, UV.y);
	float back = smoothstep(0.52, 0.75, UV.x) * smoothstep(0.26, 0.45, UV.y);
	vec2 across = vec2(-line.y, line.x);
	float half_of = sign(dot(UV - WAIST, across) + 0.0001);
	vec2 at = UV - half_of * (across * slide * 0.42 - line * slide);
	float whole = slide > 0.0 ? smoothstep(0.0, 0.006, dot(at - WAIST, across) * half_of) : 1.0;
	at.x += sin(beat - UV.y * 13.0) * (0.022 * low + 0.007 * back) * sway;
	at.y += sin(beat * 1.3 - UV.x * 15.0) * 0.010 * max(low, back) * sway;
	vec4 ink = texture(TEXTURE, at);
	ink.a *= whole;
	float grain = texture(blot, UV * 1.7).r;
	float dry = grain * 0.55 + (1.0 - UV.y) * 0.62;
	float edge = gone * 1.35 - 0.12;
	ink.a *= smoothstep(edge - 0.03, edge + 0.05, dry);
	// 사라지는 가장자리는 젖은 먹처럼 짙다.
	float wet = step(0.001, gone) * (1.0 - smoothstep(edge + 0.02, edge + 0.18, dry));
	ink.rgb = mix(ink.rgb, vec3(0.06, 0.055, 0.065), wet);
	ink.rgb = mix(ink.rgb, vec3(0.06, 0.055, 0.065), flash);
	COLOR = ink * tint;
}
