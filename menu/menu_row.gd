class_name MenuRow
extends Control
## 메뉴 한 줄. 고르면 붉어지고 앞으로 나오며 밑에 붓선이 그어진다. 오른쪽에 켬/끔이나 눈금을 달 수 있다.

signal pointed
signal pressed
## 눈금을 눌러 값을 바로 정했다.
signal marked(value: int)

enum Kind { PLAIN, SWITCH, STEPS }

const FONT := preload("res://ui/font/NanumBrushScript-Regular.ttf")
const LINE := preload("res://map/border.png")
const INK := Color(0.11, 0.098, 0.115)
const RED := Color(0.66, 0.14, 0.19)
const PAPER := Color(0.945, 0.918, 0.86, 0.9)
const HASTE := 16.0
const STEP := 19.0
const MARK := Vector2(9.0, 26.0)

var text := ""
var kind := Kind.PLAIN
var most := 10
var value := 0:
	set(to):
		value = to
		queue_redraw()
var letter := 46
var ink := INK
var rim := PAPER
var hot := RED
## 밑줄을 글자처럼 붉게 긋는다. 어두운 바탕에서 쓴다.
var red_line := false
var chosen := false

var _lit := 0.0


func _init() -> void:
	mouse_default_cursor_shape = CURSOR_POINTING_HAND


func _process(delta: float) -> void:
	var goal := 1.0 if chosen else 0.0
	if _lit != goal:
		_lit = move_toward(lerpf(_lit, goal, 1.0 - exp(-HASTE * delta)), goal, delta * 0.1)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion:
		pointed.emit()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pointed.emit()
		var mark := ceili((event.position.x - _marks_from()) / STEP)
		if kind == Kind.STEPS and mark >= 0:      # 첫 눈금 바로 왼쪽을 누르면 0
			marked.emit(mini(mark, most))
		elif kind != Kind.STEPS:
			pressed.emit()


func _draw() -> void:
	var tall := roundi(letter * (1.0 + 0.16 * _lit))
	var base := size.y * 0.5 + tall * 0.27
	var color := ink.lerp(hot, _lit)
	var wide := FONT.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
	var end := wide if kind == Kind.PLAIN else size.x
	if red_line:
		Brush.underline(self, -6.0, base + tall * 0.18, end + 22.0, 7.0, hot, _lit)
	else:
		draw_texture_rect_region(LINE, Rect2(-6.0, base + tall * 0.14, (end + 26.0) * _lit, letter * 0.2), Rect2(0, 0, 900.0 * maxf(_lit, 0.01), 48), Color(1, 1, 1, 0.85))
	_write(text, 0.0, base, tall, color)
	if kind == Kind.SWITCH:
		_write("켬" if value else "끔", size.x - letter * 0.9, base, tall, color)
	elif kind == Kind.STEPS:
		for i in most:
			var at := Vector2(_marks_from() + STEP * i + (STEP - MARK.x) * 0.5, (size.y - MARK.y) * 0.5)
			draw_rect(Rect2(at, MARK), color if i < value else Color(ink, 0.16))


func _marks_from() -> float:
	return size.x - STEP * most


func _write(words: String, x: float, base: float, tall: int, color: Color) -> void:
	draw_string_outline(FONT, Vector2(x, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, 10, rim)
	draw_string(FONT, Vector2(x, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, color)
