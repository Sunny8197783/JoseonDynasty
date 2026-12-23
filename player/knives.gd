class_name Knives
extends Node2D
## 신칼. 주인공 둘레를 돌며 다가오는 귀신을 벤다.

const MOST := 6
const RADIUS := 128.0
const SPIN := 2.7
## 비스듬히 내려다본 바닥이라 도는 길도 위아래로 눌린다.
const FLAT := 0.74
## 칼 그림의 크기와 꼬리의 너비
const BLADE := 0.29
const TRAIL := 24.0
const CHEST := Vector2(0, -34)
## 같은 칼에 다시 베이기까지 걸리는 물리 장면 수. 한 번 스칠 때 한 번만 베인다.
const AGAIN := 25
const TRAIL_POINTS := 9
const TRAIL_LONG := 0.78
const INK := Color(0.09, 0.08, 0.095, 0.6)

## 익힌 단계의 세기. 아직 익히지 않았으면 null
var step: GrowthStep
var blades: Array[Knife] = []
## 깨달음이 바꾸는 것: 도는 반지름, 빠르기, 세기, 꼬리 길이의 배수와 칼의 짙기
var far := 1.0
var haste := 1.0
var might := 1.0
var tail := 1.0
var thick := 1.0:
	set(to):
		thick = to
		for blade in blades:
			blade.modulate.a = to
			blade.trail.modulate.a = to      # 따로 떨어져 그려져 칼의 짙기를 물려받지 않는다

var _angle := 0.0
var _out := 0.0


class Knife:
	extends Strike
	const REACH := 27.0
	var hub := Vector2.ZERO
	var size := 1.0
	var trail := Line2D.new()

	## 도는 칼은 volley가 흐른 장면 수다.
	func fresh(last: int) -> bool:
		return volley - last > AGAIN

	func way_at(at: Vector2) -> Vector2:
		return hub.direction_to(at)

	func touches(at: Vector2, radius: float) -> bool:
		var far := REACH * size + radius
		return at.distance_squared_to(global_position) < far * far


func _init() -> void:
	var taper := Curve.new()
	taper.add_point(Vector2(0.0, 1.0))
	taper.add_point(Vector2(1.0, 0.05))
	for i in MOST:
		var blade := Knife.new()
		blade.texture = preload("res://player/sinkal.png")
		blade.top_level = true
		blade.z_index = 1
		blade.force = 0.55
		blade.trail.top_level = true
		blade.trail.texture = preload("res://ui/growth_line.png")
		blade.trail.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		blade.trail.width_curve = taper
		blade.trail.default_color = INK
		blade.hide()
		add_child(blade)
		blade.add_child(blade.trail)
		blades.append(blade)


func learn(to: GrowthStep) -> void:
	if not step or to.count != step.count:      # 새 칼이 끼어들 때 안쪽에서 펼쳐진다
		_out = 0.6 if step else 0.0
	step = to
	for i in MOST:
		blades[i].visible = i < count()
		blades[i].size = step.size
		blades[i].scale = Vector2.ONE * BLADE * step.size
		blades[i].trail.width = TRAIL * step.size


func count() -> int:
	return mini(step.count, MOST) if step else 0


func turn(at: Vector2, damage: float, delta: float) -> void:
	if not step:
		return
	_angle = fposmod(_angle + SPIN * haste * delta, TAU)
	_out = move_toward(_out, 1.0, delta * 2.5)
	for i in count():
		var blade := blades[i]
		var here := _angle + TAU * i / count()
		blade.hub = at + CHEST
		blade.damage = damage * step.force * might
		blade.global_position = blade.hub + spot(here)
		blade.rotation = (spot(here + 0.05) - spot(here - 0.05)).angle() + PI * 0.5      # 칼끝이 도는 쪽을 본다
		blade.volley += 1
		var points := PackedVector2Array()
		for k in TRAIL_POINTS:
			points.append(blade.hub + spot(here - TRAIL_LONG * tail * k / (TRAIL_POINTS - 1)))
		blade.trail.points = points


## 쓰러지면 칼도 사라진다.
func drop() -> void:
	for blade in blades:
		blade.hide()
	step = null


## 도는 길에서 이 각도의 자리(가슴 기준)
func spot(angle: float) -> Vector2:
	var out := RADIUS * far * lerpf(1.0, step.size, 0.5) * ease(_out, 0.5)      # 칼이 커지는 만큼 다 넓히면 몸 곁이 빈다
	return Vector2(cos(angle), sin(angle) * FLAT) * out
