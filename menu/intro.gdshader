shader_type canvas_item;
// 눈 아래 놓인 빈 종이에 먹 한 방울이 떨어져 번진다. 번진 먹이 스며든 자리는 비워서 아래의 메인 화면이 드러나게 한다.

uniform vec2 size = vec2(1280.0, 720.0);
uniform float clock = 0.0;
// 떨어지는 정도(0~1)와, 종이에 닿은 뒤의 시간(초)
uniform float fall = -1.0;
uniform float spread = -1.0;
uniform sampler2D paper : repeat_enable, filter_linear;
uniform sampler2D blot : repeat_enable, filter_linear;

const vec3 INK = vec3(0.075, 0.066, 0.078);

float hash(float n) {
	return fract(sin(n * 91.7) * 4375.5);
}

void fragment() {
	vec2 at = UV * size;
	vec2 center = size * vec2(0.5, 0.53);
	// 고개를 숙이고 보는 사람의 숨. 방울이 닿는 순간 살짝 울린다.
	vec2 sway = vec2(sin(clock * 0.9), cos(clock * 1.3)) * 3.0;
	sway.y += spread > 0.0 ? 7.0 * exp(-spread * 9.0) * cos(spread * 40.0) : 0.0;
	vec2 on_paper = at + sway;
	vec2 gap = on_paper - center;
	float far = length(gap);
	vec3 color = texture(paper, on_paper / 640.0).rgb;
	color *= 1.0 - 0.20 * smoothstep(0.35, 1.0, far / length(size) * 1.75);
	float shown = 1.0;

	if (spread < 0.0 && fall > 0.0) {
		float down = fall * fall;      // 떨어질수록 빨라진다
		float away = mix(0.085, 1.0, down);      // 눈에서 떨어진 거리. 처음에는 바로 눈앞이다
		// 종이에 모여드는 그림자
		vec2 shade = (gap - vec2(70.0, 44.0) * (1.0 - down)) * vec2(1.0, 1.25);
		color *= 1.0 - 0.42 * down * (1.0 - smoothstep(0.2, 1.0, length(shade) / mix(210.0, 26.0, down)));
		// 방울
		vec2 drop = gap - vec2(9.0, -34.0) * (1.0 / away - 1.0);
		drop.x *= 1.0 + 0.16 * smoothstep(0.0, 1.0, -drop.y * away / 26.0);
		float wide = 25.0 / away;
		float soft = mix(0.34, 0.05, smoothstep(0.0, 0.55, fall));
		float inside = 1.0 - smoothstep(1.0 - soft, 1.0 + soft, length(drop) / wide);
		vec2 light = drop / wide - vec2(-0.36, -0.40);
		float glint = 0.55 * (1.0 - smoothstep(0.05, 0.05 + soft + 0.16, length(light * vec2(1.0, 1.5))));
		color = mix(color, INK + glint * 0.55, inside * smoothstep(0.0, 0.12, fall));
	}

	if (spread >= 0.0) {
		float turn = atan(gap.y, gap.x) / TAU;
		float branch = texture(blot, vec2(turn, 0.13 + far / 5200.0)).r;
		float twig = texture(blot, vec2(turn * 3.0, 0.61 + far / 1500.0)).r;
		float grain = texture(blot, on_paper / 520.0).r;
		float vein = texture(blot, on_paper / 170.0).r;
		float reach = length(size) * 0.86;
		// 갈래를 지으며 나아가는 앞 가장자리
		float wild = smoothstep(20.0, 420.0, far);      // 막 떨어졌을 때는 둥글고, 번질수록 갈래가 진다
		float edge = far * (1.0 + ((0.5 - branch) * 0.85 + (0.5 - twig) * 0.42) * mix(0.35, 1.0, wild)) + (grain - 0.5) * mix(20.0, 130.0, wild) + (vein - 0.5) * mix(7.0, 44.0, wild);
		float front = 74.0 * (1.0 - exp(-spread * 26.0)) + reach * pow(clamp((spread - 0.10) / 1.75, 0.0, 1.0), 1.9);
		float ink = 1.0 - smoothstep(front - 3.0, front + 2.0, edge);
		// 앞서 스며드는 옅은 물기
		float damp = 1.0 - smoothstep(front, front * 1.16 + 26.0, edge);
		// 튄 방울
		for (int i = 0; i < 15; i++) {
			float n = float(i);
			float way = TAU * (n + hash(n)) / 15.0;
			float flung = (96.0 + 190.0 * hash(n + 20.0)) * (1.0 - exp(-spread * 20.0));
			vec2 to = gap - vec2(cos(way), sin(way) * 0.86) * flung;
			float along = dot(to, vec2(cos(way), sin(way)));
			float bead = length(to - vec2(cos(way), sin(way)) * along * 0.35);
			float round_of = 2.5 + 8.5 * hash(n + 40.0) * hash(n + 60.0);
			ink = max(ink, 1.0 - smoothstep(round_of - 1.0, round_of + 1.0, bead));
		}
		vec3 wet = mix(color, INK, 0.30 * damp * damp);
		vec3 pool = INK + 0.05 * smoothstep(0.35, 0.75, grain) * smoothstep(0.0, 1.0, (front - edge) / 220.0);
		color = mix(wet, pool, ink);
		// 먹이 스며들어 걷힌 자리
		float hole = reach * 1.12 * pow(clamp((spread - 0.55) / 2.05, 0.0, 1.0), 1.7);
		float inner = far * (1.0 + (0.5 - branch) * 0.8) + (grain - 0.5) * 120.0 * min(hole / 120.0, 1.0) + (vein - 0.5) * 30.0;
		float left = smoothstep(hole * 0.42, hole + 1.0, inner);
		shown = hole > 0.0 ? left * left * (0.62 + 0.38 * smoothstep(hole * 0.86, hole, inner)) : 1.0;
	}
	COLOR = vec4(color, shown) * COLOR;
}
