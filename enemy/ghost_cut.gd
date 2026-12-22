class_name GhostCut
extends Sprite2D
## 귀신의 몸을 가로지르는 칼자국. 순식간에 그어지고 실처럼 가늘어진다.

const CUT := preload("res://enemy/cut.png")
const SECONDS := 0.16

var line := 0.0
var _clock := SECONDS


func _init() -> void:
	texture = CUT
	z_index = 2
	hide()


func open(angle: float) -> void:
	line = angle
	_clock = 0.0


func close() -> void:
	_clock = SECONDS


func thin_out(size: float, delta: float) -> void:
	visible = _clock < SECONDS
	if not visible:
		return
	var t := _clock / SECONDS
	rotation = line
	scale = Vector2(lerpf(0.75, 1.15, ease(t, 0.3)), 1.0 - t * t) * size * 0.6
	_clock += delta
