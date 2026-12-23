class_name EchoRing
extends Strike
## 방울 소리에 맞은 귀신에게서 되돌아 울리는 작은 소리 고리. 그 귀신은 비켜 가고 옆 귀신을 친다. 보스에게서 울린 것은 보스도 친다.

const SECONDS := 0.36
const FADE := 0.30
const RADIUS := 118.0
## 그림에서 먹 선이 놓인 반지름(픽셀)
const RING_AT := 226.0
## 소리가 나온 귀신이 선 자리. 여기까지는 치지 않는다.
const HOLLOW := 24.0
const PALE := 0.95
## 먹 고리 안쪽을 뒤따르는 노란 고리의 반지름(먹 고리의 몫)과 굵기(그림의 픽셀)
const INNER := 0.70
const INNER_WIDE := 17.0
const GOLD := Color(0.81, 0.62, 0.24, 0.9)
## 울리는 귀신이 종처럼 부르르 떤다.
const SHIVER := Vector2(1.20, 0.86)

var host: Ghost

var _wait := 0.0
var _age := INF
var _size := 1.0
var _of_boss := false


func _init() -> void:
	texture = preload("res://awaken/echo_ring.png")
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	top_level = true
	z_index = -1
	force = 0.35
	quiet = true
	hide()


func idle() -> bool:
	return _wait <= 0.0 and _age > SECONDS + FADE


## after초 뒤 ghost에게서 울린다. 그 사이 쓰러지면 쓰러진 자리에서 울린다.
func answer(ghost: Ghost, after: float, size: float) -> void:
	host = ghost
	global_position = ghost.chest()
	_of_boss = ghost.data.boss
	_size = size * (1.0 if not _of_boss else 1.35)
	_wait = after
	_age = 0.0


func _physics_process(delta: float) -> void:
	if idle():
		return
	if host:
		if host.can_be_hit():
			global_position = host.chest()
		else:
			host = null
	if _wait > 0.0:
		_wait -= delta
		if _wait > 0.0:
			return
		_ring()
	_age += delta
	scale = Vector2.ONE * RADIUS * _size / RING_AT * lerpf(0.12, 1.0, ease(minf(_age / SECONDS, 1.0), 0.45))
	modulate.a = PALE * (1.0 - smoothstep(SECONDS - 0.10, SECONDS + FADE, _age))
	if idle():
		hide()


func _ring() -> void:
	if host:
		host.squash(SHIVER if not _of_boss else Vector2(1.04, 0.97))
		host = null      # 울린 고리는 그 자리에 남는다
	volley += 1
	swing = next_swing()
	rotation = randf() * TAU
	show()


## 처음 방울 고리와 헷갈리지 않게, 되울린 고리는 먹과 노랑 두 겹이다.
func _draw() -> void:
	draw_arc(Vector2.ZERO, RING_AT * INNER, 0.0, TAU, 40, GOLD, INNER_WIDE, true)


## 막 울리기 시작했는가(소리를 낼 때)
func starting() -> bool:
	return visible and _age < 0.03


func live() -> bool:
	return visible and _age <= SECONDS


func way_at(at: Vector2) -> Vector2:
	return global_position.direction_to(at) if at.distance_squared_to(global_position) > 4.0 else Vector2.UP


func touches(at: Vector2, radius: float) -> bool:
	var far := at.distance_to(global_position)
	return far < RING_AT * scale.x + radius and (_of_boss or far > HOLLOW)
