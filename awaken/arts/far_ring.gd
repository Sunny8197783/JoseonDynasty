class_name FarRing
extends Strike
## 일곱째 방울이 울리는 소리. 화면 끝까지 옅은 고리가 퍼지며 지나간 귀신을 한 번씩 친다.

const SECONDS := 0.70
const FAR := 760.0
const PALE := 0.55
const INK := Color(0.09, 0.08, 0.095)
## 고리가 커져도 먹 선은 가늘다. 큰 그림을 늘이면 선까지 굵어지므로 선으로 그린다.
const THICK := 24.0
const CORNERS := 96

var _age := INF
## 붉은 자국이 떠 있으면 더 옅게
var _yield := 1.0
var _line := Line2D.new()


func _init() -> void:
	var press := Curve.new()      # 붓이 눌린 자리와 스친 자리
	for point: Vector2 in [Vector2(0.0, 0.35), Vector2(0.18, 1.0), Vector2(0.45, 0.45), Vector2(0.72, 0.9), Vector2(1.0, 0.3)]:
		press.add_point(point)
	_line.width_curve = press
	_line.default_color = INK
	_line.texture = preload("res://ui/big_stroke.png")
	_line.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	for i in CORNERS + 3:      # 끝이 처음을 조금 지나쳐 붓으로 두른 고리처럼 겹친다
		var part := float(i) / CORNERS
		_line.add_point(Vector2.from_angle(TAU * part) * (1.0 + 0.010 * sin(part * 15.0) + 0.006 * sin(part * 31.0) + 0.012 * part))
	add_child(_line)
	top_level = true
	z_index = -3
	force = 0.4
	quiet = true
	hide()


func spread(at: Vector2, pale: float) -> void:
	global_position = at
	_age = 0.0
	_yield = pale
	volley += 1
	swing = next_swing()
	rotation = randf() * TAU
	_show()
	show()


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_show()
	if _age > SECONDS:
		hide()


func _show() -> void:
	var part := clampf(_age / SECONDS, 0.0, 1.0)
	scale = Vector2.ONE * _reach()
	_line.width = THICK / scale.x
	modulate.a = PALE * _yield * (1.0 - smoothstep(0.45, 1.0, part))


func _reach() -> float:
	return FAR * lerpf(0.08, 1.0, ease(clampf(_age / SECONDS, 0.0, 1.0), 0.7))


func way_at(at: Vector2) -> Vector2:
	return global_position.direction_to(at) if at.distance_squared_to(global_position) > 4.0 else Vector2.UP


func touches(at: Vector2, radius: float) -> bool:
	return at.distance_to(global_position) < _reach() + radius
