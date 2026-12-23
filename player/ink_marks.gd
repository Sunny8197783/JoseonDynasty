class_name InkMarks
extends Node2D
## 종이에 남는 먹 자국. 저절로는 생기지 않고, 동작이 부를 때만 그 동작의 모양대로 남았다가 마른다.
## 발자국(footprint), 검기(crescent, shed), 맞음(spray, skid), 쓰러짐(thud).

const SHEET := preload("res://player/ink.png")
const CELL := 96.0
const MOST := 1024
## 튄 먹이 종이에 박히기까지 걸리는 시간
const LAND := 0.10
## 비스듬히 내려다본 바닥이라 바닥 자국은 위아래로 눌린다.
const FLOOR := 0.52
## 그림 칸의 (첫 번호, 끝 번호)
const DROP := Vector2i(0, 7)
const SMALL_DROP := Vector2i(6, 7)
const BRUSH := Vector2i(8, 15)
const FOOT := Vector2i(16, 19)
const SPURT := Vector2i(20, 23)
## 검기 초승달의 모양: 그림 크기 1일 때 호의 반지름, 벌어진 각도, 그림 중심에서 등까지 거리
const ARC := 104.0
const ARC_SPAN := 1.15
const ARC_FRONT := 16.0
## 밀려날 때 발 끌린 자국을 남기는 간격(픽셀)
const SKID_EVERY := 11.0

var _spots := PackedVector2Array()
var _starts := PackedVector2Array()
var _shapes: Array[Transform2D] = []
var _ages := PackedFloat32Array()
var _lives := PackedFloat32Array()
var _shades := PackedFloat32Array()
var _kinds := PackedInt32Array()
var _next := 0
var _dragged_from := Vector2.ZERO


func _ready() -> void:
	top_level = true
	z_index = -1
	_spots.resize(MOST)
	_starts.resize(MOST)
	_shapes.resize(MOST)
	_ages.resize(MOST)
	_lives.resize(MOST)
	_shades.resize(MOST)
	_kinds.resize(MOST)


## 달리는 발자국 하나. near(가까운 발)와 먼 발이 길 양옆으로 번갈아 찍힌다.
func footprint(at: Vector2, way: Vector2, near: bool) -> void:
	var side := 1.0 if near else -1.0
	var out := way.orthogonal() * (-side if way.x >= 0.0 else side)
	at += Vector2(out.x * 5.0, out.y * 5.0 * FLOOR)
	_mark(FOOT, at, at, way.angle() + randf_range(-0.08, 0.08), Vector2(0.36, 0.36 * side), 2.4, randf_range(0.55, 0.85), true)


## 검기가 나오는 순간. 초승달 선 위에서 바깥으로 튄다.
func crescent(center: Vector2, aim: Vector2, size: float) -> void:
	for i in 13:
		var turn := lerpf(-ARC_SPAN, ARC_SPAN, (i + randf_range(0.1, 0.9)) / 13.0)
		var from := _on_arc(center, aim, size, turn)
		var way := aim.rotated(turn * 0.8)
		var far := randf_range(14.0, 52.0) * (0.55 + 0.45 * cos(turn))
		var kind := BRUSH if randf() < 0.35 else (SPURT if randf() < 0.55 else SMALL_DROP)
		_mark(kind, from, from + way * far, way.angle(), Vector2.ONE * (0.15 + 0.27 * pow(randf(), 1.6)), randf_range(0.6, 1.3))


## 날아가는 검기에서 떨어지는 먹. 초승달 선 어디서든 떨어지되 끝 쪽이 잦다. wet은 남은 먹(0~1).
func shed(center: Vector2, aim: Vector2, size: float, wet: float) -> void:
	for i in randi_range(0, 3):
		if randf() > 0.3 + 0.7 * wet:
			continue
		var turn := (1.0 - pow(randf(), 1.6)) * ARC_SPAN * (1.0 if randf() < 0.5 else -1.0)
		var from := _on_arc(center, aim, size, turn) - aim * randf_range(0.0, 26.0)
		var way := aim.rotated(turn * randf_range(0.0, 0.35))
		var big := 0.10 + 0.24 * pow(randf(), 2.0)
		var kind := SMALL_DROP if randf() < 0.55 else (SPURT if randf() < 0.6 else BRUSH)
		_mark(kind, from, from + way * randf_range(2.0, 18.0), way.angle(), Vector2.ONE * big, randf_range(0.35, 0.95))


## 맞은 곳에서 밀려나는 쪽으로 부채꼴로 뿜는다. 가까이는 굵고 멀리는 가늘고 길다. amount는 먹의 양이다.
func spray(at: Vector2, push: Vector2, amount := 1.0) -> void:
	_mark(DROP, at + push * 8.0, at + push * 30.0, randf() * TAU, Vector2.ONE * 0.62 * sqrt(amount), 2.2)
	var drops := roundi(18.0 * amount)
	for i in drops:
		var far := lerpf(0.15, 1.0, (i + randf()) / drops)
		var way := push.rotated(clampf(randfn(0.0, 0.22), -0.48, 0.48))
		var size := lerpf(0.52, 0.18, far) * randf_range(0.75, 1.25)
		_mark(SPURT if randf() < 0.72 else DROP, at, at + way * lerpf(26.0, 150.0, far) * sqrt(amount), way.angle(), Vector2(size * lerpf(1.0, 1.7, far), size), randf_range(1.4, 2.4))
	for i in 3:                                    # 맞은 쪽으로 되튄 잔 방울
		var way := -push.rotated(randfn(0.0, 0.5))
		_mark(SMALL_DROP, at, at + way * randf_range(24.0, 46.0), way.angle(), Vector2.ONE * randf_range(0.16, 0.28), 1.2)


## 여기서부터 발이 끌리기 시작한다.
func drag_from(feet: Vector2) -> void:
	_dragged_from = feet


## 밀려나는 동안 부르면 일정한 간격으로 끌린 자국을 남긴다.
func drag(feet: Vector2) -> void:
	if feet.distance_to(_dragged_from) < SKID_EVERY:
		return
	skid(feet, feet - _dragged_from)
	_dragged_from = feet


## 밀려나며 두 발이 끌린 붓 자국
func skid(feet: Vector2, moved: Vector2) -> void:
	for side: float in [-1.0, 1.0]:
		var at := feet + Vector2(side * 10.0, side * 6.0 + 2.0) - moved.normalized() * 22.0
		_mark(BRUSH, at, at, moved.angle(), Vector2(0.56, 0.44), 2.2, 0.95, true)


## 쓰러져 바닥에 부딪힘. 몸 둘레에서 바닥을 따라 납작하게 퍼진다. half는 몸의 반 크기다.
func thud(at: Vector2, half: Vector2) -> void:
	for i in 20:
		var way := Vector2.from_angle((i + randf()) / 20.0 * TAU)
		var from := at + way * half
		var flung := Vector2(way.x, way.y * FLOOR) * randf_range(10.0, 44.0) * (0.6 + 0.4 * absf(way.x))
		_mark(SPURT if randf() < 0.65 else DROP, from, from + flung, way.angle(), Vector2.ONE * randf_range(0.20, 0.44), randf_range(1.6, 2.6), 1.0, true)


## 초승달 위의 한 점. turn 0이 나아가는 쪽 등이고 ±ARC_SPAN이 양 끝이다.
func _on_arc(center: Vector2, aim: Vector2, size: float, turn: float) -> Vector2:
	return center + Vector2(ARC_FRONT - ARC * (1.0 - cos(turn)), ARC * sin(turn)).rotated(aim.angle()) * size


func _mark(kind: Vector2i, from: Vector2, to: Vector2, turn: float, size: Vector2, life: float, shade := 1.0, on_floor := false) -> void:
	var shape := Transform2D(turn, size, 0.0, Vector2.ZERO)
	_shapes[_next] = Transform2D.IDENTITY.scaled(Vector2(1.0, FLOOR)) * shape if on_floor else shape
	_starts[_next] = from
	_spots[_next] = to
	_ages[_next] = 0.0
	_lives[_next] = life
	_shades[_next] = shade
	_kinds[_next] = randi_range(kind.x, kind.y)
	_next = (_next + 1) % MOST


func _process(delta: float) -> void:
	for i in MOST:
		_ages[i] += delta
	queue_redraw()


func _draw() -> void:
	for i in MOST:
		var left := 1.0 - _ages[i] / maxf(_lives[i], 0.001)
		if left <= 0.0:
			continue
		var landed := ease(minf(_ages[i] / LAND, 1.0), 0.4)
		var place := _shapes[i]
		place.origin = _starts[i].lerp(_spots[i], landed)
		draw_set_transform_matrix(place)
		@warning_ignore("integer_division")
		var cell := Rect2(_kinds[i] % 4 * CELL, _kinds[i] / 4 * CELL, CELL, CELL)
		draw_texture_rect_region(SHEET, Rect2(-CELL * 0.5, -CELL * 0.5, CELL, CELL), cell, Color(1, 1, 1, minf(left * 2.5, 1.0) * _shades[i]))
