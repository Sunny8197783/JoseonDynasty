class_name Talisman
extends Strike
## 던진 부적 한 장.

const SPEED := 960.0
const SECONDS := 0.45
const REACH := 24.0

## 그림만 이만큼 크게 보인다. 닿는 거리는 그대로다.
var shown := 1.0

var _flight: Tween
var _size := 1.0

@onready var _plain := scale


func _ready() -> void:
	top_level = true
	hide()


func fly(from: Vector2, toward: Vector2, size := 1.0) -> void:
	if _flight:
		_flight.kill()
	var side := 1.0 if toward.x > 0.0 else -1.0
	_size = size
	scale = _plain * size * shown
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


## 귀신에게 붙었다. 날아가던 것은 여기서 멈춘다.
func land() -> void:
	if _flight:
		_flight.kill()
	hide()


func touches(at: Vector2, radius: float) -> bool:
	if not visible:      # 이번 장면에 벌써 다른 귀신에게 붙었다
		return false
	var far := REACH * _size + radius
	return at.distance_squared_to(global_position) < far * far
