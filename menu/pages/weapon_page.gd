extends MenuPage
## 무구: 밤에 레벨이 오르면 나오는 무기들. 잠긴 것은 엽전으로 열고, 열면 다음 밤 첫 레벨업에 꼭 나온다.

@export var relics: Array[Upgrade] = []
@export var paths: Array[WeaponPath] = []
@export var book: JobBook

const CELL := Vector2(140, 196)
const GAP := 12.0
const GRID := 62.0
## 오른쪽에 크게 보이는 자리
const SIDE := 640.0
const OPEN := Vector2(300, 76)
const ONLY_SWORD := "무당은 처음부터 쓰는 무기"
const HOW := "카드로 세 번 고르고 계속 쓰면 깨닫는다"

var _open := BrushButton.new()


func _fill() -> void:
	across = 4
	for i in relics.size():
		var cell := RelicCell.new()
		cell.relic = relics[i]
		cell.title = _path(relics[i]).title
		cell.number = i
		cell.size = CELL
		@warning_ignore("integer_division")
		cell.position = Vector2((CELL.x + GAP) * (i % across), GRID + (CELL.y + GAP) * (i / across))
		add_child(cell)
		cells.append(cell)
	_open.text = "열기"
	_open.size = OPEN
	_open.position = Vector2(SIDE + (size.x - SIDE - OPEN.x) * 0.5, size.y - OPEN.y + 8.0)
	_open.pressed.connect(pick)
	add_child(_open)


func refresh() -> void:
	var now := _now()
	for cell: RelicCell in cells:
		cell.job = book.chosen().id
		cell.queue_redraw()
	_open.visible = not now.opened()
	_open.price = now.price
	_open.faint = Purse.have() < now.price
	queue_redraw()


func can_buy() -> bool:
	return relics.any(func(it: Upgrade) -> bool: return not it.opened() and it.price <= Purse.have())


func pick() -> void:
	if _now().opened() or not _may_buy():
		return
	_open.thump()
	if Purse.buy(&"relic", _now().id, _now().price):
		Save.part("choice")["new_relic"] = str(_now().id)      # 다음 밤 첫 레벨업에 꼭 나온다(Growth._bought)
		Save.write()
		(cells[at] as RelicCell).reveal()
		_bought()


func _now() -> Upgrade:
	return relics[at]


func _path(relic: Upgrade) -> WeaponPath:
	for path in paths:
		if path.weapon == relic.id:
			return path
	return null


func _draw() -> void:
	Brush.write(self, "무구", 0.0, 44.0, 58)
	Brush.write(self, "밤에 레벨이 오르면 골라 드는 무기", 118.0, 42.0, 34, Color(Brush.INK, 0.8))
	var now := _now()
	var middle := (SIDE + size.x) * 0.5
	draw_line(Vector2(SIDE - 16.0, 70.0), Vector2(SIDE - 16.0, size.y - 6.0), Color(Brush.INK, 0.22), 1.6, true)
	Brush.fit(self, now.picture_for(book.chosen().id), Rect2(middle - 115.0, 0.0, 230.0, 122.0))
	Brush.write(self, now.title, middle, 162.0, 50, Brush.INK, 0.5)
	Brush.write(self, now.steps[0].line, middle, 192.0, 34, Color(Brush.INK, 0.86), 0.5)
	if now.id == &"heaven":
		Brush.write(self, ONLY_SWORD, middle, 217.0, 26, Color(Brush.INK, 0.7), 0.5)
	_draw_ways(_path(now).ways, middle)
	var words := _news()
	if words and _open.visible:
		Brush.write(self, words, middle, size.y - OPEN.y + 5.0, 28, Brush.RED, 0.5)
	elif words:
		Brush.write(self, words, middle, size.y - 24.0, Brush.snug(words, 36, size.x - SIDE), Brush.GOLD, 0.5)


## 이 무구에 지금 알릴 것. 방금 연 천벌은 검객에게만 카드로 나온다.
func _news() -> String:
	if _open.visible:
		return "엽전이 모자란다" if _open.faint else ""
	if str(Save.part("choice").get("new_relic", "")) != str(_now().id):
		return ""
	if _now().job and _now().job != book.chosen().id:
		return "검객으로 싸우면 첫 레벨업에 나온다"
	return "다음 밤 첫 레벨업에 꼭 나온다"


## 이 무기가 갈 수 있는 두 깨달음과, 어떻게 여는지
func _draw_ways(ways: Array[Awakening], middle: float) -> void:
	const HEAD := "깨달음"
	var half := Brush.wide(HEAD, 30) * 0.5 + 14.0
	Brush.write(self, HEAD, middle, 258.0, 30, Color(Brush.INK, 0.7), 0.5)
	for side: float in [-1.0, 1.0]:
		draw_line(Vector2(middle + half * side, 249.0), Vector2(middle + 160.0 * side, 249.0), Color(Brush.INK, 0.3), 1.6, true)
	for i in ways.size():
		_draw_way(ways[i], Rect2(middle - 160.0 + 162.0 * i, 262.0, 158.0, 100.0), i)
	if not (_open.visible and _open.faint):      # 엽전이 모자라면 그 말만 적는다
		Brush.write(self, HOW, middle, 380.0, 28, Color(Brush.INK, 0.8), 0.5)


## 이 무기의 깨달음 하나. 아직 깨닫지 못했으면 먹 얼룩과 물음표
func _draw_way(way: Awakening, box: Rect2, number: int) -> void:
	var known := Save.level_of(&"awakening", way.id) > 0
	var picture := Rect2(box.position + Vector2((box.size.x - 68.0) * 0.5, 0.0), Vector2(68, 68))
	if known:
		Brush.fit(self, WayCell.picture_of(way, _now().picture, book.chosen().id), picture)
	else:
		Brush.blot(self, picture, number)
	Brush.write(self, way.title if known else "?", box.get_center().x, box.position.y + 91.0, 30, Brush.INK if known else Color(Brush.INK, 0.6), 0.5)
