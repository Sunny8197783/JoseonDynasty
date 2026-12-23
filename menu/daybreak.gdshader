shader_type canvas_item;
// 아래에서부터 번져 올라와 싸움터를 덮는 새벽 종이. rise 0이면 없고 1이면 다 덮였다. 해 둘레에는 옅은 노을이 스민다.

uniform vec2 size = vec2(1280.0, 720.0);
uniform float rise : hint_range(0.0, 1.0) = 0.0;
// 노을의 한가운데와 짙기
uniform vec2 sun = vec2(810.0, 290.0);
uniform float glow : hint_range(0.0, 1.0) = 0.0;
uniform sampler2D blot : repeat_enable, filter_linear;

const vec3 PAPER = vec3(0.945, 0.918, 0.86);
const vec3 WARM = vec3(0.90, 0.60, 0.50);

void fragment() {
	vec2 at = UV * size;
	float wide = texture(blot, at / 1300.0).r - 0.5;
	float fine = texture(blot, at / 380.0).r - 0.5;
	float line = mix(size.y + 260.0, -460.0, rise);
	float wet = smoothstep(line - 130.0, line + 330.0, at.y + wide * 340.0 + fine * 70.0);
	vec2 off = (at - sun) * vec2(0.62, 1.15);
	float warm = exp(-dot(off, off) / 34000.0) * (0.86 + 0.7 * wide) * glow;
	float edge = smoothstep(0.55, 1.15, length((UV - 0.5) * vec2(1.25, 1.1)) * 1.35);      // 귀퉁이는 종이가 살짝 바랬다
	vec3 paper = PAPER * (1.0 + 0.022 * wide + 0.014 * fine - 0.06 * edge);
	COLOR = vec4(mix(paper, WARM, warm * 0.42), wet);
}
