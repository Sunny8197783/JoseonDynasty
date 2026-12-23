class_name GhostCell
extends MenuCell
## 도감의 귀신 한 칸. 만난 귀신은 모습과 이름과 쓰러뜨린 수가, 아직인 귀신은 검은 그림자만 보인다.

var ghost: GhostData


func met() -> bool:
	return Save.level_of(&"met", ghost.id) > 0


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var known := met()
	draw_rect(box.grow(-5.0), Color(Brush.INK, 0.03 + 0.05 * maxf(warm, lit)))
	var wide := size.x * 0.46
	Brush.fit(self, ghost.drift, Rect2(12.0, 14.0, wide - 12.0, size.y - 28.0), Color.WHITE if known else Brush.SHADOW)
	Brush.frame(self, box.grow(2.0 * lit), Color(Brush.INK, 0.55 + 0.3 * warm).lerp(Brush.RED, lit))
	var x := wide + (size.x - wide - 6.0) * 0.5
	var middle := size.y * 0.5
	if not known:
		Brush.write(self, "?", x, middle + 20.0, 64, Color(Brush.INK, 0.6), 0.5)
		return
	Brush.write(self, ghost.title, x, middle - 24.0, 36, Brush.INK.lerp(Brush.RED, lit), 0.5)
	Brush.write(self, "쓰러뜨린 수", x, middle + 14.0, 26, Color(Brush.INK, 0.7), 0.5)
	Brush.write(self, str(GhostTally.felled_of(ghost.id)), x, middle + 50.0, 40, Brush.INK, 0.5)
