shader_type canvas_item;
// 마르는 붓획. 투명해지는 대신 붓털 결을 따라 빈 곳이 늘어난다. 그리는 쪽이 알파로 남은 정도(1 젖음, 0 다 마름)를 넘긴다.

varying float left;

void vertex() {
	left = COLOR.a;
}

float hash(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

float hair(vec2 at) {      // 획을 따라 길게 늘어진 결
	float row = floor(at.y);
	float x = at.x + hash(row) * 40.0;
	float cell = floor(x);
	return mix(hash(row * 17.0 + cell), hash(row * 17.0 + cell + 1.0), smoothstep(0.0, 1.0, fract(x)));
}

void fragment() {
	vec4 body = texture(TEXTURE, UV);
	float grain = 0.62 * hair(UV * vec2(5.0, 46.0)) + 0.38 * hair(UV * vec2(11.0, 110.0) + 7.0);
	float edge = abs(UV.y - 0.5) * 0.5;      // 가장자리부터 마른다
	float wet = smoothstep(grain + edge - 0.12, grain + edge + 0.02, left * 1.35 - 0.10);
	COLOR = vec4(COLOR.rgb, body.a * wet);
}
