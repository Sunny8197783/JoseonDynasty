class_name MenuList
extends Control
## 세로로 늘어선 줄들. 위아래와 스페이스, 또는 마우스로 고른다. 줄이 많아지면 알아서 촘촘해진다.

signal picked(index: int)
## 좌우 키로 값을 바꾸려 한다. step은 -1이나 1
signal turned(index: int, step: int)
## 눈금을 눌러 값을 정했다.
signal marked(index: int, value: int)

const GAP := 62.0
const LETTER := 46.0
## 줄이 하나뿐이면 이만큼 크게 보인다.
const ALONE := 1.4

## 먹이 덮인 어두운 바탕 위에 놓을 때 켠다. fill()보다 먼저 정한다.
@export var on_dark := false

## 꺼 두면 키를 받지 않는다. 마우스는 받는다.
var awake := true
## 탭이 펼쳐진 동안. 지금 탭에는 밑줄만 남기고, 붉은색은 족자 안의 고른 줄에 넘긴다.
var quiet := false:
	set(yes):
		quiet = yes
		for row in rows:
			row.hot = row.ink if quiet else (ResultBoard.RED_ON_DARK if on_dark else MenuRow.RED)
			row.queue_redraw()
var at := 0
var rows: Array[MenuRow] = []

@onready var _tick: AudioStreamPlayer = $Tick


## 줄을 새로 늘어놓는다.
func fill(titles: PackedStringArray) -> void:
	for row in rows:
		row.queue_free()
	rows.clear()
	for title in titles:
		var row := MenuRow.new()
		row.text = title
		if on_dark:
			row.ink = MenuRow.PAPER
			row.rim = Color.TRANSPARENT
			row.red_line = true
		row.pointed.connect(point.bind(rows.size()))
		row.pressed.connect(_pick.bind(rows.size()))
		row.marked.connect(_mark.bind(rows.size()))
		add_child(row)
		rows.append(row)
	quiet = quiet      # 새 줄도 지금 빛깔을 따른다
	at = clampi(at, 0, maxi(rows.size() - 1, 0))
	_line_up()


## 한 줄을 짚는다.
func point(index: int) -> void:
	if index == at and rows[index].chosen:
		return
	if index != at:
		_tick.play()
	at = index
	for i in rows.size():
		rows[i].chosen = i == at


func _ready() -> void:
	resized.connect(_line_up)


func _line_up() -> void:
	if rows.is_empty():
		return
	var big := ALONE if rows.size() == 1 else 1.0
	var gap := minf(GAP * big, size.y / rows.size())
	for i in rows.size():
		rows[i].letter = roundi(LETTER * minf(big, gap / GAP * 1.08))
		rows[i].position = Vector2(0.0, gap * i)
		rows[i].size = Vector2(size.x, gap)
		rows[i].chosen = i == at


func _unhandled_key_input(event: InputEvent) -> void:
	if not awake or rows.is_empty() or not is_visible_in_tree() or not event.is_pressed():
		return
	if event.is_action(&"up"):
		point(posmod(at - 1, rows.size()))
	elif event.is_action(&"back"):
		point((at + 1) % rows.size())
	elif event.is_action(&"left"):
		turned.emit(at, -1)
	elif event.is_action(&"right"):
		turned.emit(at, 1)
	elif event.is_action(&"choose") and not event.is_echo():
		picked.emit(at)
	else:
		return
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _pick(index: int) -> void:
	picked.emit(index)


func _mark(value: int, index: int) -> void:
	marked.emit(index, value)
