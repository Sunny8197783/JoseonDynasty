class_name Pager
extends Control
## 옆으로 길게 펼쳐지는 두루마리. 한 번에 한 장을 가운데에 보이고, Q와 E, 아래 탭, 양 끝 화살표, 끌기로 옆 장으로 넘긴다.
## 지금 장과 밀려오는 옆 장만 그린다. 옆 장은 나무 축만 살짝 비쳐 넘길 수 있음을 알린다.

## 장이 부탁한 일(MenuPage.asked)
signal asked(action: StringName)
## 서 있는 주인공에게 이 직업의 옷을 입혀 본다.
signal tried(job: Job)
## 제목으로 돌아가겠다고 했다.
signal back

const PAPER := preload("res://menu/handscroll.png")
## 장면을 꾸민 화면 크기. 창이 더 크면 가운데에 놓는다.
const DRAWN_FOR := Vector2(1280, 720)
const TOP := 64.0
const LOW := 624.0
const LEFT := 64.0
const BESIDE := 420.0
const RIGHT := 1216.0
## 옆 장이 비쳐 보이는 너비
const PEEK := 40.0
## 종이 안에서 글과 그림이 놓이는 자리의 둘레
const INSIDE := Vector2(84, 44)
const TURN_SECONDS := 0.2
const UNROLL_SECONDS := 0.42
## 이만큼 넘게 끌면 넘어간다(화면 너비의 몫).
const FAR_ENOUGH := 0.15
const TAB := Vector2(136, 90)

## "시작하기"를 누르면 먼저 보이는 장
const FIRST := &"stage"

@export var entries: Array[PageEntry] = []

## 끄면 키도 마우스도 받지 않는다.
var awake := false:
	set(yes):
		awake = yes
		_grab = INF
		_dragging = false
		_armed = false
		mouse_behavior_recursive = MOUSE_BEHAVIOR_INHERITED if yes else MOUSE_BEHAVIOR_DISABLED
var pages: Array[MenuPage] = []
var at := 0

var _sheets: Array[NinePatchRect] = []
var _tabs: Array[PageTab] = []
## 양 끝의 꺾쇠 둘과, 아래 탭 양쪽에 키를 적은 동그라미 둘
var _arrows: Array[PageArrow] = []
## 지금 보고 있는 자리. 넘기는 동안에는 두 장 사이의 값이다.
var _place := 0.0
## 한 번이라도 펼쳤는가
var _unrolled := false
## 두루마리가 펼쳐진 정도(0~1)
var _open := 1.0
var _turn: Tween
## 마우스로 잡은 자리와 그때의 _place
var _grab := INF
var _grab_place := 0.0
var _dragging := false
## 스페이스를 이 화면에서 눌렀는가. 앞 화면에서 누른 채 넘어온 것은 치지 않는다.
var _armed := false

@onready var purse: PurseMark = $Purse
@onready var _tick: AudioStreamPlayer = $Tick
@onready var _slide: AudioStreamPlayer = $Slide
@onready var _pay: AudioStreamPlayer = $Pay


func _ready() -> void:
	for entry in entries:
		_add(entry)
	for i in 4:
		var arrow := PageArrow.new()
		arrow.way = 1 if i % 2 else -1
		arrow.key = ["", "", "Q", "E"][i]
		arrow.size = Vector2(56, 120) if i < 2 else Vector2(56, 56)
		arrow.pressed.connect(func() -> void: turn_to(at + arrow.way))
		add_child(arrow)
		_arrows.append(arrow)
	purse.move_to_front()      # 받은 엽전을 알리는 띠가 종이 위로 걸친다
	resized.connect(_lay)


func _add(entry: PageEntry) -> void:
	var sheet := NinePatchRect.new()
	sheet.texture = PAPER
	sheet.patch_margin_left = 100
	sheet.patch_margin_right = 100
	sheet.patch_margin_top = 56
	sheet.patch_margin_bottom = 56
	sheet.mouse_filter = MOUSE_FILTER_PASS
	add_child(sheet)
	_sheets.append(sheet)
	var page: MenuPage = entry.page.instantiate()
	page.size = Vector2(RIGHT - (BESIDE if entry.beside_hero else LEFT), LOW - TOP) - INSIDE * 2.0
	page.asked.connect(asked.emit)
	page.tried.connect(tried.emit)
	page.turned.connect(_tick.play)
	page.spent.connect(_on_spent)
	sheet.add_child(page)
	pages.append(page)
	var tab := PageTab.new()
	tab.entry = entry
	tab.size = TAB
	tab.pressed.connect(turn_to.bind(_tabs.size()))
	add_child(tab)
	_tabs.append(tab)


## 모든 장을 보이지 않게 한 번씩 그려 둔다. 작게 줄인 그림이 이때 만들어져서 처음 넘길 때 끊기지 않는다.
## 첫 장면의 빈 종이가 가만히 있는 동안(Intro.STILL) 끝나므로 멈칫하는 것이 보이지 않는다.
func warm_up() -> void:
	modulate.a = 0.0
	show()
	for i in pages.size():
		_sheets[i].show()
		pages[i].show()
		await get_tree().process_frame
		await get_tree().process_frame
		if _unrolled:
			return
	hide()


## 두루마리를 펼친다. at_once면 이미 펼쳐진 채로 나온다.
func unroll(id: StringName, at_once: bool) -> void:
	at = maxi(entries.find_custom(func(entry: PageEntry) -> bool: return entry.id == id), 0)
	_place = at
	_open = 1.0 if at_once else 0.0
	_unrolled = true
	modulate.a = 1.0
	show()
	for page in pages:
		page.refresh()
	pages[at].arrive()
	mark()
	_lay()
	if not at_once:
		_slide.play()
		_begin().tween_method(_set_open, 0.0, 1.0, UNROLL_SECONDS)


## 두루마리를 말아 거둔다.
func roll_up() -> Signal:
	pages[at].leave()
	_begin().tween_method(_set_open, _open, 0.0, 0.22)
	return _turn.finished


## 그 장으로 넘긴다.
func turn_to(index: int) -> void:
	index = clampi(index, 0, pages.size() - 1)
	if index != at:
		pages[at].leave()
		_slide.play()
		at = index
		pages[at].arrive()
	mark()
	_begin().tween_method(_set_place, _place, float(at), TURN_SECONDS + 0.06 * maxf(absf(at - _place) - 1.0, 0.0))


## 넘기는 중인가
func turning() -> bool:
	return _dragging or not is_equal_approx(_place, at) or _open < 1.0


## 탭의 밑줄과 작은 엽전(살 것이 있다)을 고친다. 엽전은 첫 판을 하고 난 뒤부터 보인다.
func mark() -> void:
	var played := Save.count() > 0
	for i in _tabs.size():
		_tabs[i].chosen = i == at
		_tabs[i].ready_to_buy = played and pages[i].can_buy()


## 주인공이 서 있는 자리의 화면 좌표(발)
func hero_spot() -> Vector2:
	var out := (size - DRAWN_FOR) * 0.5
	return Vector2(236.0 + out.x, LOW - 26.0 + out.y)


## 주인공이 보이는 정도(0~1). 옆에 주인공이 서는 장에서만 보인다.
func beside() -> float:
	var there := 0.0
	for i in entries.size():
		if entries[i].beside_hero:
			there = maxf(there, 1.0 - absf(_place - i) * 1.6)
	return clampf(there, 0.0, 1.0) * _open


func _begin() -> Tween:
	if _turn:
		_turn.kill()
	_turn = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	return _turn


func _set_open(to: float) -> void:
	_open = to
	_lay()


func _set_place(to: float) -> void:
	_place = to
	_lay()


## 모든 것을 제자리에 놓는다. 창 크기가 바뀌거나 넘기는 동안 부른다.
func _lay() -> void:
	var out := (size - DRAWN_FOR) * 0.5
	for i in _sheets.size():
		var off := _place - i
		var sheet := _sheets[i]
		sheet.visible = absf(off) < 2.0 and (_open >= 1.0 or i == at)
		if not sheet.visible:
			continue
		var home := (BESIDE if entries[i].beside_hero else LEFT) + out.x
		var wide := RIGHT + out.x - home
		var x := lerpf(home, PEEK - wide, off) if off >= 0.0 else lerpf(home, size.x - PEEK, -off)
		var shown := lerpf(96.0, wide, _open)
		sheet.position = Vector2(x + (wide - shown) * 0.5, TOP + out.y)
		sheet.size = Vector2(shown, LOW - TOP)
		sheet.modulate.a = minf(_open * 5.0, 1.0)
		pages[i].visible = absf(off) < 0.999
		pages[i].position = Vector2((shown - pages[i].size.x) * 0.5, INSIDE.y)
		pages[i].modulate.a = smoothstep(0.62, 1.0, _open)
	for i in _tabs.size():
		_tabs[i].position = Vector2(size.x * 0.5 + (i - _tabs.size() * 0.5) * TAB.x, size.y - TAB.y - 2.0 - out.y * 0.5)
		_tabs[i].modulate.a = _open
	for arrow in _arrows:
		arrow.visible = _open >= 1.0 and at + arrow.way >= 0 and at + arrow.way < pages.size()
		if arrow.key:
			arrow.position = Vector2(size.x * 0.5 + arrow.way * (_tabs.size() * TAB.x * 0.5 + 26.0) - 28.0, size.y - 74.0 - out.y * 0.5)
		else:
			arrow.position = Vector2(-7.0 if arrow.way < 0 else size.x - 49.0, (TOP + LOW - 120.0) * 0.5 + out.y)
	purse.position = Vector2(size.x * 0.5 - purse.size.x * 0.5, out.y * 0.5)


func _on_spent() -> void:
	_pay.play()
	purse.change()
	mark()


func _unhandled_key_input(event: InputEvent) -> void:
	if not awake or not is_visible_in_tree() or not event is InputEventKey:
		return
	if event.is_action(&"choose"):
		if event.is_pressed():
			_armed = _armed or not event.is_echo()
		elif _armed:      # 누를 때가 아니라 뗄 때
			_armed = false
			if not turning():
				pages[at].pick()
	elif not event.is_pressed():
		return
	elif event.is_action(&"escape"):
		if not event.is_echo():
			back.emit()
	elif event.physical_keycode == KEY_Q or event.physical_keycode == KEY_E:
		if not event.is_echo():
			turn_to(at + (1 if event.physical_keycode == KEY_E else -1))
	else:
		_move(event)
	if is_inside_tree():
		get_viewport().set_input_as_handled()


func _move(event: InputEvent) -> void:
	for pair: Array in [[&"left", Vector2i.LEFT], [&"right", Vector2i.RIGHT], [&"up", Vector2i.UP], [&"back", Vector2i.DOWN]]:
		if event.is_action(pair[0]) and not pages[at].move(pair[1]) and pair[1].x != 0 and not event.is_echo():
			turn_to(at + pair[1].x)


## 끌기는 칸 위에서 시작해도 되도록 먼저 본다. 칸은 끈 것을 스스로 알고 눌림으로 치지 않는다.
func _input(event: InputEvent) -> void:
	if not awake or not is_visible_in_tree() or _open < 1.0:
		return
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed:
			_grab = event.position.x
			_grab_place = _place
		elif _grab != INF:
			var slip: float = event.position.x - _grab
			_grab = INF
			if _dragging:
				_dragging = false
				turn_to(at - int(signf(slip)) if absf(slip) > size.x * FAR_ENOUGH else at)
	elif event is InputEventMouseMotion and _grab != INF:
		var slip: float = event.position.x - _grab
		if not _dragging and absf(slip) > MenuCell.SLIP:
			_dragging = true
			if _turn:
				_turn.kill()
		if _dragging:
			var to := _grab_place - slip / (size.x - PEEK * 2.0)
			_set_place(clampf(to, -0.06, pages.size() - 0.94))      # 첫 장과 끝 장에서는 조금만 끌린다
