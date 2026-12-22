shader_type canvas_item;
render_mode unshaded;
// 묶음(CanvasGroup)째 그린 메인 화면을 칼자국을 따라 두 조각으로 벌린다.

uniform sampler2D page : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 size = vec2(1280.0, 720.0);
// 칼자국이 지나는 곳과 방향
uniform vec2 at = vec2(640.0, 330.0);
uniform vec2 along = vec2(1.0, 0.0);
// 두 조각이 서로 벌어진 거리(픽셀)
uniform float gap = 0.0;
uniform float fade : hint_range(0.0, 1.0) = 1.0;

vec4 half_page(vec2 here, float side) {
	vec2 across = vec2(-along.y, along.x);
	vec2 from = here - side * (across * 0.55 - along) * gap;
	vec2 uv = from / size;
	float inside = step(0.0, dot(from - at, across) * side) * step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	return textureLod(page, uv, 0.0) * inside;
}

void fragment() {
	vec4 ink = textureLod(page, SCREEN_UV, 0.0);
	if (gap > 0.0) {
		vec2 here = SCREEN_UV * size;
		ink = half_page(here, 1.0) + half_page(here, -1.0);
	}
	if (ink.a > 0.0001) {
		ink.rgb /= ink.a;
	}
	COLOR = vec4(ink.rgb, ink.a * fade) * COLOR;
}
