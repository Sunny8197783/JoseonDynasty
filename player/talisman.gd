class_name Talisman
extends Sprite2D
## 던진 부적 한 장.

const SPEED := 1250.0
const SECONDS := 0.45


func _ready() -> void:
	top_level = true
	hide()


func fly(from: Vector2, side: float) -> void:
	global_position = from
	flip_h = side > 0.0
	modulate.a = 1.0
	rotation = 0.0
	show()
	var flight := create_tween().set_parallel()
	flight.tween_property(self, ^"global_position:x", from.x + side * SPEED * SECONDS, SECONDS)
	flight.tween_property(self, ^"rotation", side * 0.35, SECONDS)
	flight.tween_property(self, ^"modulate:a", 0.0, 0.1).set_delay(SECONDS - 0.1)
	flight.chain().tween_callback(hide)
