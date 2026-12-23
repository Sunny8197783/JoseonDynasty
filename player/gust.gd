class_name Gust
extends Strike
## 부채 바람. 소용돌이무늬 바람이 앞으로 밀려가며 귀신을 멀리 밀어낸다.

const SECONDS := 0.46
const FAR := 190.0
## 그림 크기 1일 때 바람이 닿는 앞뒤, 옆 반 폭
const DEEP := 82.0
const HALF := 122.0

var _flight: Tween
var _from := Vector2.ZERO


func _init() -> void:
	texture = preload("res://player/gust.png")
	top_level = true
	z_index = 1
	force = 2.5
	hide()


func blow(from: Vector2, toward: Vector2, size: float) -> void:
	if _flight:
		_flight.kill()
	aim = toward
	volley += 1
	swing = volley
	_from = from - aim * 90.0
	global_position = from
	rotation = aim.angle()
	flip_v = aim.x < 0.0
	scale = Vector2.ONE * 0.45 * size
	modulate.a = 1.0
	show()
	_flight = create_tween().set_parallel()
	_flight.tween_property(self, ^"global_position", from + aim * FAR * size, SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flight.tween_property(self, ^"scale", Vector2.ONE * size, SECONDS).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_flight.tween_property(self, ^"modulate:a", 0.0, 0.2).set_delay(SECONDS - 0.2)
	_flight.chain().tween_callback(hide)


## 바람이 시작된 곳에서 부채꼴로 밀려난다.
func way_at(at: Vector2) -> Vector2:
	return _from.direction_to(at)


func touches(at: Vector2, radius: float) -> bool:
	var near := (at - global_position).rotated(-aim.angle())
	return modulate.a > 0.35 and absf(near.x) < DEEP * scale.x + radius and absf(near.y) < HALF * scale.y + radius
