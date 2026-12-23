shader_type canvas_item;
// 싸움터 둘레의 어둠. 발이 닿는 곳(hall) 밖으로 갈수록 먹이 짙게 고인다.

// 왼쪽, 위, 오른쪽, 아래
uniform vec4 hall = vec4(0.0, 0.0, 2200.0, 1300.0);
// 바로 바깥이 얼마나 까만가
uniform float thick : hint_range(0.0, 1.0) = 0.70;
uniform sampler2D blot : repeat_enable, filter_linear;

varying vec2 at;

void vertex() {
	at = (MODEL_MATRIX * vec4(VERTEX, 0.0, 1.0)).xy;
}

void fragment() {
	vec2 out_by = max(hall.xy - at, at - hall.zw);
	float far = length(max(out_by, vec2(0.0))) + min(max(out_by.x, out_by.y), 0.0);
	float rough = (texture(blot, at / 1100.0).r - 0.5) * 120.0 + (texture(blot, at / 330.0).r - 0.5) * 62.0;
	far += rough - 34.0;
	float edge = smoothstep(0.0, 26.0, far) * thick;
	float wash = 0.22 * smoothstep(-70.0, 6.0, far);      // 먼저 스며드는 옅은 물기
	float deep = smoothstep(40.0, 330.0, far);
	COLOR = vec4(vec3(0.045, 0.040, 0.047), max(max(edge, wash), mix(edge, 1.0, deep)));
}
