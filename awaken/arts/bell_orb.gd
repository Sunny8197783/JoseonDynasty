class_name BellOrb
extends Sprite2D
## 큰 방울에서 튀어 나간 방울 한 알. 제자리에 떠 있다가 차례가 되면 부르르 흔들리며 소리를 울리고, 다 울리면 큰 방울로 돌아간다.

const OUT := 0.34
const BACK := 0.30
const SHAKE := 0.42
const SIZE := 0.42
## 튀어 나갈 때 위로 휘는 높이
const ARC := 46.0

## 소리는 여기서 퍼진다. 흔들리지 않는 제자리
var spot := Vector2.ZERO

var _from := Vector2.ZERO
var _age := 0.0
var _rung := INF
var _back := INF
var _clock := randf() * TAU


func _init() -> void:
	texture = preload("res://awaken/bell_orb.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	top_level = true
	z_index = 2
	hide()


func leap(from: Vector2, to: Vector2) -> void:
	_from = from
	spot = to
	_age = 0.0
	_rung = INF
	_back = INF
	global_position = from
	show()


func shake() -> void:
	_rung = 0.0


func come_home() -> void:
	_back = 0.0
	_from = global_position


## home은 큰 방울이 있는 자리
func tick(home: Vector2, delta: float) -> void:
	if not visible:
		return
	_age += delta
	_clock += delta
	if _back < INF:
		_back += delta
		var part := clampf(_back / BACK, 0.0, 1.0)
		global_position = _from.lerp(home, part * part)
		scale = Vector2.ONE * SIZE * lerpf(1.0, 0.55, part)
		if part >= 1.0:
			hide()
		return
	var out := clampf(_age / OUT, 0.0, 1.0)
	global_position = _from.lerp(spot, ease(out, 0.4)) + Vector2(0, -ARC * sin(PI * out) + 3.0 * sin(_clock * 3.1) * out)
	var swell := 0.0
	rotation = 0.08 * sin(_clock * 2.3)
	if _rung < SHAKE:
		_rung += delta
		var left := 1.0 - _rung / SHAKE
		rotation = 0.75 * sin(_rung * 46.0) * left
		swell = 0.42 * left * left
	scale = Vector2.ONE * SIZE * (lerpf(0.5, 1.0, out) + swell)
