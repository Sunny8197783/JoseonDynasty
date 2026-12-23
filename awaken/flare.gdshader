shader_type canvas_item;
// 터진 먹 불꽃. 투명해지는 대신 한가운데부터 바깥으로 비어 가며 갈기갈기 흩어진다. 그리는 쪽이 알파로 남은 정도(1 막 터짐, 0 다 흩어짐)를 넘긴다.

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
	float far = length(UV - 0.5) * 2.0;
	float grain = 0.62 * far + 0.30 * cloud(UV * 13.0) + 0.14 * cloud(UV * 34.0);
	float line = (1.0 - left) * 1.12;
	COLOR = vec4(COLOR.rgb * body.rgb, body.a * smoothstep(line - 0.06, line + 0.03, grain));
}
