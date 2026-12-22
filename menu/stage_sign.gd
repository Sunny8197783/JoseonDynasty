class_name StageSign
extends Control
## 메인 화면에 걸린 작은 족자. 지금 고른 스테이지의 번호와 이름, 가장 잘한 기록을 보여 준다. 누르면 귀신 정보가 펼쳐진다.

signal pressed

const NEAR := 1.05

var _tween: Tween

@onready var record: Label = $Record


func _ready() -> void:
	mouse_default_cursor_shape = CURSOR_POINTING_HAND
	mouse_entered.connect(_lean.bind(NEAR))
	mouse_exited.connect(_lean.bind(1.0))


func write(stage: Stage) -> void:
	($Number as Label).text = stage.label
	($Title as Label).text = stage.title
	record.text = _best(stage)


func _best(stage: Stage) -> String:
	if Save.dawns(stage.id) > 0:
		return "새벽을 본 밤   %d" % Save.dawns(stage.id)
	var whole := int(Save.best(stage.id))
	if whole == 0:
		return ""
	@warning_ignore("integer_division")
	return "최고 기록   %d:%02d" % [whole / 60, whole % 60]


func _lean(to: float) -> void:
	if _tween:
		_tween.kill()
	pivot_offset = Vector2(size.x * 0.5, 0.0)
	_tween = create_tween()
	_tween.tween_property(self, "scale", Vector2.ONE * to, 0.12)


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		pressed.emit()
