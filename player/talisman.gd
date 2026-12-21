class_name Talisman
extends Strike
## 던진 부적 한 장.

const SPEED := 960.0
const SECONDS := 0.45


func _ready() -> void:
	top_level = true
	hide()


func fly(from: Vector2, side: float) -> void:
	global_position = from
	aim = Vector2(side, 0.0)
	volley += 1
	flip_h = side > 0.0
	modulate.a = 1.0
	rotation = 0.0
	show()
	var flight := create_tween().set_parallel()
	flight.tween_property(self, ^"global_position:x", from.x + side * SPEED * SECONDS, SECONDS)
	flight.tween_property(self, ^"rotation", side * 0.35, SECONDS)
	flight.tween_property(self, ^"modulate:a", 0.0, 0.1).set_delay(SECONDS - 0.1)
	flight.chain().tween_callback(hide)


func touches(at: Vector2, radius: float) -> bool:
	return absf(at.x - global_position.x) < 26.0 + radius and absf(at.y - global_position.y) < 16.0 + radius
