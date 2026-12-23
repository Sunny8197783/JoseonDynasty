class_name JobCell
extends MenuCell
## 직업 한 칸. 모습과 이름. 잠긴 것은 값이 적히고, 지금 고른 직업에는 붉은 도장이 찍힌다.

var job: Job
## 지금 이 직업으로 싸운다.
var worn := false


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var open := job.opened()
	draw_rect(box.grow(-5.0), Color(Brush.INK, 0.03 + 0.05 * maxf(warm, lit)))
	Brush.fit(self, job.portrait, Rect2(30.0, 18.0, size.x - 60.0, size.y - 86.0), Color.WHITE if open else Color(1, 1, 1, 0.7), true)
	Brush.write(self, job.title, size.x * 0.5 if open else size.x * 0.34, size.y - 24.0, 50, Brush.INK.lerp(Brush.RED, lit), 0.5)
	if not open:
		var faint := 1.0 if Purse.have() >= job.price else 0.5
		Brush.coins(self, job.price, size.x * 0.70, size.y - 24.0, 40, Color(Brush.INK, faint), 0.5, faint)
	Brush.frame(self, box.grow(2.0 * lit), Color(Brush.INK, 0.55 + 0.3 * warm).lerp(Brush.RED, lit))
	if worn:
		draw_set_transform(Vector2(size.x - 52.0, 38.0), 0.10)
		draw_texture_rect(BrushButton.STROKE, Rect2(-42.0, -22.0, 84.0, 44.0), false, Brush.RED)
		Brush.write(self, "지금", 0.0, 10.0, 32, Brush.PAPER, 0.5)
