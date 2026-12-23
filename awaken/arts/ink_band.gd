class_name InkBand
extends Node2D
## 구부러지는 띠 한 장(먹길, 이무기의 몸). 한가운데 줄을 따라 그림을 늘여 한 번에 그린다.

var texture: Texture2D

var _spots := PackedVector2Array()
var _marks := PackedVector2Array()
var _tints := PackedColorArray()
var _order := PackedInt32Array()


func _init() -> void:
	texture_repeat = TEXTURE_REPEAT_ENABLED


## 다시 깐다. sides는 줄에서 한쪽 가장자리까지, along은 그림의 가로 어디인지(1이면 그림 한 장), tints는 자리마다의 빛깔
func lay(line: PackedVector2Array, sides: PackedVector2Array, along: PackedFloat32Array, tints: PackedColorArray) -> void:
	var many := line.size()
	if many < 2:
		if not _order.is_empty():
			_order.clear()
			queue_redraw()
		return
	_spots.resize(many * 2)
	_marks.resize(many * 2)
	_tints.resize(many * 2)
	for i in many:
		_spots[i * 2] = line[i] + sides[i]
		_spots[i * 2 + 1] = line[i] - sides[i]
		_marks[i * 2] = Vector2(along[i], 0.0)
		_marks[i * 2 + 1] = Vector2(along[i], 1.0)
		_tints[i * 2] = tints[i]
		_tints[i * 2 + 1] = tints[i]
	if _order.size() != (many - 1) * 6:
		_order.resize((many - 1) * 6)
		for i in many - 1:
			for k in 6:
				_order[i * 6 + k] = i * 2 + [0, 1, 2, 1, 3, 2][k]
	queue_redraw()


func _draw() -> void:
	if not _order.is_empty():
		RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _order, _spots, _tints, _marks, PackedInt32Array(), PackedFloat32Array(), texture.get_rid())
