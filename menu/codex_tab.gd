class_name CodexTab
extends MenuCell
## 도감의 두 갈래 가운데 하나. 이름과 모은 수.

var title := ""
var found := 0
var whole := 0
## 지금 펼친 갈래인가. chosen은 방향키가 여기에 와 있을 때만 켜진다.
var shown := false:
	set(yes):
		shown = yes
		queue_redraw()


func _draw() -> void:
	var color := Color(Brush.INK, 1.0 if shown else 0.5 + 0.3 * warm).lerp(Brush.RED, lit)
	Brush.write(self, title, 0.0, 44.0, 52, color)
	var x := Brush.wide(title, 52) + 16.0
	Brush.write(self, "%d/%d" % [found, whole], x, 43.0, 38, color)
	if shown:
		Brush.underline(self, -6.0, 50.0, x + Brush.wide("%d/%d" % [found, whole], 38) + 14.0, 8.0, Brush.RED if chosen else Brush.INK)
