class_name RelicCell
extends MenuCell
## 무구 한 칸. 잠긴 것은 먹에 덮여 있고 아래에 값이 적힌다. 열면 먹이 걷힌다.

const REVEAL_SECONDS := 0.7

var relic: Upgrade
## 지금 고른 직업. 그림 속의 사람이 이 사람이다.
var job: StringName
var title := ""
var number := 0

## 먹이 걷힌 정도(0~1). 여는 순간에만 움직인다.
var _cleared := 1.0


func reveal() -> void:
	_cleared = 0.0
	create_tween().tween_method(_set_cleared, 0.0, 1.0, REVEAL_SECONDS)


func _set_cleared(to: float) -> void:
	_cleared = to
	queue_redraw()


func _draw() -> void:
	var box := Rect2(Vector2.ZERO, size)
	var open := relic.opened()
	draw_rect(box.grow(-5.0), Color(Brush.INK, 0.03 + 0.05 * maxf(warm, lit)))
	var picture := Rect2(12.0, 14.0, size.x - 24.0, size.x - 24.0)
	if not open:      # 이름과 값이 두 줄이라 위로 조금 올린다
		picture = Rect2(20.0, 12.0, size.x - 40.0, size.x - 40.0)
	Brush.fit(self, relic.picture_for(job), picture, Color(1, 1, 1, _cleared if open else 0.4), false, (1.0 if open else 0.94) + 0.05 * lit)
	var blot := 0.0 if not open else _cleared
	if blot < 1.0:
		Brush.blot(self, picture.grow(8.0 + 46.0 * blot), number, Color(1, 1, 1, 0.92 * (1.0 - blot)))
	Brush.write(self, title, size.x * 0.5, size.y - 46.0 if not open else size.y - 28.0, 38, Brush.INK.lerp(Brush.RED, lit), 0.5)
	if not open:
		var faint := 1.0 if Purse.have() >= relic.price else 0.5
		Brush.coins(self, relic.price, size.x * 0.5, size.y - 14.0, 32, Color(Brush.INK, faint), 0.5, faint)
	Brush.frame(self, box.grow(2.0 * lit), Color(Brush.INK, 0.55 + 0.3 * warm).lerp(Brush.RED, lit))
