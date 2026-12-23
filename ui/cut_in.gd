class_name CutIn
extends CanvasLayer
## 깨닫는 순간. 싸움이 멈추고 색이 빠지고, 굵은 붓이 화면을 가로지르고, 이름이 새겨지고, 붉은 도장이 찍힌다.

signal finished

## 이루는 때(초): 붓이 지나갈 때, 이름, 도장, 한마디, 걷히기 시작할 때, 끝
const BRUSH_AT := 0.14
const NAME_AT := 0.32
const STAMP_AT := 0.66
const LINE_AT := 0.80
const LEAVE_AT := 1.5
const LEAVE := 0.28
## 이미 본 깨달음은 이만큼 지나면 넘길 수 있다.
const SKIP_AFTER := 0.4

var _tween: Tween
var _clock := 0.0
var _seen_before := false

@onready var _gray: ColorRect = $Gray
@onready var _board: Control = $Board
@onready var _brush: Control = $Board/Brush
@onready var _name: Label = $Board/Name
@onready var _line: Label = $Board/Line
@onready var _stamp: TextureRect = $Board/Stamp


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	hide()


func playing() -> bool:
	return visible


func play(title: String, line: String, seen_before: bool) -> void:
	_seen_before = seen_before
	_clock = 0.0
	_name.text = title
	_line.text = line
	_brush.set(&"reach", 0.0)
	_board.modulate.a = 1.0
	for later: CanvasItem in [_name, _line, _stamp]:
		later.modulate.a = 0.0
	_fit()
	show()
	Halt.hold(get_tree(), &"awaken")
	$Gong.play()
	var home := _name.position.x
	_name.position.x = home - 70.0
	_stamp.scale = Vector2.ONE * 2.2
	_stamp.rotation = -0.24
	_set_gray(0.0)
	_tween = create_tween().set_parallel().set_ignore_time_scale().set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tween.tween_method(_set_gray, 0.0, 1.0, 0.12)
	_tween.tween_property(_brush, "reach", 1.0, 0.26).set_delay(BRUSH_AT).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_name, "modulate:a", 1.0, 0.14).set_delay(NAME_AT)
	_tween.tween_property(_name, "position:x", home, 0.30).set_delay(NAME_AT).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	_tween.tween_property(_stamp, "modulate:a", 1.0, 0.05).set_delay(STAMP_AT)
	_tween.tween_property(_stamp, "scale", Vector2.ONE, 0.10).set_delay(STAMP_AT).set_ease(Tween.EASE_IN)
	_tween.tween_callback($Thump.play).set_delay(STAMP_AT + 0.07)
	_tween.tween_method(_quake, 1.0, 0.0, 0.22).set_delay(STAMP_AT + 0.09)
	_tween.tween_property(_line, "modulate:a", 1.0, 0.18).set_delay(LINE_AT)
	_tween.tween_property(_board, "modulate:a", 0.0, LEAVE).set_delay(LEAVE_AT)
	_tween.tween_method(_set_gray, 1.0, 0.0, LEAVE).set_delay(LEAVE_AT)
	_tween.finished.connect(_finish)


func _process(delta: float) -> void:
	if visible:
		_clock += delta / maxf(Engine.time_scale, 0.001)


## 이미 본 깨달음은 스페이스나 엔터나 왼쪽 클릭으로 넘긴다. 달리는 키로는 넘어가지 않는다.
func _input(event: InputEvent) -> void:
	if not visible:
		return
	var press: bool = event.is_action_pressed(&"choose") or (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT)
	if not press or event.is_echo():
		return
	get_viewport().set_input_as_handled()
	if _seen_before and _clock > SKIP_AFTER:
		_tween.custom_step(LEAVE_AT + LEAVE)


func _finish() -> void:
	hide()
	Halt.release(get_tree(), &"awaken")
	finished.emit()


func _fit() -> void:
	var view := get_viewport().get_visible_rect().size
	var wide := _name.get_theme_font(&"font").get_string_size(_name.text, HORIZONTAL_ALIGNMENT_LEFT, -1, _name.get_theme_font_size(&"font_size")).x
	var side := _stamp.size.x
	var left := (view.x - wide - side - 34.0) * 0.5
	_name.position = Vector2(left, view.y * 0.5 - _name.size.y * 0.5 + 4.0)
	_stamp.position = Vector2(left + wide + 34.0, view.y * 0.5 - side * 0.5 - 8.0)
	_stamp.pivot_offset = _stamp.size * 0.5


func _set_gray(much: float) -> void:
	(_gray.material as ShaderMaterial).set_shader_parameter(&"much", much)


func _quake(much: float) -> void:
	_board.position = Vector2(randf_range(-7.0, 7.0), randf_range(-5.0, 5.0)) * much if Settings.shake else Vector2.ZERO
