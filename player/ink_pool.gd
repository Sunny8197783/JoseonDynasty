class_name InkPool
extends Strike
## 고인 먹물 한 웅덩이. 번지며 고였다가 마르고, 그동안 반 초마다 한 번씩 밟은 귀신을 태운다.

const SECONDS := 3.4
const SPREAD := 0.30
const DRY := 0.6
const TICK := 0.5
const RADIUS := 92.0
const FLOOR := 0.56
const CHEST := Vector2(0, -36)
const THICK := 0.88

## 그림의 짙기 배수(먹길에서는 길이 앞에 보이게 옅게 고인다)
var pale := 1.0
## 고이는 크기의 배수
var small := 1.0

var _age := INF
var _size := 1.0
var _until_tick := 0.0


func _init() -> void:
	texture = preload("res://player/ink_pool.png")
	top_level = true
	z_index = -1
	force = 0.0
	staggers = false
	quiet = true
	hide()


func gather(at: Vector2, size: float) -> void:
	_age = 0.0
	_size = size * small
	_until_tick = SPREAD
	global_position = at
	flip_h = randf() < 0.5
	flip_v = randf() < 0.5
	show()
	_show()


func holds(at: Vector2) -> bool:
	if not visible or _age > SECONDS - DRY * 0.5:
		return false
	var gap := at - global_position
	return Vector2(gap.x, gap.y / FLOOR).length() < RADIUS * _size


## 마르기 시작할 때까지 남은 시간. 고여 있지 않으면 0
func left() -> float:
	return maxf(SECONDS - DRY - _age, 0.0) if visible and _age > SPREAD else 0.0


## 적어도 seconds 동안은 마르지 않는다(이무기가 나와 있는 동안).
func keep(seconds: float) -> void:
	_age = minf(_age, SECONDS - DRY - seconds)


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_until_tick -= delta
	if _until_tick <= 0.0:
		_until_tick += TICK
		volley += 1
		swing = next_swing()
	if _age > SECONDS:
		hide()
		return
	_show()


func _show() -> void:
	var spread := ease(clampf(_age / SPREAD, 0.0, 1.0), 0.3)
	var beat := 0.035 * sin(_age * 5.0)
	scale = Vector2(1.0 + beat, FLOOR * texture.get_width() / texture.get_height() * (1.0 - beat)) * RADIUS * 2.2 * _size * spread / texture.get_width()
	modulate.a = THICK * pale * (1.0 - smoothstep(SECONDS - DRY, SECONDS, _age))


func live() -> bool:
	return visible and _age > SPREAD


func way_at(at: Vector2) -> Vector2:
	return global_position.direction_to(at - CHEST)


func touches(at: Vector2, radius: float) -> bool:
	var gap := at - CHEST - global_position
	return Vector2(gap.x, gap.y / FLOOR).length() < RADIUS * _size + radius * 0.5
