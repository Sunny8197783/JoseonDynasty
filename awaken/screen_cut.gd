class_name ScreenCut
extends Strike
## 화면을 가로지르는 붓획 하나. 한쪽 끝에서 다른 쪽 끝까지 그어지며, 획이 지나간 곳에 있던 귀신을 모두 벤다.
## 붉은 예고를 가리지 않게 바닥에 그려진다.

const SWEEP := 0.10
const LIVE := 0.13
const SECONDS := 0.45
const CHEST := Vector2(0, -36)
const DRY := preload("res://awaken/dry.tres")
## 이만큼(픽셀) 안에서는 붓이 스쳐 지나가 주인공을 가리지 않는다.
const BARE := 104.0

## 획의 그림. 흰 그림이면 tint로 물들인다.
var picture: Texture2D
var tint := Color.WHITE

var _age := INF
var _half := 40.0
var _long := 1600.0


func _init() -> void:
	top_level = true
	z_index = -2
	force = 0.8
	material = ShaderMaterial.new()
	(material as ShaderMaterial).shader = preload("res://awaken/stroke.gdshader")
	hide()


## 짙기 배수. 붉은 자국이 떠 있으면 낮춘다.
func fade(to: float) -> void:
	(material as ShaderMaterial).set_shader_parameter(&"faint", to)


## through를 지나 way 쪽으로, 화면(view)을 끝에서 끝까지 긋는다. 붓이 닿는 곳과 마른 끝이 모두 화면 안에 보이게 그 방향의 길이에 맞춘다.
func cut(through: Vector2, way: Vector2, view: Rect2, width: float) -> void:
	aim = way
	volley += 1
	_age = 0.0
	_half = width * 0.5
	var from := _edge(through, -way, view)
	var to := _edge(through, way, view)
	_long = from.distance_to(to) + 40.0
	global_position = (from + to) * 0.5
	rotation = way.angle()
	(material as ShaderMaterial).set_shader_parameter(&"bare", Vector2((through - from).dot(way) / _long, BARE / _long))
	show()
	queue_redraw()


## from에서 way로 나아가 화면 가장자리에 닿는 곳
func _edge(from: Vector2, way: Vector2, view: Rect2) -> Vector2:
	var far := INF
	for axis in 2:
		if absf(way[axis]) > 0.001:
			far = minf(far, ((view.end[axis] if way[axis] > 0.0 else view.position[axis]) - from[axis]) / way[axis])
	return from + way * maxf(far, 0.0)


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	queue_redraw()
	if _age > SECONDS:
		hide()


func _drawn() -> float:
	return ease(clampf(_age / SWEEP, 0.0, 1.0), 0.6)


func _draw() -> void:
	var part := _drawn()
	(material as ShaderMaterial).set_shader_parameter(&"front", part * 1.3)
	var high := _half * 2.4 * lerpf(1.0, 0.86, smoothstep(SWEEP, SECONDS, _age))
	var there := 1.0 - smoothstep(0.16, SECONDS, _age)
	draw_texture_rect(picture, Rect2(-_long * 0.5, -high * 0.5, _long, high), false, Color(tint, there))


func live() -> bool:
	return visible and _age < LIVE


## 획의 바깥쪽으로 밀려난다.
func way_at(at: Vector2) -> Vector2:
	return aim.orthogonal() * (1.0 if (at - global_position).dot(aim.orthogonal()) > 0.0 else -1.0)


func touches(at: Vector2, radius: float) -> bool:
	var gap := (at - CHEST * 0.4 - global_position).rotated(-rotation)
	return absf(gap.y) < _half + radius * 0.6 and gap.x < _long * (_drawn() - 0.5)
