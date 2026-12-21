class_name Ribbon
extends Node2D
## 허리에 묶인 붉은 띠 한 가닥. 매듭을 따라 끌려오며 바람에 흔들린다. 전역 좌표로 계산하고 그린다.

const POINTS := 10
const GRAVITY := 520.0
const DRAG := 0.90
const INK := Color(0.05, 0.045, 0.05)
const CRIMSON := Color(0.60, 0.13, 0.19)

@export var segment := 7.0
@export var width := 9.0
@export var phase := 0.0

## 천이 흘러가려는 방향(초당 픽셀²). 몸이 달리는 반대쪽으로 준다.
var wind := Vector2.ZERO
## 이보다 아래로는 늘어지지 않고 땅에 놓인다.
var ground := INF

var _now := PackedVector2Array()
var _before := PackedVector2Array()
var _time := 0.0
var _line := Line2D.new()


func _ready() -> void:
	top_level = true
	var taper := Curve.new()
	taper.add_point(Vector2(0.0, 0.55))
	taper.add_point(Vector2(0.65, 1.0))
	taper.add_point(Vector2(1.0, 0.35))
	# 폭 방향으로 투명 → 먹선 → 붉은 천 → 먹선 → 투명. 가장자리가 매끈하게 나온다.
	var colors := Gradient.new()
	colors.offsets = PackedFloat32Array([0.0, 0.12, 0.22, 0.32, 0.68, 0.78, 0.88, 1.0])
	colors.colors = PackedColorArray([Color(INK, 0.0), INK, INK, CRIMSON, CRIMSON, INK, INK, Color(INK, 0.0)])
	var cloth := GradientTexture2D.new()
	cloth.gradient = colors
	cloth.width = 4
	cloth.height = 64
	cloth.fill_from = Vector2.ZERO
	cloth.fill_to = Vector2(0.0, 1.0)
	_line.texture = cloth
	_line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	_line.joint_mode = Line2D.LINE_JOINT_ROUND
	_line.width_curve = taper
	_line.width = width + 6.0
	add_child(_line)


func reset(anchor: Vector2) -> void:
	_now.resize(POINTS)
	for i in POINTS:
		_now[i] = anchor + Vector2(0.0, segment * i)
	_before = _now.duplicate()


func follow(anchor: Vector2, delta: float) -> void:
	_time += delta
	for i in range(1, POINTS):
		var far := float(i) / POINTS
		var flutter := Vector2(sin(_time * 5.0 + phase - far * 5.0), cos(_time * 7.0 + phase - far * 6.0)) * (60.0 + wind.length() * 0.35) * far
		var here := _now[i]
		_now[i] = here + (here - _before[i]) * DRAG + (Vector2(0.0, GRAVITY) + wind + flutter) * delta * delta
		_before[i] = here
	for _pass in 6:
		_now[0] = anchor
		for i in range(1, POINTS):
			var gap := _now[i] - _now[i - 1]
			var fix := gap * (1.0 - segment / maxf(gap.length(), 0.001))
			if i == 1:
				_now[i] -= fix
			else:
				_now[i - 1] += fix * 0.5
				_now[i] -= fix * 0.5
	_now[0] = anchor
	for i in POINTS:
		_now[i].y = minf(_now[i].y, ground)
	_line.points = _now
