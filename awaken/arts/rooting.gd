class_name Rooting
extends Strike
## 장승 하나의 발밑에서 한 번 뻗은 뿌리들. 바닥을 타고 귀신에게 닿으면 그 발밑에서 손아귀(RootHand)가 솟아 움켜쥔다.

const LINE := preload("res://awaken/root_line.png")
const HANDS := 7
const APART := 62.0
## 뻗는 시간, 움켜쥐고 있는 시간, 거두는 시간
const CREEP := 0.26
const HOLD := 0.95
const SINK := 0.30
const LIVE_TICKS := 2
## 손아귀가 치는 반지름. 보스 곁의 큰 손아귀는 더 넓다.
const RADIUS := 24.0
const BOSS_RADIUS := 46.0
const FLOOR := 0.62
const CHEST := Vector2(0, -36)
const JOINTS := 9
const WIDE := 27.0
## 장승의 발에서 뿌리가 나오는 곳
const FEET := Vector2(58, 20)
## 귀신이 적을 때 남는 뿌리는 보스의 네 귀퉁이에 솟는다. 몸 한가운데는 비워 몸짓이 보이게 한다. 보스가 이보다 멀면 솟지 않는다.
const CORNERS: Array[Vector2] = [Vector2(-96, 14), Vector2(96, 14), Vector2(-70, -42), Vector2(70, -42)]
const BOSS_REACH := 420.0
const BOSS_SIZE := 1.25
## 새로 솟은 손아귀가 이보다 가까우면 먼저 솟은 것은 스러진다. 겹쳐 쌓여 검은 덩어리가 되지 않게 한다.
const CROWDED := 78.0
const BOSS_NEAR := 130.0

var player: Player
var ghosts: GhostPack
var thin := 1.0

var _age := INF
var _size := 1.0
var _ticks := 0
var _from := Vector2.ZERO
var _spots: PackedVector2Array = []
var _prey: Array[Ghost] = []
var _hands: Array[RootHand] = []
var _lines: Array[Line2D] = []
var _bends: PackedFloat32Array = []
## 새 손아귀에게 자리를 내준 것
var _gave: Array[bool] = []
## 이번에 솟은 손아귀의 수
var _many := 0


func _init() -> void:
	y_sort_enabled = true
	staggers = false
	force = 0.2
	var taper := Curve.new()
	taper.add_point(Vector2(0.0, 1.0))
	taper.add_point(Vector2(1.0, 0.42))
	for i in HANDS:
		var line := Line2D.new()
		line.texture = LINE
		line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		line.width_curve = taper
		line.joint_mode = Line2D.LINE_JOINT_ROUND
		line.z_index = -2
		add_child(line)
		_lines.append(line)
		var hand := RootHand.new()
		add_child(hand)
		_hands.append(hand)
	_bends.resize(HANDS)
	_gave.resize(HANDS)
	hide()


## from에 선 장승에게서 prey들에게로 뻗는다. 남는 뿌리는 보스 둘레에 흩어져 솟는다.
func spread(from: Vector2, prey: Array[Ghost], boss: Vector2, size: float) -> void:
	var near_boss := boss != Vector2.INF and boss.distance_to(from) < BOSS_REACH
	_from = from
	_prey = prey
	_size = size
	_age = 0.0
	_ticks = 0
	_many = mini(prey.size() + (CORNERS.size() if near_boss else 0), HANDS)
	volley += 1
	swing = next_swing()
	_spots.resize(_many)
	_gave.fill(false)
	for i in HANDS:
		_lines[i].visible = i < _many
		_hands[i].hide()
		if i >= _many:
			continue
		_bends[i] = randf_range(16.0, 34.0) * (1.0 if i % 2 else -1.0)
		_spots[i] = prey[i].global_position if i < prey.size() else boss + CORNERS[i - prey.size()] * randf_range(0.94, 1.08)
		_hands[i].start(i, size if i < prey.size() else size * BOSS_SIZE)
		_lines[i].width = WIDE * size
	visible = _many > 0


## newer가 막 솟은 자리에 겹치는 손아귀와 뿌리는 스러진다(치는 것은 이미 끝났다).
func give_way(newer: Rooting) -> void:
	if not visible or _age < CREEP:
		return
	for i in _many:
		for spot in newer._spots:
			if spot.distance_squared_to(_spots[i]) < CROWDED * CROWDED:
				_gave[i] = true


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_ticks -= 1
	if _age > CREEP + HOLD + SINK:
		_prey.clear()
		hide()
		return
	if _age < CREEP:
		for i in _prey.size():      # 솟기 전까지는 달아나는 귀신을 따라간다
			if _prey[i].can_be_hit():
				_spots[i] = _prey[i].global_position
	elif _age - delta < CREEP:
		_ticks = LIVE_TICKS
	var sink := clampf((_age - CREEP - HOLD) / SINK, 0.0, 1.0)
	for i in _many:
		_draw_line(i, clampf(_age / CREEP, 0.0, 1.0), sink)
		_hands[i].global_position = _spots[i] + Vector2(0, 3)
		_hands[i].show_at(_age - CREEP, sink, 0.0 if _gave[i] else _veil(_spots[i]))


## 바닥을 타고 자라나는 뿌리 한 가닥. 거둘 때는 장승 쪽으로 되돌아간다.
func _draw_line(i: int, part: float, sink: float) -> void:
	var way := _from.direction_to(_spots[i])
	var start := _from + way * FEET
	var gap := _spots[i] - start
	var side := gap.orthogonal().normalized() * minf(_bends[i], gap.length() * 0.14)
	var points := PackedVector2Array()
	var reach := ease(part, 0.7) * (1.0 - ease(sink, 1.6))
	for k in JOINTS:
		var t := reach * k / (JOINTS - 1)
		points.append(start + gap * t + side * (sin(t * PI) + 0.28 * sin(t * 13.0 + i)))
	_lines[i].points = points
	_lines[i].modulate.a = move_toward(_lines[i].modulate.a, 0.0, 0.1) if _gave[i] else thin * (1.0 - sink * sink)


## 주인공이나 보스나 붉은 자국에 겹치는 손아귀는 옅어진다.
func _veil(at: Vector2) -> float:
	var gap := at - player.global_position
	if absf(gap.x) < 66.0 and gap.y > -84.0 and gap.y < 100.0:
		return 0.25 if gap.y > -16.0 else 0.4
	for omen in ghosts.omens.live:
		if omen.holds(at):
			return 0.45
	for boss in ghosts.watch.bosses:
		if at.distance_squared_to(boss.global_position) < BOSS_NEAR * BOSS_NEAR:
			return 0.55
	return 1.0


func live() -> bool:
	return visible and _ticks > 0


func way_at(_at: Vector2) -> Vector2:
	return Vector2.UP


func touches(at: Vector2, radius: float) -> bool:
	var foot := at - CHEST
	for i in _many:
		var gap := foot - _spots[i]
		if Vector2(gap.x, gap.y / FLOOR).length() < (RADIUS if i < _prey.size() else BOSS_RADIUS) * _size + radius:
			return true
	return false
