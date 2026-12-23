class_name Pause
extends CanvasLayer
## 멈춤 화면. 싸우다 Esc나 P를 누르거나 다른 창으로 가면 멈춘다.

## 메인 화면으로 돌아가겠다고 했다.
signal left
## 멈췄다.
signal opened

## 다른 창으로 가 있는가. 판을 새로 불러와도 이어진다.
static var _away := false

@export var run: Run
## 족자에 반쯤 가려 잘려 보이는 글자들. 멈춘 동안 감춘다.
@export var behind: Array[CanvasItem]

## 자동 시험처럼 창이 뒤에 있어도 흘러야 할 때 끈다.
var mind_focus := true

var _was_full := false

@onready var _panel: MenuPanel = $Panel
@onready var _build: BuildSheet = $Place/Build


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	hide()
	_panel.awake = false
	_panel.acted.connect(_on_acted)
	_panel.covered.connect(func(yes: bool) -> void: ($Place as Control).visible = not yes)


func open() -> void:
	if visible or not run.live():
		return
	Halt.hold(get_tree(), &"pause")
	show()
	_build.spread(run.growth)
	for word in behind:
		word.hide()
	_panel.awake = true
	$Panel/List.point(0)
	opened.emit()


func _on_acted(action: StringName) -> void:
	_panel.awake = false
	for word in behind:
		word.show()
	if action == &"resume":
		hide()
		Halt.release(get_tree(), &"pause")
	elif action == &"home":
		hide()      # 멈춘 싸움 위로 먹이 덮인다
		left.emit()


func _unhandled_key_input(event: InputEvent) -> void:
	if not visible and event.is_action_pressed(&"escape") and not event.is_echo() and run.live():
		get_viewport().set_input_as_handled()
		open()


## 카드가 걷히거나 새 판이 시작될 때 창이 뒤에 있으면 그때 멈춘다.
func _process(_delta: float) -> void:
	if _away and mind_focus:
		open()
	if OS.has_feature("web"):      # 전체 화면에서 누른 Esc는 브라우저가 가로채 전체 화면만 끈다
		var full := Settings.full()
		if _was_full and not full:
			open()
		_was_full = full


func _input(event: InputEvent) -> void:
	if event is InputEventKey or event is InputEventMouseButton:      # 누르고 있다면 돌아온 것이다
		_away = false


func _notification(what: int) -> void:
	if what in [NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_WM_WINDOW_FOCUS_OUT]:
		_away = true
	elif what in [NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_WM_WINDOW_FOCUS_IN]:
		_away = false
