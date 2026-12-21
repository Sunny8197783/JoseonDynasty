class_name LifeBar
extends Control
## 남은 목숨. 붉은 붓획 하나가 한 번이다. 맞으면 획 하나가 튀어 오르며 색이 빠진다.

const STROKES := preload("res://ui/life.png")
const CELL := Vector2(96, 96)
## 획 사이 간격과 그리는 크기
const STEP := 40.0
const SHOWN := 76.0
const DRAIN_SECONDS := 0.5

var _most := 5
var _left := 5
var _since_lost := 9.0
var _since_mended := 9.0
var _beat := 0.0


func fill(most: int, left: int) -> void:
	_most = most
	_left = left
	queue_redraw()


func lose(left: int) -> void:
	_left = left
	_since_lost = 0.0


func mend(left: int) -> void:
	_left = left
	_since_mended = 0.0


func _process(delta: float) -> void:
	_since_mended += delta
	_since_lost += delta
	_beat += delta
	if minf(_since_lost, _since_mended) < DRAIN_SECONDS + 0.1 or _left == 1:
		queue_redraw()


func _draw() -> void:
	for i in _most:
		var swell := 1.0
		if i == 0 and _left == 1:      # 마지막 하나는 두근거린다
			swell = 1.0 + 0.10 * pow(maxf(sin(_beat * 6.0), 0.0), 3.0)
		if i == _left - 1 and _since_mended < DRAIN_SECONDS:      # 되찾은 획이 크게 찍혔다가 자리를 잡는다
			swell = 1.0 + 0.9 * (1.0 - ease(_since_mended / DRAIN_SECONDS, 0.3))
		if i < _left:
			_stroke(i, 0.0, swell, 1.0)
			continue
		_stroke(i, 1.0, 1.0, 1.0)
		if i == _left and _since_lost < DRAIN_SECONDS:
			var t := _since_lost / DRAIN_SECONDS
			_stroke(i, 0.0, 1.0 + 0.75 * ease(t, 0.3), 1.0 - t)


func _stroke(i: int, row: float, swell: float, there: float) -> void:
	var span := SHOWN * swell
	var middle := Vector2(STEP * (i + 0.5), size.y * 0.5)
	draw_texture_rect_region(STROKES, Rect2(middle - Vector2.ONE * span * 0.5, Vector2.ONE * span), Rect2(Vector2(i % 5, row) * CELL, CELL), Color(1, 1, 1, there))
