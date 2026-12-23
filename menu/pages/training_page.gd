extends MenuPage
## 수련: 엽전으로 몸을 단련한다. 한 번 올리면 다음 밤부터 늘 그만큼 세다.

@export var book: TrainingBook

const CELL := Vector2(320, 148)
const GAP := 12.0
const GRID := 62.0
const BUY := Vector2(330, 84)

var _buy := BrushButton.new()


func _fill() -> void:
	across = 3
	for i in book.trainings.size():
		var cell := TrainingCell.new()
		cell.training = book.trainings[i]
		cell.size = CELL
		@warning_ignore("integer_division")
		cell.position = Vector2((CELL.x + GAP) * (i % across), GRID + (CELL.y + GAP) * (i / across))
		add_child(cell)
		cells.append(cell)
	_buy.size = BUY
	_buy.position = Vector2(size.x - BUY.x, size.y - BUY.y + 8.0)
	_buy.pressed.connect(pick)
	add_child(_buy)


func refresh() -> void:
	var now := _now()
	for cell in cells:
		cell.queue_redraw()
	_buy.visible = now.price() > 0
	_buy.text = "올리기"
	_buy.price = now.price()
	_buy.faint = Purse.have() < now.price()
	queue_redraw()


func can_buy() -> bool:
	return book.trainings.any(func(it: Training) -> bool: return it.price() > 0 and it.price() <= Purse.have())


func pick() -> void:
	if not _may_buy():
		return
	_buy.thump()
	if _now().buy():
		(cells[at] as TrainingCell).swell()
		_bought()


func _now() -> Training:
	return book.trainings[at]


func _draw() -> void:
	Brush.write(self, "수련", 0.0, 44.0, 58)
	Brush.write(self, "한 번 올리면 밤마다 늘 그만큼 강하다", 118.0, 42.0, 34, Color(Brush.INK, 0.8))
	var now := _now()
	var base := GRID + (CELL.y + GAP) * 2.0 + 48.0
	Brush.write(self, now.title, 4.0, base, 46)
	Brush.write(self, now.line, Brush.wide(now.title, 46) + 26.0, base, 36, Color(Brush.INK, 0.86))
	if now.price() == 0:
		Brush.write(self, "다 익혔다", size.x - 20.0, base, 46, Brush.GOLD, 1.0)
	elif _buy.faint:
		Brush.write(self, "엽전이 모자란다", _buy.position.x - 18.0, base, 34, Brush.RED, 1.0)
