extends Control
## 지금 무기에서 깨달은 모습으로 이어지는 붓 화살표

const INK := Color(0.11, 0.098, 0.115, 0.85)


func _draw() -> void:
	var tip := Vector2(size.x - 3.0, size.y * 0.5)
	var before := Vector2(2.0, size.y * 0.56)
	for i in range(1, 15):      # 눌렀다 떼며 살짝 휘는 한 획
		var part := i / 14.0
		var here := Vector2(lerpf(2.0, tip.x - 2.0, part), size.y * 0.5 + 3.0 * cos(part * 3.0))
		draw_line(before, here, INK, lerpf(8.0, 3.0, part), true)
		before = here
	draw_line(tip + Vector2(-15.0, -11.0), tip, INK, 4.6, true)
	draw_line(tip + Vector2(-14.0, 11.0), tip, INK, 3.6, true)
