class_name Bell
extends Relic
## 방울. 머리 옆에 떠 있다가 때가 되면 가까운 귀신 쪽으로 훌쩍 나가 흔들린다. 그 자리에서 소리가 둥글게 퍼져 귀신을 친다.

const LEAP_SECONDS := 0.16
const SHAKE_SECONDS := 0.34
const RADIUS := 165.0
## 주인공에게서 나가는 가장 먼 거리
const LEAP := 165.0
## 귀신이 고리의 이만큼 안쪽에 들게 다가간다. 뒤따르는 귀신까지 함께 맞는다.
const INSIDE := 0.45
const CHEST := Vector2(0, -36)
## 그림 한가운데에서 방울 알들까지. 소리는 여기서 퍼진다.
const ORBS := Vector2(0, -20)
const PLAIN := Vector2(0.23, 0.23)

var ring := BellRing.new()
## 방울 알이 흩어져 있는 동안 켠다(일곱 방울). 큰 방울은 보이지 않고 울리지도 않는다.
var apart := false:
	set(to):
		if apart and not to:
			squash()
		apart = to
		self_modulate.a = 0.0 if to else 1.0

var _voice := AudioStreamPlayer.new()


func _init() -> void:
	super()
	texture = preload("res://player/bell.png")
	scale = PLAIN
	home = Vector2(-44, -104)
	rest_turn = -0.16
	_voice.stream = preload("res://player/sound/bell.wav")
	_voice.volume_db = -11.0


func _ready() -> void:
	add_child(ring)
	add_child(_voice)


func radius() -> float:
	return RADIUS * step.size if step else 0.0


func reach() -> float:
	return LEAP + radius() * INSIDE if step and not apart else 0.0


## 지금 귀신 쪽으로 나가 울리는 중인가
func ringing() -> bool:
	return _busy


## 방울 알이 돌아와 맺히며 한 번 부푼다.
func squash() -> void:
	scale = PLAIN * 1.35
	create_tween().tween_property(self, ^"scale", PLAIN, 0.22).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func strike(at: Vector2, target: Vector2, damage: float) -> void:
	_busy = true
	_held = true
	var out := clampf(at.distance_to(target) - radius() * INSIDE, 0.0, LEAP)
	var spot := at + CHEST + at.direction_to(target) * out
	ring.damage = damage
	var shake := create_tween()
	if out > 50.0:      # 귀신이 코앞이면 나가지 않고 머리 옆에서 흔들린다
		shake.tween_property(self, ^"global_position", spot - ORBS, LEAP_SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	shake.tween_callback(func() -> void:
		_voice.pitch_scale = randf_range(0.96, 1.05)
		_voice.play()
		ring.spread(spot, radius()))
	for turn: float in [0.55, -0.55, 0.45, -0.35]:
		shake.tween_property(self, ^"rotation", rest_turn + turn, SHAKE_SECONDS / 4.0).set_trans(Tween.TRANS_SINE)
	shake.tween_callback(func() -> void:
		_busy = false
		_held = false)
