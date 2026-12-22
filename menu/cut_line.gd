class_name CutLine
extends Node2D
## 화면을 가르는 한 획과 거기서 튀는 먹.

const INK := preload("res://player/ink.png")
const CELL := 96.0
const COLUMNS := 4
const ROWS := 6
const DROPS := 16
## 이보다 가늘면 끊겨 보여서 그리지 않는다.
const THINNEST := 0.12
const DARK := Color(0.11, 0.098, 0.115)
const LIGHT := Color(1.0, 0.99, 0.95)

var from := Vector2.ZERO
var to := Vector2.ZERO
## 획이 나아간 정도(0~1)와 남은 굵기(1~0)
var reach := 0.0
var thick := 0.0
## 먹이 튄 정도(0~1)
var burst := 0.0

var _drops: Array[Array] = []


func scatter() -> void:
	_drops.clear()
	for i in DROPS:
		var side := 1.0 if i % 2 else -1.0
		var way := from.direction_to(to)
		var out := (way.orthogonal() * side + way * randf_range(-0.2, 0.9)) * randf_range(20.0, 130.0)
		var cell := Vector2(randi() % COLUMNS, randi() % ROWS) * CELL
		_drops.append([from.lerp(to, (i + randf()) / DROPS), out, Rect2(cell, Vector2.ONE * CELL), randf_range(0.5, 1.5), randf() * TAU])


func _process(_delta: float) -> void:
	if visible:
		queue_redraw()


func _draw() -> void:
	if burst > 0.0:
		for drop: Array in _drops:
			var spread := 1.0 - pow(1.0 - burst, 3.0)
			draw_set_transform(drop[0] + drop[1] * spread, drop[4], Vector2.ONE * drop[3] * (0.4 + 0.6 * spread))
			draw_texture_rect_region(INK, Rect2(-CELL * 0.5, -CELL * 0.5, CELL, CELL), drop[2], Color(1, 1, 1, 1.0 - smoothstep(0.45, 1.0, burst)))
		draw_set_transform(Vector2.ZERO)
	if thick > THINNEST and reach > 0.0:
		_stroke(26.0 * thick, DARK)
		if Settings.flash:
			_stroke(13.0 * thick, LIGHT)


## 양 끝이 뾰족한 획
func _stroke(wide: float, color: Color) -> void:
	var end := from.lerp(to, reach)
	var out := from.direction_to(to).orthogonal() * wide * 0.5
	var shape := PackedVector2Array([from])
	for part: float in [0.2, 0.55, 0.85]:
		shape.append(from.lerp(end, part) + out * (1.0 if part > 0.5 else 0.6))
	shape.append(end)
	for part: float in [0.85, 0.55, 0.2]:
		shape.append(from.lerp(end, part) - out * (1.0 if part > 0.5 else 0.6))
	draw_colored_polygon(shape, color)
