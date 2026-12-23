class_name FoxTails
extends Node2D
## 구미호의 등 뒤에 부채처럼 펼쳐진 아홉 꼬리. 저마다 다른 때에 천천히 물결친다. GhostBody의 그림에 붙어 함께 뒤집히고 스러진다.
## 모양을 정하는 수는 art_source/mid_cut.py의 portrait()와 같다.

const TAIL := preload("res://enemy/gumiho_tail.png")
const COUNT := 9
## 꼬리 한 가닥을 나누는 마디 수, 길이와 폭(그림 픽셀)
const ROWS := 9
const LONG := 250.0
const WIDE := 76.0
## 바깥 꼬리가 말리는 각도(도), 물결치는 각도와 빠르기
const CURL := 46.0
const WAVE := 7.0
const SLOW := 1.7
## 자세가 바뀔 때 꼬리가 따라가는 빠르기
const FOLLOW := 9.0
## 그림마다 꼬리가 나는 점(그림 픽셀), 부채꼴의 가운데 방향(도, 위가 90), 벌어지는 각도(도)
const POSES := {
	preload("res://enemy/gumiho_walk1.png"): [Vector2(408, 295), 52.0, 70.0],
	preload("res://enemy/gumiho_walk2.png"): [Vector2(377, 315), 52.0, 70.0],
	preload("res://enemy/gumiho_walk3.png"): [Vector2(403, 285), 52.0, 70.0],
	preload("res://enemy/gumiho_crouch.png"): [Vector2(411, 260), 66.0, 78.0],
	preload("res://enemy/gumiho_run.png"): [Vector2(403, 316), 34.0, 46.0],
	preload("res://enemy/gumiho_howl.png"): [Vector2(333, 349), 46.0, 74.0],
	preload("res://enemy/gumiho_reel.png"): [Vector2(363, 312), 40.0, 84.0],
}

## 벼를 때 꼿꼿이 서서 떤다(0~1).
var flare := 0.0
## 꼬리마다 바닥을 치러 나가 있는 정도(1이면 등 뒤에 없다)
var away := PackedFloat32Array()

var _foot := Vector2.ZERO
var _aim := 52.0
var _spread := 70.0
var _clock := 0.0
var _order: Array[int] = []
var _points := PackedVector2Array()
var _spots := PackedVector2Array()
var _colors := PackedColorArray()
var _corners := PackedInt32Array()


func _init(foot: Vector2) -> void:
	_foot = foot
	away.resize(COUNT)
	for i in COUNT:
		_order.append(i)
	_order.sort_custom(func(a: int, b: int) -> bool: return absi(a * 2 - COUNT + 1) > absi(b * 2 - COUNT + 1))      # 가운데 꼬리가 맨 앞
	_points.resize(COUNT * ROWS * 2)
	_colors.resize(COUNT * ROWS * 2)
	_colors.fill(Color.WHITE)
	for i in COUNT:
		for row in ROWS:
			var v := 1.0 - float(row) / (ROWS - 1)      # 그림은 위가 꼬리 끝이다
			_spots.append(Vector2(0.0, v))
			_spots.append(Vector2(1.0, v))
			if row > 0:
				var at := (i * ROWS + row) * 2
				_corners.append_array([at - 2, at - 1, at, at - 1, at + 1, at])


func _process(delta: float) -> void:
	_clock += delta
	var pose: Array = POSES.get((get_parent() as Sprite2D).texture, [])
	visible = not pose.is_empty()      # 서 있는 그림(귀신 정보)에는 꼬리가 이미 그려져 있다
	if not visible:
		return
	var follow := 1.0 - exp(-FOLLOW * delta)
	_aim = lerpf(_aim, lerpf(pose[1], 74.0, flare * 0.6), follow)
	_spread = lerpf(_spread, lerpf(pose[2], 88.0, flare), follow)
	position = (pose[0] as Vector2) - _foot
	for k in COUNT:
		_lay(k, _order[k])
	queue_redraw()


## k번째로 그릴 자리에 꼬리 i의 마디들을 놓는다. 뿌리에서는 모여 나와 끝으로 갈수록 벌어진다.
func _lay(k: int, i: int) -> void:
	var side := (i - (COUNT - 1) * 0.5) / ((COUNT - 1) * 0.5)
	var out := 1.0 - away[i]
	var beat := _clock * SLOW + i * 1.37
	var wave := sin(beat) * WAVE + sin(_clock * 31.0 + i * 2.1) * 2.2 * flare
	var tip := sin(beat - 1.1) * WAVE * 1.6
	var step := LONG * (1.0 - 0.10 * absf(side)) * out / (ROWS - 1)
	var half := WIDE * 0.5 * sqrt(out) * smoothstep(0.25, 0.5, out)      # 덜 돋은 꼬리는 숨긴다
	var at := Vector2.ZERO
	for row in ROWS:
		var t := float(row) / (ROWS - 1)
		var turn := _aim + _spread * side * (0.45 + 0.80 * t) + CURL * side * t * t + wave * t + tip * t * t
		var way := Vector2.from_angle(-deg_to_rad(turn))
		var across := way.orthogonal() * half
		var here := (k * ROWS + row) * 2
		_points[here] = at + across
		_points[here + 1] = at - across
		at += way * step


func _draw() -> void:
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), _corners, _points, _colors, _spots, PackedInt32Array(), PackedFloat32Array(), TAIL.get_rid())
