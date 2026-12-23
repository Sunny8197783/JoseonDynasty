class_name FoxLash
extends Node2D
## 구미호가 길게 늘여 바닥을 치는 꼬리. 한 줄로 내리꽂거나(stab), 아홉이 한 바퀴 휩쓴다(whirl).
## 여우보다 위쪽(먼 쪽)을 치는 꼬리는 귀신들 뒤에, 아래쪽(가까운 쪽)을 치는 꼬리는 앞에 그린다.

const TAIL := preload("res://enemy/gumiho_tail_long.png")
const ROWS := 15
## 내리꽂는 꼬리: 폭, 다 뻗는 때, 거두기 시작하는 때, 사라지는 때, 뻗는 동안 솟은 높이, 등 위로 넘어가는 높이
const STAB_WIDE := 58.0
const REACHED := 0.06
const HELD := 0.20
const STAB_SECONDS := 0.42
const ARCH := 70.0
const OVER := 58.0
## 이만큼도 뻗지 않은 꼬리는 그리지 않는다. 짧은 꼬리가 배 밑 다리 사이로 늘어져 보이지 않게 엉덩이로 오그라들며 사라진다.
const SHORT := 0.40
const WHOLE := 0.70
## 휩쓰는 꼬리: 폭, 한 바퀴 도는 시간, 아홉 꼬리가 벌어진 각도, 끝이 뒤처지는 각도
const WHIRL_WIDE := 66.0
const WHIRL_SECONDS := 0.44
const FAN := 3.3
const LAG := 0.75


class Lash:
	var from: Vector2
	## 꼬리가 나는 엉덩이 자리(from에서 잰 거리)
	var rump: Vector2
	var way: Vector2
	var long: float
	var whirls := false
	var age := 0.0


var _live: Array[Lash] = []
var _front := Node2D.new()
var _spots := PackedVector2Array()
var _corners := PackedInt32Array()


func _init() -> void:
	_front.z_index = 3
	_front.draw.connect(_paint.bind(_front, true))
	add_child(_front)
	for row in ROWS:
		var v := 1.0 - float(row) / (ROWS - 1)
		_spots.append(Vector2(0.0, v))
		_spots.append(Vector2(1.0, v))
		if row > 0:
			var at := row * 2
			_corners.append_array([at - 2, at - 1, at, at - 1, at + 1, at])


func stab(from: Vector2, rump: Vector2, way: Vector2, long: float) -> void:
	_add(from, rump, way, long, false)


## way 쪽에서 시작해 한 바퀴 돈다. long은 가로 반지름
func whirl(at: Vector2, rump: Vector2, way: Vector2, long: float) -> void:
	_add(at, rump, way, long, true)


func clear() -> void:
	_live.clear()
	queue_redraw()
	_front.queue_redraw()


func busy() -> bool:
	return not _live.is_empty()


func _add(from: Vector2, rump: Vector2, way: Vector2, long: float, whirls: bool) -> void:
	var lash := Lash.new()
	lash.from = from
	lash.rump = rump
	lash.way = way
	lash.long = long
	lash.whirls = whirls
	_live.append(lash)


func _physics_process(delta: float) -> void:
	if _live.is_empty():
		return
	for i in range(_live.size() - 1, -1, -1):
		_live[i].age += delta
		if _live[i].age > (WHIRL_SECONDS if _live[i].whirls else STAB_SECONDS):
			_live.remove_at(i)
	queue_redraw()
	_front.queue_redraw()


func _draw() -> void:
	_paint(self, false)


func _paint(on: Node2D, near: bool) -> void:
	for lash in _live:
		if lash.whirls:
			_paint_whirl(on, lash, near)
		elif (lash.way.y >= 0.0) == near:
			_paint_stab(on, lash)


func _paint_stab(on: Node2D, lash: Lash) -> void:
	var t := lash.age
	var out := ease(minf(t / REACHED, 1.0), 0.5) * (1.0 - ease(clampf((t - HELD) / (STAB_SECONDS - HELD), 0.0, 1.0), 2.0))
	if out <= SHORT:
		return
	var high := ARCH * (1.0 - minf(t / REACHED, 1.0))
	var root := lash.from + lash.rump
	var middle := PackedVector2Array()
	for row in ROWS:
		var s := float(row) / (ROWS - 1)
		var near := (1.0 - s) * (1.0 - s)      # 엉덩이에서 나와 등 위를 넘어 바닥의 줄에 꽂힌다
		var whole := lash.from + lash.way * lash.long * s + lash.rump * near * (1.0 - s) - Vector2(0.0, OVER * 6.75 * s * near)
		middle.append(root.lerp(whole, out) - Vector2(0.0, high * sin(s * PI)))
	_strip(on, middle, STAB_WIDE * lerpf(0.6, 1.0, out), smoothstep(SHORT, WHOLE, out))


func _paint_whirl(on: Node2D, lash: Lash, near: bool) -> void:
	var t := lash.age / WHIRL_SECONDS
	var out := ease(minf(t / 0.14, 1.0), 0.5) * (1.0 - ease(clampf((t - 0.80) / 0.20, 0.0, 1.0), 2.0))
	if out <= SHORT:
		return
	var root := lash.from + lash.rump
	var head := lash.way.angle() + TAU * 1.15 * ease(t, 0.75)
	for i in FoxTails.COUNT:
		var turn := head - FAN * i / (FoxTails.COUNT - 1)
		if (sin(turn - LAG * 0.5) >= 0.0) != near:
			continue
		var middle := PackedVector2Array()
		for row in ROWS:
			var s := float(row) / (ROWS - 1)
			var ray := Vector2.from_angle(turn - LAG * s * s)
			middle.append(root.lerp(lash.from + Vector2(ray.x, ray.y * Omens.FLOOR) * lash.long * s + lash.rump * pow(1.0 - s, 1.6), out))
		_strip(on, middle, WHIRL_WIDE * (1.0 - 0.05 * i), (1.0 - 0.07 * i) * smoothstep(SHORT, WHOLE, out))


## 가운데 선을 따라 꼬리 그림을 휘어 그린다.
func _strip(on: Node2D, middle: PackedVector2Array, wide: float, faint: float) -> void:
	var points := PackedVector2Array()
	for row in ROWS:
		var way := middle[mini(row + 1, ROWS - 1)] - middle[maxi(row - 1, 0)]
		var across := way.normalized().orthogonal() * wide * 0.5
		points.append(middle[row] + across)
		points.append(middle[row] - across)
	RenderingServer.canvas_item_add_triangle_array(on.get_canvas_item(), _corners, points, PackedColorArray([Color(1, 1, 1, faint)]), _spots, PackedInt32Array(), PackedFloat32Array(), TAIL.get_rid())
