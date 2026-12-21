class_name GrowthBar
extends Control
## 화면 맨 위의 붓줄. 넋불을 주울 때마다 푸르게 차오르고, 끝까지 차면 레벨이 오른다.

const LINE := preload("res://ui/growth_line.png")
const EMPTY := Color(0.11, 0.098, 0.115, 0.20)
const FULL := Color(0.17, 0.48, 0.59)
const HASTE := 9.0

## 레벨까지 더한 값. 2.5면 두 번 차고 반
var _goal := 0.0
var _shown := 0.0


func fill(level: int, filled: float) -> void:
	_goal = level - 1 + filled


func _process(delta: float) -> void:
	if is_equal_approx(_shown, _goal):
		return
	_shown = move_toward(lerpf(_shown, _goal, 1.0 - exp(-HASTE * delta)), _goal, delta * 0.02)
	queue_redraw()


func _draw() -> void:
	draw_texture_rect(LINE, Rect2(Vector2.ZERO, size), false, EMPTY)
	var part := fposmod(_shown, 1.0)
	var span := LINE.get_size()
	draw_texture_rect_region(LINE, Rect2(0, 0, size.x * part, size.y), Rect2(0, 0, span.x * part, span.y), FULL)
