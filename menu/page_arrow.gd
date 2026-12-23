class_name PageArrow
extends MenuCell
## 양 끝에 살짝 보이는 옆 두루마리의 나무 축 위에 놓인 붓 꺾쇠. 누르면 그쪽 장으로 넘어간다.
## key를 적으면 꺾쇠 대신 그 키를 적은 동그라미가 된다.

const PICTURE := preload("res://menu/arrow.png")

## -1은 왼쪽, 1은 오른쪽
var way := -1
var key := ""


func _draw() -> void:
	if key:
		var color := Color(Brush.INK, 0.6).lerp(Brush.RED, warm)
		draw_circle(size * 0.5, 18.0 + 2.0 * warm, color, false, 2.0, true)
		Brush.write(self, key, size.x * 0.5, size.y * 0.5 + 9.0, 30, color, 0.5)
		return
	var tall := 52.0 * (1.0 + 0.22 * warm)
	var wide := tall * PICTURE.get_width() / PICTURE.get_height()
	var middle := size * 0.5 + Vector2(5.0 * warm * way, 0.0)
	draw_set_transform(middle, 0.0, Vector2(-way, 1.0))
	draw_texture_rect(PICTURE, Rect2(-wide * 0.5, -tall * 0.5, wide, tall), false, Brush.PAPER.lerp(Brush.SUN, warm))
