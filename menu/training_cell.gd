class_name TrainingCell
extends MenuCell
## 수련 한 칸. 그림, 이름, 지금과 다음에 얼마인지, 단계 점, 값.

const TEXT := 142.0

var training: Training


## 산 순간 불쑥 커졌다 돌아온다.
func swell() -> void:
	pivot_offset = size * 0.5
	scale = Vector2.ONE * 1.07
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	draw_rect(box.grow(-5.0), Color(Brush.INK, 0.03 + 0.05 * maxf(warm, lit)))
	Brush.fit(self, training.picture, Rect2(14.0, 14.0, 120.0, size.y - 28.0))
	Brush.frame(self, box.grow(2.0 * lit), Color(Brush.INK, 0.55 + 0.3 * warm).lerp(Brush.RED, lit))
	var level := training.level()
	Brush.write(self, training.title, TEXT, 42.0, 38, Brush.INK.lerp(Brush.RED, lit))
	var now := training.worth(level)
	var faint := 1.0 if Purse.have() >= training.price() else 0.5      # 아직 못 사는 것은 통째로 흐리다
	if training.price() == 0:
		Brush.write(self, now, TEXT, 78.0, 34, Brush.GOLD)
		Brush.write(self, "다 익혔다", TEXT, 128.0, 32, Color(Brush.INK, 0.7))
	else:
		Brush.write(self, now, TEXT, 78.0, 32, Color(Brush.INK, 0.75))
		var x := TEXT + Brush.wide(now, 32) + 8.0
		_arrow(Vector2(x, 68.0))
		Brush.write(self, training.worth(level + 1), x + 31.0, 78.0, 32, Color(Brush.GOLD, faint))
		Brush.coins(self, training.price(), TEXT, 134.0, 34, Color(Brush.INK, faint), 0.0, faint)
	Brush.dots(self, TEXT, 97.0, level, training.prices.size())


func _arrow(at: Vector2) -> void:
	var tip := at + Vector2(24.0, 0.0)
	draw_line(at, tip, Color(Brush.INK, 0.75), 2.4, true)
	draw_line(tip + Vector2(-8.0, -6.0), tip, Color(Brush.INK, 0.75), 2.4, true)
	draw_line(tip + Vector2(-8.0, 6.0), tip, Color(Brush.INK, 0.75), 2.4, true)
