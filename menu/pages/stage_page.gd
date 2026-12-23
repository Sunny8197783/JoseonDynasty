extends MenuPage
## 스테이지: 고른 밤의 이름과 길, 거기서 만나는 귀신들, 그리고 싸우러 가는 큰 단추.

@export var stages: StageBook

const START := Vector2(340, 92)

var _stage: Stage
var _road := NightRoad.new()


func _fill() -> void:
	_road.position = Vector2(0, 46)
	_road.size = Vector2(size.x, 206)
	add_child(_road)
	var start := BrushButton.new()
	start.text = "싸우러 가기"
	start.tall = 58
	start.size = START
	start.position = Vector2((size.x - START.x) * 0.5, size.y - START.y + 6.0)
	add_child(start)
	cells.append(start)


func refresh() -> void:
	_stage = stages.chosen()
	_road.show_night(_stage)
	queue_redraw()


func pick() -> void:
	(cells[0] as BrushButton).thump()
	asked.emit(&"start")


func _draw() -> void:
	var label := _stage.label.replace("-", " - ")      # 붙여 쓰면 막대 셋이 이어져 H처럼 보인다
	Brush.write(self, label, 0.0, 48.0, 62)
	Brush.write(self, _stage.title, Brush.wide(label, 62) + 26.0, 46.0, 54)
	var best := _best()
	Brush.write(self, best, size.x, 44.0, 34, Brush.INK, 1.0)
	if best and Save.best(_stage.id) > 0.0:      # 길 위의 노란 붓점이 무엇인지 알려 준다
		NightRoad.dab(self, Vector2(size.x - Brush.wide(best, 34) - 20.0, 34.0), 0.8)
	_draw_ghosts()


func _best() -> String:
	var dawns := Save.dawns(_stage.id)
	if dawns > 0:
		return "새벽을 본 밤  %d" % dawns
	var whole := int(Save.best(_stage.id))
	return "가장 오래 버틴 시간  %s" % Results.clock(whole) if whole > 0 else ""


## 나오는 귀신들을 한 줄로 세운다.
func _draw_ghosts() -> void:
	var kinds := _stage.ghosts()
	var step := minf(size.x / kinds.size(), 158.0)
	var left := (size.x - step * kinds.size()) * 0.5
	for i in kinds.size():
		var middle := left + step * (i + 0.5)
		Brush.fit(self, kinds[i].drift, Rect2(middle - 52.0, 264.0, 104.0, 82.0), Color.WHITE, true)
		Brush.write(self, kinds[i].title, middle, 375.0, 32, Brush.INK, 0.5)
