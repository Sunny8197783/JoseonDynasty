extends Art
## 신칼, 칼춤: 돌던 신칼이 숨을 쉬듯 넓게 퍼졌다가 다시 감겨 든다. 넓을 때는 두 배로 빨라지고, 지나간 자리에 흰 날빛이 남는다.

const EVERY := 2.4
## 가장 넓을 때의 반지름, 빠르기, 세기, 꼬리 길이의 배수
const FAR := 2.35
const HASTE := 2.0
const MIGHT := 1.5
const TAIL := 1.7
const SHINE := Color(1.0, 0.985, 0.95)
const SHINE_WIDE := 7.0
## 넓게 퍼졌을 때 칼 꼬리의 먹선이 이만큼 굵고 짙어진다.
const BOLD := 0.9
const INK := Color(0.09, 0.08, 0.095)

var _clock := 0.0
var _spread := false
var _shines: Array[Line2D] = []
var _whirl := AudioStreamPlayer.new()


func wake() -> void:
	var taper := Curve.new()
	for point: Vector2 in [Vector2(0.0, 0.9), Vector2(0.35, 1.0), Vector2(1.0, 0.0)]:
		taper.add_point(point)
	for blade in player.arsenal.knives.blades:
		var shine := Line2D.new()
		shine.top_level = true
		shine.z_index = 1
		shine.width_curve = taper
		shine.default_color = SHINE
		add_child(shine)
		_shines.append(shine)
	_whirl.stream = preload("res://enemy/sound/swing_1.wav")
	_whirl.volume_db = -16.0
	add_child(_whirl)


func _physics_process(delta: float) -> void:
	var knives := player.arsenal.knives
	_clock = fposmod(_clock + delta * pace() / EVERY, 1.0)
	var wide_part := pow(sin(PI * _clock), 1.6)      # 모인 채로 조금 머물다 활짝 퍼진다
	if wide_part > 0.5 != _spread:
		_spread = not _spread
		if _spread and fighting():
			_whirl.pitch_scale = randf_range(0.95, 1.05)
			_whirl.play()
	knives.far = lerpf(0.9, FAR, wide_part)
	knives.haste = lerpf(1.0, HASTE, wide_part)
	knives.might = MIGHT * force
	knives.tail = lerpf(1.0, TAIL, wide_part)
	for i in _shines.size():
		var trail := knives.blades[i].trail
		trail.width = Knives.TRAIL * knives.blades[i].size * (1.0 + BOLD * wide_part)
		trail.default_color = Color(INK, lerpf(0.6, 0.95, wide_part) * yields())
		_shines[i].visible = knives.blades[i].visible
		_shines[i].points = trail.points
		_shines[i].width = SHINE_WIDE * knives.blades[i].size
		_shines[i].default_color.a = wide_part * yields()
