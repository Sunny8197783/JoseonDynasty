shader_type canvas_item;
// 붉은 예고 밑에 까는 종이색. 모양은 예고 그림을 그대로 따른다.

uniform vec4 paper : source_color = vec4(0.925, 0.894, 0.824, 1.0);

void fragment() {
	COLOR.rgb = paper.rgb;
}
