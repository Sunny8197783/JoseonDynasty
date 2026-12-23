shader_type canvas_item;
// 타들어 가는 부적. 아래 끝과 옆 가장자리부터 먹빛으로 그을리며 위로 없어지고, 그을린 끝에 노란 불씨가 가늘게 남는다. 붉은 점이 찍힌 위쪽이 끝까지 남는다.
// 그리는 쪽이 알파로 남은 정도(1 멀쩡함, 0 다 탐)를 넘긴다.

const vec3 INK = vec3(0.07, 0.06, 0.075);
const vec3 EMBER = vec3(0.93, 0.70, 0.25);
// 부적 그림의 가로와 세로 비
const float LONG = 2.16;

varying float left;

void vertex() {
	left = COLOR.a;
}

float hash(vec2 at) {
	return fract(sin(dot(at, vec2(12.9898, 78.233))) * 43758.5453);
}

float cloud(vec2 at) {
	vec2 cell = floor(at);
	vec2 part = smoothstep(0.0, 1.0, fract(at));
	return mix(mix(hash(cell), hash(cell + vec2(1.0, 0.0)), part.x), mix(hash(cell + vec2(0.0, 1.0)), hash(cell + vec2(1.0, 1.0)), part.x), part.y);
}

void fragment() {
	vec4 body = texture(TEXTURE, UV);
	float side = min(UV.y, 1.0 - UV.y);
	float deep = min(1.0 - UV.x, 0.30 + side * 2.2) + 0.13 * cloud(UV * vec2(LONG, 1.0) * 6.0);      // 그림의 왼쪽이 부적의 위다
	float line = (1.0 - left) * 1.20;
	float burning = step(0.004, 1.0 - left);
	float char_part = burning * (1.0 - smoothstep(line + 0.03, line + 0.13, deep));
	float glow = burning * (1.0 - smoothstep(0.0, 0.035, abs(deep - line - 0.035)));
	vec3 color = mix(body.rgb, INK, char_part);
	color = mix(color, EMBER, glow * 0.9);
	COLOR = vec4(color, body.a * mix(1.0, smoothstep(line - 0.02, line + 0.01, deep), burning));
}
