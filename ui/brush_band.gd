extends Control
## 화면을 가로지르는 굵은 붓획. reach만큼 왼쪽에서부터 그어진다.

const STROKE := preload("res://ui/big_stroke.png")
const INK := Color(0.09, 0.08, 0.095)
const SLOPE := -0.045

var reach := 0.0:
	set(to):
		reach = to
		queue_redraw()


func _draw() -> void:
	var high := size.y
	draw_set_transform(Vector2(-40.0, size.y * 0.5 - SLOPE * size.x * 0.5), SLOPE)
	var part := size.x + 120.0
	draw_texture_rect_region(STROKE, Rect2(0, -high * 0.5, part * reach, high), Rect2(0, 0, STROKE.get_width() * reach, STROKE.get_height()), INK)
