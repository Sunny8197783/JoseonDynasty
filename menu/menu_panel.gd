class_name MenuPanel
extends Control
## 왼쪽 세로 메뉴와, 고른 탭이 오른쪽에 걸리는 자리. 메인 화면과 멈춤 화면이 함께 쓴다.

## 화면이 없는 줄을 골랐다.
signal acted(action: StringName)
## 탭이 펼쳐지거나 걷혔다.
signal covered(yes: bool)

## 위에서부터 보일 차례대로
@export var entries: Array[MenuEntry] = []
## 아무 탭도 펼쳐지지 않았을 때 Esc를 누르면 할 일
@export var on_escape: MenuEntry

var awake := true:
	set(yes):
		awake = yes
		_list.awake = yes and not _screen
		mouse_behavior_recursive = MOUSE_BEHAVIOR_INHERITED if yes else MOUSE_BEHAVIOR_DISABLED

var _shown: Array[MenuEntry] = []
var _screen: MenuScreen
## 지금 펼쳐져 있는 탭
var _entry: MenuEntry

@onready var _list: MenuList = $List
@onready var _place: Control = $Place


func _ready() -> void:
	_list.picked.connect(func(index: int) -> void: pick(_shown[index]))
	_place.resized.connect(_center)
	refresh()


## 보일 줄을 다시 고른다. 무언가를 열어서 새 탭이 생겼을 때도 부른다.
func refresh() -> void:
	_shown = entries.filter(func(entry: MenuEntry) -> bool: return entry.shown())
	var titles := PackedStringArray()
	for entry in _shown:
		titles.append(entry.title)
	_list.fill(titles)


func count() -> int:
	return _shown.size()


func open() -> bool:
	return _screen != null


func pick(entry: MenuEntry) -> void:
	if not awake or (_screen and entry == _entry):
		return
	if not entry.screen:
		if _screen:      # 펼친 탭을 제대로 닫아야 가렸던 것이 돌아온다
			close()
		acted.emit(entry.action)
		return
	var before := _screen
	_take_down()
	_entry = entry
	_screen = entry.screen.instantiate()
	_place.add_child(_screen)
	_center()
	_screen.closed.connect(close)
	_screen.asked.connect(acted.emit)
	if entry in _shown:      # Esc로 열었을 때도 지금 어느 탭인지 보이게
		_list.point(_shown.find(entry))
	_screen.unroll(entry.title)
	_list.awake = false
	_list.quiet = true
	$Unroll.play()
	if not before:
		covered.emit(true)


## 펼친 탭을 걷고 메뉴로 돌아온다.
func close() -> void:
	if _screen:
		_take_down()
		_list.awake = awake
		_list.quiet = false
		covered.emit(false)


## 창 크기가 바뀌어도 족자를 가운데에 건다.
func _center() -> void:
	if _screen:
		_screen.position = (_place.size - _screen.size) * 0.5


func _take_down() -> void:
	if _screen:
		_screen.queue_free()
		_screen.hide()
		_screen = null


func _unhandled_key_input(event: InputEvent) -> void:
	if not awake or not is_visible_in_tree() or event.is_echo() or not event.is_action_pressed(&"escape"):
		return
	get_viewport().set_input_as_handled()
	if _screen:
		close()
	elif on_escape:
		pick(on_escape)
