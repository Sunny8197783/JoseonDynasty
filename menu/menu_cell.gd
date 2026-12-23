class_name MenuCell
extends Control
## 고르거나 누를 수 있는 칸 하나. 누를 때가 아니라 뗄 때 알린다. 누른 채 끌면 장을 넘기는 것이라 알리지 않는다.

signal pressed

## 누른 채 이만큼 움직이면 끌기로 친다(픽셀).
const SLIP := 12.0
const HASTE := 16.0
const NOWHERE := Vector2.INF

## 지금 고른 칸인가
var chosen := false

## 고른 만큼과 마우스가 올라온 만큼(0~1). 천천히 따라간다.
var lit := 0.0
var warm := 0.0

var _near := false
var _from := NOWHERE


func _init() -> void:
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(func() -> void: _near = true)
	mouse_exited.connect(func() -> void: _near = false)


func _process(delta: float) -> void:
	var to_lit := 1.0 if chosen else 0.0
	var to_warm := 1.0 if _near else 0.0
	if lit != to_lit or warm != to_warm:
		lit = _follow(lit, to_lit, delta)
		warm = _follow(warm, to_warm, delta)
		queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseMotion and _from != NOWHERE and event.global_position.distance_to(_from) > SLIP:
		_from = NOWHERE
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_from = event.global_position
		elif _from != NOWHERE:
			_from = NOWHERE
			if Rect2(Vector2.ZERO, size).has_point(event.position):
				pressed.emit()


static func _follow(from: float, to: float, delta: float) -> float:
	return move_toward(lerpf(from, to, 1.0 - exp(-HASTE * delta)), to, delta * 0.2)
