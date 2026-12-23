shader_type canvas_item;
// 한칼의 붓획. 처음에는 한가운데로 흰 날빛이 지나가고, 투명해지는 대신 붓털 결을 따라 마른다.
// 주인공이 선 곳(bare)은 붓이 스쳐 지나간 듯 먼저 말라 주인공이 늘 보인다. 그리는 쪽이 알파로 남은 정도(1 젖음, 0 다 마름)를 넘긴다.

// x 획의 어디쯤(0~1), y 그 반폭(0~1)
uniform vec2 bare = vec2(0.5, 0.06);
// 붓끝이 지금 어디까지 왔는가(0~1, 다 그었으면 1.3). 앞은 붓털처럼 들쭉날쭉하다
uniform float front = 1.3;
// 붉은 자국이 떠 있으면 비켜 주는 옅음
uniform float faint = 1.0;
uniform vec3 shine : source_color = vec3(1.0, 0.985, 0.95);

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
	float near = 1.0 - smoothstep(bare.y * 0.45, bare.y, abs(UV.x - bare.x));
	float water = mix(0.84, 0.60, smoothstep(0.10, 0.95, UV.x));      // 그어 나갈수록 먹이 모자라 종이가 비친다
	float wet = smoothstep(grain + edge - 0.10, grain + edge + 0.03, left * (water + 0.10) - 0.10 - near * 0.75);
	float tip = front - 0.09 * hair(UV * vec2(0.0, 60.0) + 3.0) - 0.05 * abs(UV.y - 0.5);
	float drawn = smoothstep(tip, tip - 0.012, UV.x);
	float thin = 0.026 * smoothstep(0.0, 0.45, UV.x) * smoothstep(1.0, 0.70, UV.x);      // 날빛은 양 끝이 뾰족하다
	float light = smoothstep(thin, thin * 0.4, abs(UV.y - 0.48)) * smoothstep(0.80, 0.97, left);
	COLOR = vec4(mix(COLOR.rgb, shine, light), max(body.a * wet, light) * drawn * faint);
}
