class_name Knives
extends Node2D
## 신칼. 주인공 둘레를 돌며 다가오는 귀신을 벤다.

const MOST := 6
const RADIUS := 128.0
const SPIN := 2.7
## 비스듬히 내려다본 바닥이라 도는 길도 위아래로 눌린다.
const FLAT := 0.74
const CHEST := Vector2(0, -34)
## 같은 칼에 다시 베이기까지 걸리는 물리 장면 수. 한 번 스칠 때 한 번만 베인다.
const AGAIN := 25
const TRAIL_POINTS := 9
const TRAIL_LONG := 0.78
const INK := Color(0.09, 0.08, 0.095, 0.6)

## 익힌 단계의 세기. 아직 익히지 않았으면 null
var step: GrowthStep
var blades: Array[Knife] = []

var _angle := 0.0
var _out := 0.0


class Knife:
	extends Strike
	const REACH := 27.0
	var hub := Vector2.ZERO
	var trail := Line2D.new()

	## 도는 칼은 volley가 흐른 장면 수다.
	func fresh(last: int) -> bool:
		return volley - last > AGAIN

	func way_at(at: Vector2) -> Vector2:
		return hub.direction_to(at)

	func touches(at: Vector2, radius: float) -> bool:
		return at.distance_squared_to(global_position) < (REACH + radius) * (REACH + radius)


func _init() -> void:
	var taper := Curve.new()
	taper.add_point(Vector2(0.0, 1.0))
	taper.add_point(Vector2(1.0, 0.05))
	for i in MOST:
		var blade := Knife.new()
		blade.texture = preload("res://player/sinkal.png")
		blade.top_level = true
		blade.z_index = 1
		blade.scale = Vector2.ONE * 0.29
		blade.force = 0.55
		blade.trail.top_level = true
		blade.trail.texture = preload("res://ui/growth_line.png")
		blade.trail.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		blade.trail.width = 24.0
		blade.trail.width_curve = taper
		blade.trail.default_color = INK
		blade.hide()
		add_child(blade)
		blade.add_child(blade.trail)
		blades.append(blade)


func learn(to: GrowthStep) -> void:
	_out = 0.6 if step else 0.0      # 새 칼이 끼어들 때 안쪽에서 펼쳐진다
	step = to
	for i in MOST:
		blades[i].visible = i < count()


func count() -> int:
	return mini(step.count, MOST) if step else 0


func turn(at: Vector2, damage: float, delta: float) -> void:
	if not step:
		return
	_angle = fposmod(_angle + SPIN * delta, TAU)
	_out = move_toward(_out, 1.0, delta * 2.5)
	for i in count():
		var blade := blades[i]
		var here := _angle + TAU * i / count()
		blade.hub = at + CHEST
		blade.damage = damage * step.force
		blade.global_position = blade.hub + _spot(here)
		blade.rotation = (_spot(here + 0.05) - _spot(here - 0.05)).angle() + PI * 0.5      # 칼끝이 도는 쪽을 본다
		blade.volley += 1
		var points := PackedVector2Array()
		for k in TRAIL_POINTS:
			points.append(blade.hub + _spot(here - TRAIL_LONG * k / (TRAIL_POINTS - 1)))
		blade.trail.points = points


## 쓰러지면 칼도 사라진다.
func drop() -> void:
	for blade in blades:
		blade.hide()
	step = null


func _spot(angle: float) -> Vector2:
	var far := RADIUS * step.size * ease(_out, 0.5)
	return Vector2(cos(angle), sin(angle) * FLAT) * far
