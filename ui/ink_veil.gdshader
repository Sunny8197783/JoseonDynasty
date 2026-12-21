shader_type canvas_item;
// 화면 바깥쪽부터 번져 들어오는 먹. center에서 hole만큼은 비워 둔다.

uniform vec2 size = vec2(1280.0, 720.0);
uniform vec2 center = vec2(640.0, 360.0);
uniform float hole = 1200.0;
// 가장자리가 옅어지는 폭과 전체 짙기
uniform float soft = 18.0;
uniform float strength : hint_range(0.0, 1.0) = 1.0;
uniform sampler2D blot : repeat_enable, filter_linear;

void fragment() {
	vec2 at = UV * size;
	float rough = (texture(blot, at / 1500.0).r - 0.5) * 120.0 + (texture(blot, at / 420.0).r - 0.5) * 34.0;
	float far = distance(at, center) + rough;
	float ink = smoothstep(hole, hole + soft, far);
	float damp = smoothstep(hole - 120.0, hole, far + rough * 0.4);      // 먼저 스며드는 옅은 물기
	float wash = 0.16 * damp + 0.30 * damp * damp * damp;
	COLOR = vec4(vec3(0.075, 0.066, 0.078), max(ink * 0.985, wash) * strength);
}
