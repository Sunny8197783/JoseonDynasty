extends MenuPage
## 직업: 고르면 왼쪽에 서 있는 주인공이 바로 갈아입는다. 잠긴 직업도 입어 볼 수는 있지만, 열어야 그 모습으로 싸운다.

@export var book: JobBook

const CELL := Vector2(302, 268)
const GRID := 62.0
const CHOOSE := Vector2(360, 84)
## 무엇으로 싸우는가
const HOLDS := {Job.Weapon.SWORD: "처음 드는 무기   검", Job.Weapon.HEAVEN: "처음 드는 무기   천벌"}

var _choose := BrushButton.new()


func _fill() -> void:
	across = book.jobs.size()
	var gap := (size.x - CELL.x * across) / maxf(across - 1, 1)
	for i in book.jobs.size():
		var cell := JobCell.new()
		cell.job = book.jobs[i]
		cell.size = CELL
		cell.position = Vector2((CELL.x + gap) * i, GRID)
		add_child(cell)
		cells.append(cell)
	_choose.size = CHOOSE
	_choose.position = Vector2((size.x - CHOOSE.x) * 0.5, size.y - CHOOSE.y + 8.0)
	_choose.pressed.connect(pick)
	add_child(_choose)


func refresh() -> void:
	var now := _now()
	for i in cells.size():
		(cells[i] as JobCell).worn = book.jobs[i] == book.chosen()
		cells[i].queue_redraw()
	_choose.visible = now != book.chosen()
	_choose.text = "이 직업으로 싸우기" if now.opened() else "열기"
	_choose.price = 0 if now.opened() else now.price
	_choose.faint = not now.opened() and Purse.have() < now.price
	queue_redraw()


## 지금 직업부터 보인다.
func arrive() -> void:
	at = book.jobs.find(book.chosen())
	for i in cells.size():
		cells[i].chosen = i == at
	refresh()


## 입어만 본 옷은 도로 벗는다.
func leave() -> void:
	tried.emit(book.chosen())


func can_buy() -> bool:
	return book.jobs.any(func(it: Job) -> bool: return not it.opened() and it.price <= Purse.have())


func point(index: int) -> void:
	var before := at
	super(index)
	if at != before:
		tried.emit(_now())


## 마우스로 누른 직업이 열려 있으면 바로 고른 것이다.
func _press(index: int) -> void:
	super(index)
	if _now().opened() and _now() != book.chosen():
		_wear()


func pick() -> void:
	if _now() == book.chosen():
		return
	if _now().opened():
		_wear()
	elif _may_buy():
		_choose.thump()
		if Purse.buy(&"job", _now().id, _now().price):
			book.choose(_now())
			tried.emit(_now())
			_bought()


func _wear() -> void:
	book.choose(_now())
	tried.emit(_now())
	turned.emit()
	refresh()


func _now() -> Job:
	return book.jobs[at]


func _draw() -> void:
	Brush.write(self, "직업", 0.0, 44.0, 58)
	Brush.write(self, "누구로 싸울지 고른다", 118.0, 42.0, 34, Color(Brush.INK, 0.8))
	var now := _now()
	var middle := size.x * 0.5
	for i in cells.size():
		Brush.write(self, HOLDS[book.jobs[i].weapon], cells[i].position.x + CELL.x * 0.5, GRID + CELL.y + 40.0, 34, Color(Brush.INK, 1.0 if i == at else 0.65), 0.5)
	if now == book.chosen():
		Brush.write(self, "지금 이 모습으로 싸운다", middle, size.y - 24.0, 38, Brush.GOLD, 0.5)
	elif _choose.faint:
		Brush.write(self, "엽전이 모자란다", size.x, size.y - 24.0, 30, Brush.RED, 1.0)
