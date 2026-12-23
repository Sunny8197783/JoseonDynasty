class_name BrushButton
extends MenuCell
## 붓으로 한 번에 쓸어 그은 넓은 단추. 마우스를 올리거나 고르면 붉어진다. price가 있으면 글 뒤에 엽전과 값을 적는다.

const STROKE := preload("res://menu/button.png")

var text := "":
	set(to):
		text = to
		queue_redraw()
var price := 0:
	set(to):
		price = to
		queue_redraw()
## 지금은 누를 수 없다(엽전이 모자란다).
var faint := false:
	set(yes):
		faint = yes
		mouse_default_cursor_shape = CURSOR_ARROW if yes else CURSOR_POINTING_HAND
		queue_redraw()
var tall := 46

var _beat := 0.0


## 눌렀을 때 움푹했다가 돌아온다.
func thump() -> void:
	pivot_offset = size * 0.5
	scale = Vector2(0.94, 0.90)
	create_tween().tween_property(self, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func _process(delta: float) -> void:
	super(delta)
	if chosen and not faint:      # 고른 단추는 천천히 숨을 쉰다
		_beat += delta
		queue_redraw()


func _draw() -> void:
	var hot := maxf(lit, warm)
	var color := Brush.INK.lerp(Brush.RED, hot)
	var words := Brush.PAPER
	if faint:
		color = Color(Brush.INK, 0.16)
		words = Color(Brush.INK, 0.62)
	var grow := size * (0.02 * hot + 0.012 * sin(_beat * 3.2) * lit)
	draw_texture_rect(STROKE, Rect2(-grow, size + grow * 2.0), false, color)
	var letter := roundi(tall * (1.0 + 0.04 * hot))
	var base := size.y * 0.5 + letter * 0.29
	if price == 0:
		Brush.write(self, text, size.x * 0.5, base, letter, words, 0.5)
		return
	var gap := letter * 0.42
	var whole := Brush.wide(text, letter) + gap + letter * 1.02 + Brush.wide(str(price), letter)
	var x := (size.x - whole) * 0.5
	Brush.write(self, text, x, base, letter, words)
	Brush.coins(self, price, x + Brush.wide(text, letter) + gap, base, letter, words, 0.0, 0.5 if faint else 1.0)
