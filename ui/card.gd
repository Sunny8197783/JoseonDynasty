class_name Card
extends Control
## 족자 한 장. 강화의 갈래와 그림과 이름, 한 줄 설명, 고르면 얼마나 오르는지, 몇 번째 고르는 것인지를 보여 준다.

signal pointed
signal pressed

const INK := Color(0.11, 0.098, 0.115)
const RED := Color(0.66, 0.14, 0.19)
const DOT := 5.5
const DOT_STEP := 21.0

var _upgrade: Upgrade
var _have := 0
var _home := Vector2.ZERO
var _tween: Tween

@onready var _picture: TextureRect = $Picture
@onready var _title: Label = $Title
@onready var _line: Label = $Line
@onready var _dots: Control = $Dots
@onready var _sort: Label = get_node_or_null(^"Sort")
@onready var _gain: Label = get_node_or_null(^"Gain")
@onready var _total: Label = get_node_or_null(^"Total")


func _ready() -> void:
	mouse_entered.connect(pointed.emit)
	_dots.draw.connect(_draw_dots)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()


## home에 걸고 위에서부터 펼친다.
func unroll(upgrade: Upgrade, have: int, job: StringName, home: Vector2, after: float) -> void:
	_upgrade = upgrade
	_have = have
	_home = home
	position = home
	z_index = 0
	_write(upgrade, have, job)
	_dots.queue_redraw()
	pivot_offset = Vector2(size.x * 0.5, 0.0)
	scale = Vector2(1.0, 0.06)
	modulate = Color(1, 1, 1, 0)
	show()
	_begin().tween_property(self, "scale", Vector2.ONE, 0.32).set_delay(after).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate", Color.WHITE, 0.10).set_delay(after)


## 카드에 그림과 말을 적는다.
func _write(upgrade: Upgrade, have: int, job: StringName) -> void:
	_picture.texture = upgrade.picture_for(job)
	_title.text = upgrade.title
	var step := upgrade.after(have)
	_line.text = step.line if step else upgrade.line
	_sort.text = upgrade.sort_of(have)
	_gain.text = upgrade.gain(have)
	_total.text = upgrade.total(have)


## 고르려는 카드는 앞으로 나오고 나머지는 물러난다.
func stand_out(yes: bool) -> void:
	z_index = 1 if yes else 0
	_begin().tween_property(self, "scale", Vector2.ONE * (1.05 if yes else 0.96), 0.12)
	_tween.tween_property(self, "position", _home + Vector2(0, -8.0 if yes else 10.0), 0.12)
	_tween.tween_property(self, "modulate", Color.WHITE if yes else Color(0.66, 0.64, 0.66), 0.12)


func roll_up() -> void:
	_begin().tween_property(self, "scale", Vector2(0.96, 0.06), 0.16).set_ease(Tween.EASE_IN)
	_tween.tween_property(self, "modulate:a", 0.0, 0.06).set_delay(0.12)


## 고른 카드가 불쑥 커졌다가 사라진다.
func take() -> Signal:
	_have += 1
	_dots.queue_redraw()
	_begin().tween_property(self, "scale", Vector2.ONE * 1.14, 0.12).set_ease(Tween.EASE_OUT)
	_tween.tween_property(self, "modulate", Color.WHITE, 0.10)
	_tween.chain().tween_property(self, "modulate:a", 0.0, 0.18).set_delay(0.12)
	return _tween.finished


func _begin() -> Tween:
	if _tween:
		_tween.kill()
	_tween = create_tween().set_parallel().set_ignore_time_scale().set_trans(Tween.TRANS_QUAD)
	return _tween


## 까만 점은 익힌 만큼, 붉은 고리는 이번에 채울 자리
func _draw_dots() -> void:
	if _upgrade == null or _upgrade.steps.size() < 2:
		return
	for i in _upgrade.steps.size():
		var at := Vector2(size.x * 0.5 + (i - (_upgrade.steps.size() - 1) * 0.5) * DOT_STEP, DOT * 2.0)
		if i < _have:
			_dots.draw_circle(at, DOT, INK, true, -1.0, true)
		else:
			_dots.draw_circle(at, DOT, RED if i == _have else Color(INK, 0.35), false, 2.4 if i == _have else 1.3, true)
