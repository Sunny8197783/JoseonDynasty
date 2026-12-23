extends MenuPage
## 도감: 만난 귀신과 얻은 깨달음을 모은다. 위의 두 갈래를 오가고, 아래로 내려가 하나씩 짚어 본다.

@export var stages: StageBook
## 무기마다의 두 갈래. 두 직업의 천벌은 한 번만 넣는다.
@export var paths: Array[WeaponPath] = []
@export var book: JobBook

enum { GHOSTS, WAYS }

const GRID := 66.0
const FOOT := 46.0
const GAP := 10.0
const GROUPS := 3
const LABEL := 66.0
const ICON := 50.0
const HOW := "한 무기를 세 번 익혀 계속 쓰면, 두 깨달음 가운데 하나를 고른다"

static var _stand_ins: Dictionary[StringName, AtlasTexture] = {}

var _kind := GHOSTS
## 방향키가 위의 두 갈래에 있는가
var _above := true
var _tabs: Array[CodexTab] = []
var _sets: Array[Array] = [[], []]


func _ready() -> void:
	_add_tab("귀신", 0.0)
	_add_tab("깨달음", 224.0)
	_add_ghosts()
	_add_ways()
	super()
	for kind in 2:
		for i in _sets[kind].size():
			_sets[kind][i].pressed.connect(_press.bind(i))
	_show(GHOSTS)


func _add_tab(title: String, x: float) -> void:
	var tab := CodexTab.new()
	tab.title = title
	tab.position = Vector2(x, 0.0)
	tab.size = Vector2(204, 60)
	tab.pressed.connect(_show.bind(_tabs.size()))
	add_child(tab)
	_tabs.append(tab)


func _add_ghosts() -> void:
	var kinds: Array[GhostData] = []
	for stage in stages.stages:
		for kind: GhostData in stage.ghosts() + stage.mid_bosses() + [stage.boss()]:
			if kind not in kinds:
				kinds.append(kind)
	var columns := 4 if kinds.size() > 6 else 3
	var rows := ceili(kinds.size() / float(columns))
	var room := Vector2(size.x + GAP, size.y - GRID - FOOT + GAP) / Vector2(columns, rows) - Vector2(GAP, GAP)
	for i in kinds.size():
		var cell := GhostCell.new()
		cell.ghost = kinds[i]
		cell.size = room
		@warning_ignore("integer_division")
		cell.position = Vector2(0.0, GRID) + (room + Vector2(GAP, GAP)) * Vector2(i % columns, i / columns)
		add_child(cell)
		_sets[GHOSTS].append(cell)


func _add_ways() -> void:
	var group := size.x / GROUPS
	var row := (size.y - GRID - FOOT + 6.0) / ceilf(paths.size() / float(GROUPS))
	for i in paths.size():
		var icon := _stand_in(i)
		for k in paths[i].ways.size():
			var cell := WayCell.new()
			cell.way = paths[i].ways[k]
			cell.number = i * 2 + k
			cell.stand_in = icon
			cell.size = Vector2((group - LABEL - 16.0) * 0.5, row - 12.0)
			cell.position = _corner(i, group, row) + Vector2(LABEL + cell.size.x * k, 0.0)
			add_child(cell)
			_sets[WAYS].append(cell)


func _corner(i: int, group: float, row: float) -> Vector2:
	@warning_ignore("integer_division")
	return Vector2(group * (i % GROUPS), GRID + row * (i / GROUPS))


## 한 갈래를 펼친다.
func _show(kind: int) -> void:
	if kind != _kind:
		turned.emit()
	_kind = kind
	_above = true
	at = 0
	cells.assign(_sets[kind])
	across = GROUPS * 2 if kind == WAYS else (4 if cells.size() > 6 else 3)
	for k in 2:
		for cell: MenuCell in _sets[k]:
			cell.visible = k == kind
			cell.chosen = false
	refresh()


func refresh() -> void:
	for k in _tabs.size():
		_tabs[k].shown = k == _kind
		_tabs[k].chosen = _above and k == _kind
		_tabs[k].whole = _sets[k].size()
	_tabs[GHOSTS].found = _sets[GHOSTS].filter(func(cell: GhostCell) -> bool: return cell.met()).size()
	_tabs[WAYS].found = _sets[WAYS].filter(func(cell: WayCell) -> bool: return cell.known()).size()
	for cell: WayCell in _sets[WAYS]:
		cell.job = book.chosen().id
	for cell in cells:
		cell.queue_redraw()
	queue_redraw()


func move(way: Vector2i) -> bool:
	if _above:
		if way.y > 0:
			point(at)
		elif way.x != 0:
			if _kind + way.x not in [GHOSTS, WAYS]:
				return false
			_show(_kind + way.x)
		return true
	if way.y < 0 and at < across:      # 맨 윗줄에서 더 올라가면 두 갈래로
		_above = true
		cells[at].chosen = false
		turned.emit()
		refresh()
		return true
	return super(way)


func point(index: int) -> void:
	_above = false
	super(index)


func _draw() -> void:
	if _kind == WAYS:
		_draw_labels()
	var words := "만난 귀신만 모습이 드러난다" if _kind == GHOSTS else HOW
	if not _above:
		words = _line_of_ghost(cells[at]) if _kind == GHOSTS else _line_of_way(at)
	Brush.write(self, words, size.x * 0.5, size.y - 13.0, 34, Color(Brush.INK, 0.6 if _above else 1.0), 0.5)


## 무기 하나와 두 깨달음을 묶는 옅은 붓선 칸, 그리고 무기 이름표
func _draw_labels() -> void:
	var group := size.x / GROUPS
	var row := (size.y - GRID - FOOT + 6.0) / ceilf(paths.size() / float(GROUPS))
	for i in paths.size():
		var corner := _corner(i, group, row)
		Brush.frame(self, Rect2(corner + Vector2(-4.0, -4.0), Vector2(group - 8.0, row - 5.0)), Color(Brush.INK, 0.26))
		draw_texture_rect_region(RelicMarks.ICONS, Rect2(corner + Vector2((LABEL - ICON) * 0.5, 12.0), Vector2(ICON, ICON)), _icon(i))
		Brush.write(self, paths[i].title, corner.x + LABEL * 0.5, corner.y + 88.0, 28, Color(Brush.INK, 0.8), 0.5)


## 제 그림이 아직 없는 깨달음에 대신 보일 무기 그림. 한 번 만든 것을 다시 쓴다.
func _stand_in(i: int) -> AtlasTexture:
	if not _stand_ins.has(paths[i].icon):
		var icon := AtlasTexture.new()
		icon.atlas = RelicMarks.ICONS
		icon.region = _icon(i)
		_stand_ins[paths[i].icon] = icon
	return _stand_ins[paths[i].icon]


func _icon(i: int) -> Rect2:
	return Rect2(RelicMarks.CELL * RelicMarks.icon_of(paths[i]), 0.0, RelicMarks.CELL, RelicMarks.CELL)


func _line_of_ghost(cell: GhostCell) -> String:
	return "%s     %s" % [cell.ghost.title, cell.ghost.hint] if cell.met() else "아직 만나지 못했다"


func _line_of_way(index: int) -> String:
	var cell: WayCell = cells[index]
	if cell.known():
		return "%s     %s" % [cell.way.title, cell.way.line.replace("\n", " ")]
	@warning_ignore("integer_division")
	return "%s의 깨달음     세 번 익혀 계속 쓰면 얻는다" % paths[index / 2].title
