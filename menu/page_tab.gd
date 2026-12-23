class_name PageTab
extends MenuCell
## 아래에 놓인 탭 하나. 작은 먹 그림과 이름. 지금 장은 살짝 커지고 붉은 붓 밑줄이 그어진다.

const PICTURE := 54.0
const NAME := 32

var entry: PageEntry
## 이 장에 지금 살 수 있는 것이 있다. 작은 엽전으로 알린다.
var ready_to_buy := false:
	set(yes):
		ready_to_buy = yes
		queue_redraw()


func _draw() -> void:
	var hot := maxf(lit, warm * 0.35)
	var side := PICTURE * (1.0 + 0.20 * hot)
	var middle := Vector2(size.x * 0.5, 4.0 + PICTURE * 0.5 - 4.0 * hot)
	var ink := Color(1, 1, 1, lerpf(0.72, 1.0, maxf(lit, warm)))
	draw_texture_rect(entry.picture, Rect2(middle - Vector2.ONE * side * 0.5, Vector2.ONE * side), false, ink)
	var tall := roundi(NAME * (1.0 + 0.14 * lit))
	var base := size.y - 14.0
	var wide := Brush.wide(entry.title, tall)
	Brush.underline(self, (size.x - wide) * 0.5 - 12.0, base + 3.0, wide + 24.0, 7.0, Brush.RED, lit)
	Brush.write(self, entry.title, size.x * 0.5, base, tall, Brush.INK.lerp(Brush.RED, lit), 0.5)
	if ready_to_buy:
		var at := middle + Vector2(side * 0.5 + 2.0, -side * 0.34)
		draw_circle(at, 12.5, Brush.PAPER, true, -1.0, true)
		Brush.fit(self, Brush.COIN, Rect2(at - Vector2.ONE * 11.0, Vector2.ONE * 22.0))
