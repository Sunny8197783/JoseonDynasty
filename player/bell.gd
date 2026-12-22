class_name Bell
extends Relic
## 방울. 머리 옆에 떠 있다가 흔들리면 소리가 둥글게 퍼져 둘레의 귀신을 친다.

const SHAKE_SECONDS := 0.34
const RADIUS := 165.0

var ring := BellRing.new()
var _voice := AudioStreamPlayer.new()


func _init() -> void:
	super()
	texture = preload("res://player/bell.png")
	scale = Vector2.ONE * 0.23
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
	return radius()


func strike(_at: Vector2, _target: Vector2, damage: float) -> void:
	_busy = true
	_voice.pitch_scale = randf_range(0.96, 1.05)
	_voice.play()
	var shake := create_tween()
	for turn: float in [0.55, -0.55, 0.45, -0.35]:
		shake.tween_property(self, "rotation", rest_turn + turn, SHAKE_SECONDS / 4.0).set_trans(Tween.TRANS_SINE)
	shake.tween_callback(func() -> void: _busy = false)
	ring.damage = damage
	ring.spread(get_parent() as Node2D, radius())
