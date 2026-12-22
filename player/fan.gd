class_name Fan
extends Relic
## 부채. 어깨 옆에 떠 있다가 가까운 귀신 앞으로 나가 크게 휘둘러 바람을 일으킨다.

const SWING_SECONDS := 0.24
const SWEEP := 1.05
const HAND := 58.0
const CHEST := Vector2(0, -40)

var gust := Gust.new()
var _voice := AudioStreamPlayer.new()


func _init() -> void:
	super()
	texture = preload("res://player/fan.png")
	scale = Vector2.ONE * 0.21
	home = Vector2(50, -92)
	rest_turn = 0.30
	_voice.stream = preload("res://player/sound/fan.wav")
	_voice.volume_db = -9.0


func _ready() -> void:
	add_child(gust)
	add_child(_voice)


func reach() -> float:
	return 270.0 if step else 0.0


func strike(at: Vector2, target: Vector2, damage: float) -> void:
	_busy = true
	_held = true
	var aim := at.direction_to(target)
	var turn := aim.angle() + PI * 0.5      # 그림의 부채는 위로 펼쳐져 있다
	var side := 1.0 if aim.x > 0.0 else -1.0
	gust.damage = damage
	var swing := create_tween()
	swing.tween_method(_hold.bind(aim), 0.0, 1.0, 0.13).set_trans(Tween.TRANS_SINE)
	swing.parallel().tween_property(self, ^"rotation", turn - SWEEP * side, 0.13).from(wrapf(rotation, turn - PI, turn + PI))
	swing.tween_callback(func() -> void:
		_voice.play()
		gust.blow((get_parent() as Node2D).global_position + CHEST + aim * HAND, aim, step.size))
	swing.tween_method(_hold.bind(aim), 1.0, 1.0, SWING_SECONDS)
	swing.parallel().tween_property(self, ^"rotation", turn + SWEEP * side, SWING_SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	swing.tween_interval(0.10)
	swing.tween_callback(func() -> void:
		_busy = false
		_held = false)


## 휘두르는 동안 주인공 앞에 붙어 있다.
func _hold(near: float, aim: Vector2) -> void:
	var hand := (get_parent() as Node2D).global_position + CHEST + aim * HAND
	global_position = global_position.lerp(hand, maxf(near, 0.2))
