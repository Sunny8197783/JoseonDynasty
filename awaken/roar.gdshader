shader_type canvas_item;
// 부채꼴로 번지는 먹 물결. 그림의 왼쪽 한가운데가 입이고, 마를 때 호를 따라 붓털 결이 드러난다. 알파로 남은 정도(1 젖음, 0 다 마름)를 넘긴다.

/** 주인공의 자리. 이 둘레에서는 붓이 말라 옅어진다. */
uniform vec2 keep = vec2(-99999.0);

varying float left;
varying vec2 place;

void vertex() {
	left = COLOR.a;
	place = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

float hash(float n) {
	return fract(sin(n * 91.3458) * 47453.5453);
}

float hair(float row, float along) {
	row = floor(row);
	along += hash(row) * 40.0;
	float cell = floor(along);
	return mix(hash(row * 17.0 + cell), hash(row * 17.0 + cell + 1.0), smoothstep(0.0, 1.0, fract(along)));
}

void fragment() {
	vec4 body = texture(TEXTURE, UV);
	vec2 at = (UV - vec2(0.0, 0.5)) / TEXTURE_PIXEL_SIZE;
	float turn = atan(at.y, at.x);
	float grain = 0.60 * hair(length(at) / 5.0, turn * 3.0) + 0.40 * hair(length(at) / 2.2, turn * 6.0);
	float edge = abs(turn) * 0.32;      // 양 끝부터 마른다
	float close = 1.0 - smoothstep(50.0, 125.0, length((place - keep) * vec2(1.0, 1.25)));
	float wet = smoothstep(grain + edge - 0.14, grain + edge + 0.02, left * 1.45 - 0.12 - close * 1.05);
	COLOR = vec4(COLOR.rgb, body.a * wet * (1.0 - 0.35 * close));
}
