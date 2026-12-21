class_name SwordWave
extends Sprite2D
## 벨 때 날아가는 먹 검기 하나. 달리던 속도(push)만큼 더 빨리 나간다. 그림은 왼쪽으로 나아가는 초승달(4×3칸)이고, 날아가며 마른다.

const SPEED := 820.0
const SECONDS := 0.6
const LAST_FRAME := 11

var _flight: Tween


func _init() -> void:
	texture = preload("res://player/sword_wave.png")
	hframes = 4
	vframes = 3
	offset = Vector2(60.0, 0.0)      # 초승달이 칸의 왼쪽에 있어 가운데로 옮긴다
	top_level = true
	z_index = 1
	hide()


func fly(from: Vector2, aim: Vector2, push := 0.0) -> void:
	if _flight:
		_flight.kill()
	global_position = from
	rotation = aim.angle() - PI
	frame = 0
	scale = Vector2(0.55, 0.45)
	show()
	_flight = create_tween().set_parallel()
	_flight.tween_property(self, ^"global_position", from + aim * (SPEED + push) * SECONDS, SECONDS)
	_flight.tween_property(self, ^"frame", LAST_FRAME, SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_flight.tween_property(self, ^"scale", Vector2(0.95, 0.95), SECONDS * 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_flight.chain().tween_callback(hide)
