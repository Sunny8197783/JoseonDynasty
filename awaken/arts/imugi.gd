class_name Imugi
extends Strike
## 먹 이무기의 몸. 고인 먹물에서 머리부터 S자로 미끄러져 나와, 몸을 뒤로 젖혔다가 앞의 귀신을 크게 후려치고 다시 잠긴다.
## 몸은 곧은 띠 그림 한 장을 굽혀 그리고, 목 끝에 머리를 붙인다. 자리는 모두 왼쪽을 볼 때의 것이다.

## 머리로 땅을 내려친 순간
signal slammed(at: Vector2)

const BODY := preload("res://awaken/imugi_body.png")
const HEAD := preload("res://awaken/imugi_head.png")
## 그림을 줄이는 배수, 몸의 반 너비(목, 밑동), 띠 그림 한 장의 길이
const SCALE := 0.56
const NECK_HALF := 29.0
const ROOT_HALF := 38.0
const LONG := 330.0
## 머리 그림에서 목에 붙는 자리와, 그때 머리가 향한 쪽
const NECK := Vector2(222, 100)
const NECK_WAY := Vector2(-0.96, -0.28)
## 먹물에서 솟은 자세, 뒤로 젖힌 자세(밑동에서 목까지)
const ROOT := Vector2(0, 14)
const REAR: Array[Vector2] = [ROOT, Vector2(-30, -66), Vector2(8, -138), Vector2(34, -196), Vector2(2, -246), Vector2(-46, -240)]
const COIL: Array[Vector2] = [ROOT, Vector2(-14, -64), Vector2(42, -122), Vector2(82, -182), Vector2(52, -238), Vector2(0, -240)]
## 솟는 데, 젖히는 데, 내려치는 데, 누르고 있는 데, 잠기는 데 걸리는 시간
const RISE := 0.42
const LEAN := 0.24
const LASH := 0.11
const PRESS := 0.28
const SINK := 0.42
const LIVE_TICKS := 5
## 밑동에서 이만큼 아래까지만 문다.
const LOWEST := 22.0
## 머리를 숙이는 각도의 끝
const NOD := 0.12
const CHEST := Vector2(0, -36)
const STEPS := 7
## 머리가 휘둘러진 붓획의 굵기
const SWEEP := 50.0
## 밑동을 두르는 물금의 반지름과, 먹물의 빛(고인 먹물 그림의 한가운데 빛), 물결의 빛
const WATER := Vector2(46, 16)
const INK := Color(0.172, 0.158, 0.156)
const LIGHT := Color(0.84, 0.65, 0.27)

var ink: InkMarks
var clear := 1.0
## 후려치는 폭의 반
var reach := 50.0

var _age := INF
var _side := -1.0
var _goal := Vector2(-190, 0)
var _ticks := 0
var _shine := Color.WHITE
var _band := InkBand.new()
var _head := Sprite2D.new()
var _front := Node2D.new()
## 머리가 휘둘러진 자국
var _sweep := Line2D.new()


func _init() -> void:
	force = 1.6
	_sweep.texture = preload("res://ui/big_stroke.png")
	_sweep.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	_sweep.default_color = Color(0.07, 0.06, 0.075)
	var taper := Curve.new()
	for point: Vector2 in [Vector2(0.0, 0.0), Vector2(0.55, 1.0), Vector2(1.0, 0.35)]:
		taper.add_point(point)
	_sweep.width_curve = taper
	_sweep.width = SWEEP
	_sweep.z_index = -1
	_sweep.material = ScreenCut.DRY
	add_child(_sweep)
	_band.texture = BODY
	add_child(_band)
	_head.texture = HEAD
	_head.centered = false
	_head.offset = -NECK
	_head.scale = Vector2.ONE * SCALE
	add_child(_head)
	_front.draw.connect(_draw_front)
	add_child(_front)
	hide()


static func seconds() -> float:
	return RISE + LEAN + LASH + PRESS + SINK


## 먹물의 from에서 솟아 goal을 후려친다.
func rise(from: Vector2, goal: Vector2) -> void:
	global_position = from
	_side = 1.0 if goal.x > from.x else -1.0
	aim_at(goal)
	_age = 0.0
	modulate.a = 1.0
	show()
	_splash(1.0)


## 내려치기 전까지는 노린 귀신을 따라간다. 늘 옆으로 길게 뻗고 밑동보다 아래로는 숙이지 않아, 머리가 몸통에 매달려 보이지 않는다.
func aim_at(goal: Vector2) -> void:
	var gap := goal - global_position
	_goal = Vector2(-clampf(gap.x * _side, 168.0, 262.0), clampf(gap.y, -120.0, LOWEST) - 8.0)


func busy() -> bool:
	return visible


func aiming() -> bool:
	return visible and _age < RISE + LEAN


func box() -> Rect2:
	var low := Vector2(minf(_goal.x - 60.0, -90.0), -300.0)
	var size := Vector2(80.0 - low.x, 310.0 + maxf(_goal.y, 0.0))
	return Rect2(global_position + (low if _side < 0.0 else Vector2(-80.0, -300.0)), size)


func _physics_process(delta: float) -> void:
	_ticks -= 1
	if not visible:
		return
	var before := _age
	_age += delta
	var lashed := RISE + LEAN + LASH
	if before < lashed and _age >= lashed:
		_ticks = LIVE_TICKS
		slammed.emit(global_position + Vector2(_goal.x * -_side, _goal.y))
	if before < lashed + PRESS + SINK * 0.7 and _age >= lashed + PRESS + SINK * 0.7:
		_splash(0.6)
	if _age > seconds():
		hide()
		return
	modulate.a = move_toward(modulate.a, clear, delta * 6.0)
	_pose()


func _splash(much: float) -> void:
	ink.thud(global_position, Vector2(44.0, 16.0))
	for turn: float in [-0.9, -0.3, 0.35, 0.95]:
		ink.spray(global_position + Vector2(turn * 34.0, -10.0), Vector2.UP.rotated(turn), 0.55 * much)


## 내려치는 동안 몸의 i번째 마디가 있는 자리. 곧장 가지 않고 앞으로 둥글게 휘둘러진다.
func _lashed(i: int, part: float) -> Vector2:
	var hit: Array[Vector2] = [ROOT, Vector2(-14, -62), Vector2(_goal.x * 0.24, -108.0 + _goal.y * 0.2), Vector2(_goal.x * 0.48, -104.0 + _goal.y * 0.5), Vector2(_goal.x * 0.70, -72.0 + _goal.y * 0.8), Vector2(_goal.x * 0.90, -46.0 + _goal.y)]
	return COIL[i].lerp(hit[i], part) + Vector2(-0.8, -0.55) * sin(part * PI) * 15.0 * i


## 지금 몸이 놓인 굽은 줄. 앞쪽 끝이 밑동이다.
func _curve() -> PackedVector2Array:
	var lean := smoothstep(0.0, 1.0, (_age - RISE) / LEAN)
	var lash := ease(clampf((_age - RISE - LEAN) / LASH, 0.0, 1.0), 1.8)
	var back := smoothstep(0.0, 0.75, (_age - RISE - LEAN - LASH - PRESS) / SINK)
	var points: Array[Vector2] = []
	for i in REAR.size():
		var sway := Vector2(sin(_age * 7.0 + i * 0.9) * 3.0 * i / 5.0, 0.0)
		var at := _lashed(i, lash) if lash > 0.0 else REAR[i].lerp(COIL[i], lean) + sway
		points.append(at.lerp(REAR[i], back))
	var line := PackedVector2Array()
	for i in points.size() - 1:
		var a := points[maxi(i - 1, 0)]
		var d := points[mini(i + 2, points.size() - 1)]
		for k in STEPS:
			line.append(points[i].cubic_interpolate(points[i + 1], a, d, float(k) / STEPS))
	line.append(points[-1])
	return line


func _pose() -> void:
	var out := ease(clampf(_age / RISE, 0.0, 1.0), 0.55)
	out *= 1.0 - ease(clampf((_age - RISE - LEAN - LASH - PRESS) / SINK, 0.0, 1.0), 1.7)
	var whole := _curve()
	var far := PackedFloat32Array([0.0])
	for i in range(1, whole.size()):
		far.append(far[-1] + whole[i].distance_to(whole[i - 1]))
	var neck := far[-1] * out
	var line := PackedVector2Array()      # 머리 쪽부터
	var sides := PackedVector2Array()
	var along := PackedFloat32Array()
	var tints := PackedColorArray()
	for i in range(whole.size() - 1, -1, -1):
		if far[i] >= neck:
			continue
		if line.is_empty():
			line.append(whole[i].lerp(whole[i + 1], (neck - far[i]) / (far[i + 1] - far[i])))
			along.append(0.0)
		line.append(whole[i])
		along.append((neck - far[i]) / LONG)
	var ahead := Vector2(-1, -1)
	for i in line.size():
		var way := line[maxi(i - 1, 0)].direction_to(line[mini(i + 1, line.size() - 1)])
		if i == 0:
			ahead = -way
		sides.append(Vector2(way.y, -way.x) * lerpf(NECK_HALF, ROOT_HALF, clampf(along[i], 0.0, 1.0)))
		tints.append(Color.WHITE)
	_band.lay(line, sides, along, tints)
	_band.scale.x = -_side
	_head.visible = line.size() > 1
	if _head.visible:
		var down := clampf(Vector2(-ahead.x, ahead.y).angle(), -PI * 0.5, NOD)      # 머리는 몸통보다 아래로 처지지 않고 옆을 문다
		var turn := Vector2(-cos(down), sin(down)).angle() - NECK_WAY.angle()
		_head.position = Vector2(line[0].x * -_side, line[0].y)
		_head.scale = Vector2(-_side, 1.0) * SCALE * lerpf(0.75, 1.0, smoothstep(0.0, 0.35, out))
		_head.rotation = turn * -_side
	_front.queue_redraw()
	_draw_sweep()


## 머리가 지나온 길을 붓획으로 남긴다.
func _draw_sweep() -> void:
	var since := _age - RISE - LEAN
	var points := PackedVector2Array()
	if since > 0.0 and since < 0.5:
		var part := ease(clampf(since / LASH, 0.0, 1.0), 1.8)
		for i in 15:
			var t := part * i / 14.0
			var at := _lashed(5, t) + Vector2(-78.0, -30.0 + 50.0 * t)      # 머리의 콧등을 따라간다
			points.append(Vector2(at.x * -_side, at.y))
		_sweep.width = SWEEP * smoothstep(0.0, 0.6, part)
	_sweep.points = points
	_sweep.default_color.a = 1.0 - smoothstep(0.14, 0.46, since)


## 밑동 앞을 덮는 먹물. 둥근 물금 아래쪽만 덮어, 몸이 먹물 속에 잠겨 보인다.
func _draw_front() -> void:
	var there := smoothstep(0.0, 0.1, _age) * (1.0 - smoothstep(seconds() - 0.12, seconds(), _age))
	var water := PackedVector2Array()
	for k in 17:
		water.append(Vector2.from_angle(PI * k / 16.0) * WATER)
	var rim := water.duplicate()
	for k in 17:
		water.append(Vector2.from_angle(PI * (1.0 - k / 16.0)) * Vector2(WATER.x + 3.0, 34.0))
	_front.draw_colored_polygon(water, Color(INK, there))
	_front.draw_polyline(rim, Color(LIGHT, 0.75 * there), 2.0, true)
	for i in 3:      # 솟은 자리에서 번지는 물결
		var t := fposmod(_age * 1.5 + i / 3.0, 1.0)
		var points := PackedVector2Array()
		for k in 17:
			points.append(Vector2.from_angle(lerpf(-0.2, PI + 0.2, k / 16.0)) * WATER * (1.0 + t * 0.8))
		_front.draw_polyline(points, Color(LIGHT, 0.5 * (1.0 - t) * there), 1.6, true)


func live() -> bool:
	return _ticks > 0


func way_at(_at: Vector2) -> Vector2:
	return Vector2(_side, _goal.y / 260.0).normalized()


## 머리와 목이 떨어진 자리. 활처럼 굽은 몸 아래는 비어 있다.
func touches(at: Vector2, radius: float) -> bool:
	var spot := at - CHEST - global_position
	var near := Geometry2D.get_closest_point_to_segment(spot, Vector2(_goal.x * -_side * 0.62, _goal.y * 0.8 + 8.0), Vector2(_goal.x * -_side, _goal.y + 8.0))
	var gap := spot - near
	return Vector2(gap.x, gap.y / 0.7).length() < reach + radius
