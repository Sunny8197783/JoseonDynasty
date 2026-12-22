class_name BellRing
extends Strike
## 방울 소리. 주인공에게서 둥근 물결로 퍼지며, 물결이 지나간 귀신을 바깥으로 친다.

const SECONDS := 0.42
## 그림에서 물결이 놓인 반지름(픽셀)
const RING_AT := 232.0
const CHEST := Vector2(0, -36)

var _flight: Tween
var _center: Node2D


func _init() -> void:
	texture = preload("res://player/bell_ring.png")
	top_level = true
	z_index = -1
	force = 0.7
	hide()


func spread(center: Node2D, radius: float) -> void:
	if _flight:
		_flight.kill()
	_center = center
	volley += 1
	scale = Vector2.ONE * 0.1
	rotation = randf() * TAU
	modulate.a = 1.0
	global_position = center.global_position + CHEST
	show()
	_flight = create_tween().set_parallel()
	_flight.tween_property(self, ^"scale", Vector2.ONE * radius / RING_AT, SECONDS).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_flight.tween_property(self, ^"modulate:a", 0.0, 0.2).set_delay(SECONDS - 0.1)
	_flight.chain().tween_callback(hide)


func _physics_process(_delta: float) -> void:
	if visible:
		global_position = _center.global_position + CHEST


func way_at(at: Vector2) -> Vector2:
	return global_position.direction_to(at) if at != global_position else Vector2.UP


func touches(at: Vector2, radius: float) -> bool:
	return at.distance_to(global_position) < RING_AT * scale.x + radius
