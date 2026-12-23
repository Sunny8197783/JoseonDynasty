class_name RelicMarks
extends Control
## 왼쪽 위에 놓이는 무기 동그라미. 처음 쥔 것과, 새로 들 수 있는 넷의 자리다.
## 세 번 익힌 무기는 쓸수록 둘레에 먹이 번지고, 다 차면 노란 테가 뛴다. 깨달은 무기는 노란 테를 두른다.

const ICONS := preload("res://ui/icons.png")
const CELL := 96.0
## 그림 한 장에 놓인 차례. art_source/awaken_cut.py의 icons()와 같다.
const ORDER: Array[StringName] = [&"sword", &"rite", &"talismans", &"bell", &"fan", &"heaven", &"knives", &"totem", &"tiger", &"pool"]
const RADIUS := 20.0
const STEP := 54.0
const FIRST := Vector2(28, 28)
const INK := Color(0.11, 0.098, 0.115)
const PAPER := Color(0.945, 0.918, 0.86, 0.86)
const GOLD := Color(0.81, 0.62, 0.24)
const RAGGED := 40

var growth: Growth
var awakenings: Awakenings

## 동그라미마다 지금 번진 정도. 천천히 따라간다.
var _soaked: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0]
var _clock := 0.0


func _process(delta: float) -> void:
	_clock += delta
	for i in _soaked.size():
		_soaked[i] = move_toward(_soaked[i], _part(i), delta * 0.6)
	queue_redraw()


## 이 동그라미의 무기. 처음 쥔 것은 0번이고, 비었으면 빈 이름
func _relic(i: int) -> StringName:
	if i == 0:
		return &"sword" if growth.player.job.weapon == Job.Weapon.SWORD else &"rite"
	var held := growth.relics()
	return held[i - 1].id if i <= held.size() else &""


## 이 길의 무기가 그림 한 장에서 놓인 차례
static func icon_of(path: WeaponPath) -> int:
	return ORDER.find(path.icon)


## 이 동그라미의 무기가 깨닫는 길. 비었으면 null
func _path(i: int) -> WeaponPath:
	return awakenings.path_of(growth.player.job.weapon_id() if i == 0 else _relic(i))


## 깨달음에 가까운 정도(0~1)
func _part(i: int) -> float:
	return awakenings.part_of(_path(i)) if _relic(i) else 0.0


func _draw() -> void:
	for i in _soaked.size():
		var at := FIRST + Vector2(STEP * i, 0)
		var id := _relic(i)
		draw_circle(at, RADIUS, Color(PAPER, PAPER.a if id else 0.45), true, -1.0, true)
		if id == &"":
			for k in 8:
				draw_arc(at, RADIUS, TAU * k / 8.0, TAU * (k + 0.5) / 8.0, 4, Color(INK, 0.4), 1.6, true)
			continue
		var cell := Rect2(CELL * ORDER.find(id), 0, CELL, CELL)
		draw_texture_rect_region(ICONS, Rect2(at - Vector2.ONE * RADIUS * 0.86, Vector2.ONE * RADIUS * 1.72), cell)
		draw_arc(at, RADIUS, 0.0, TAU, 32, Color(INK, 0.55), 1.6, true)
		if _path(i) and awakenings.chosen.has(_path(i).weapon):
			draw_arc(at, RADIUS + 3.5, 0.0, TAU, 48, GOLD, 3.2, true)
		elif _soaked[i] > 0.01:
			_soak(at, _soaked[i], i)


## 붓이 위에서부터 돌며 번진다. 가장자리는 종이에 스민 듯 울퉁불퉁하다. 다 차면 노란 테가 뛴다.
func _soak(at: Vector2, part: float, i: int) -> void:
	var count := maxi(2, int(RAGGED * part))
	for k in count:
		var turn := -PI * 0.5 + TAU * part * k / float(count - 1)
		var fat := 3.4 + 1.5 * sin(k * 2.4 + i) + 0.9 * sin(k * 5.1)
		draw_circle(at + Vector2.from_angle(turn) * (RADIUS + 3.0), fat * minf(1.0, 0.5 + part), INK, true, -1.0, true)
	if part >= 1.0:
		var beat := 0.5 + 0.5 * sin(_clock * 7.0)
		draw_arc(at, RADIUS + 8.0 + 2.0 * beat, 0.0, TAU, 48, Color(GOLD, 0.6 + 0.4 * beat), 3.0, true)
