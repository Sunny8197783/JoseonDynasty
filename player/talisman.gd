class_name Talisman
extends Strike
## 던진 부적 한 장.

const SPEED := 960.0
const SECONDS := 0.45
const REACH := 24.0

var _flight: Tween


func _ready() -> void:
	top_level = true
	hide()


func fly(from: Vector2, toward: Vector2) -> void:
	if _flight:
		_flight.kill()
	var side := 1.0 if toward.x > 0.0 else -1.0
	global_position = from
	aim = toward
	volley += 1
	flip_h = side > 0.0
	modulate.a = 1.0
	rotation = toward.angle() if side > 0.0 else toward.angle() - PI
	show()
	_flight = create_tween().set_parallel()
	_flight.tween_property(self, ^"global_position", from + toward * SPEED * SECONDS, SECONDS)
	_flight.tween_property(self, ^"rotation", rotation + side * 0.35, SECONDS)
	_flight.tween_property(self, ^"modulate:a", 0.0, 0.1).set_delay(SECONDS - 0.1)
	_flight.chain().tween_callback(hide)


func touches(at: Vector2, radius: float) -> bool:
	return at.distance_squared_to(global_position) < (REACH + radius) * (REACH + radius)
