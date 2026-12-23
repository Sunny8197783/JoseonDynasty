shader_type canvas_item;
// 깨달음이 다가올 때 주인공 뒤에 남는 잔상. 노란 물감 한 겹으로 찍은 몸 모양이고, 마르면서 아래부터 붓결이 갈라진다.

const vec3 GOLD = vec3(0.84, 0.63, 0.22);

varying float left;

void vertex() {
	left = COLOR.a;
}

void fragment() {
	float body = smoothstep(0.35, 0.65, texture(TEXTURE, UV).a);
	vec2 at = UV / TEXTURE_PIXEL_SIZE;
	float hair = 0.5 + 0.5 * sin(at.y * 0.42 + 2.0 * sin(at.x * 0.03));
	float dry = smoothstep(1.0 - left - 0.25, 1.0 - left + 0.15, hair);
	COLOR = vec4(GOLD, body * left * 0.62 * mix(1.0, dry, 1.0 - left));
}
