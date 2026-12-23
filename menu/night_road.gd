class_name NightRoad
extends Control
## 하룻밤을 그린 긴 붓선. 왼쪽 초저녁에서 오른쪽 새벽까지 가는 길 위에 보스들이 저마다의 시각에 서 있다.
## 만나기 전에는 검은 그림자만, 만난 뒤에는 모습과 이름이 보인다. 가장 멀리 간 곳에는 노란 붓점이 찍힌다.

const STRIP := preload("res://menu/night_strip.png")
const MOON := preload("res://menu/moon.png")
const SUNRISE := preload("res://ui/sun.png")
## 그림에서 길이 지나는 높이(0~1)와, 길의 양 끝 여백(픽셀)
const ROAD := 0.655
const ENDS := 34.0
const BOSS := Vector2(92, 92)
const LAST_BOSS := Vector2(138, 126)
## 길 아래에 적는 보스의 이름과, 그 밑에 적는 시각의 높이
const NAME_LOW := 37.0
const TIME_LOW := 65.0
## 그림자 한가운데가 비어 있는 보스의 물음표 자리(그림 너비와 높이에 대한 비율)
const MARK := {&"gumiho": Vector2(0.23, 0.32), &"dueok": Vector2(-0.03, 0.46)}

var _stage: Stage
## 보스마다 [시각(초), 귀신, 만났는가]
var _bosses: Array[Array] = []
var _best := 0.0


func _init() -> void:
	mouse_filter = MOUSE_FILTER_IGNORE


func show_night(stage: Stage) -> void:
	_stage = stage
	_best = Save.best(stage.id)
	_bosses.clear()
	for event in stage.plan.events:
		if event.kind.boss:
			_bosses.append([event.at, event.kind, Save.level_of(&"met", event.kind.id) > 0])
	_bosses.append([stage.plan.last_at, stage.boss(), Save.level_of(&"met", stage.boss().id) > 0])
	queue_redraw()


## 이 시각이 놓이는 가로 자리
func _at(seconds: float) -> float:
	return lerpf(ENDS, size.x - ENDS, clampf(seconds / _stage.plan.length, 0.0, 1.0))


func _draw() -> void:
	if not _stage:
		return
	var road := size.y * ROAD
	var tall := size.x * STRIP.get_height() / STRIP.get_width() * 1.12
	var sun := SUNRISE.get_size() * Vector2(1.0, 0.56)      # 산 너머로 반쯤 떠오른 해
	draw_texture_rect_region(SUNRISE, Rect2(size.x - 78.0, road - 46.0, 78.0, 78.0 * 0.56), Rect2(Vector2.ZERO, sun))
	draw_texture_rect(STRIP, Rect2(0.0, road - tall * ROAD, size.x, tall), false)
	draw_texture_rect(MOON, Rect2(6.0, 0.0, 66.0, 66.0), false)
	Brush.write(self, "0:00", _at(0.0), road + TIME_LOW, 30, Color(Brush.INK, 0.8), 0.5)
	Brush.write(self, "새벽", _at(_stage.plan.length) - 2.0, road + TIME_LOW, 32, Brush.INK, 0.5)
	for boss in _bosses:
		_draw_boss(boss[0], boss[1], boss[2], road)
	if _best > 0.0:
		_draw_best(road)


func _draw_boss(when: float, kind: GhostData, met: bool, road: float) -> void:
	var last := kind.rank == GhostData.Rank.LAST
	var box := LAST_BOSS if last else BOSS
	var x := _at(when)
	Brush.fit(self, kind.drift, Rect2(x - box.x * 0.5, road + 4.0 - box.y, box.x, box.y), Color.WHITE if met else Brush.SHADOW, true)
	if not met:
		var spot := MARK.get(kind.id, Vector2(0.0, 0.30)) as Vector2
		Brush.write(self, "?", x + box.x * spot.x, road - box.y * spot.y, 60 if last else 46, Brush.PAPER, 0.5)
	else:
		Brush.write(self, kind.title, x, road + NAME_LOW, 32, Brush.INK, 0.5)
	Brush.write(self, Results.clock(int(when)), x, road + TIME_LOW, 30, Brush.RED, 0.5)


## 가장 멀리 간 곳
func _draw_best(road: float) -> void:
	dab(self, Vector2(_at(_best), road), 1.0)


## 붓을 꾹 눌러 찍은 노란 점
static func dab(on: CanvasItem, at: Vector2, big: float) -> void:
	for i in 5:
		on.draw_circle(at + Vector2.from_angle(i * 1.3) * 2.4 * big, 9.5 * big, Brush.INK, true, -1.0, true)
	for i in 5:
		on.draw_circle(at + Vector2.from_angle(i * 1.3) * 1.8 * big, 7.0 * big, Brush.SUN, true, -1.0, true)
