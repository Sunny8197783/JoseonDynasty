class_name Rift
extends Strike
## 마주 선 장승 부부 사이 바닥에 간 먹 금. 둘이 구를 때마다 벌어지며 그 위의 귀신을 친다.

const CRACK := preload("res://awaken/rift.png")
const WIDE := 70.0
const LIVE_TICKS := 2
const GROW := 0.22
const LEAVE := 0.4
const FLOOR := 0.62
const CHEST := Vector2(0, -36)
## 양 끝이 장승의 발밑으로 파고드는 길이
const UNDER := 22.0

var thin := 1.0

var _age := 0.0
var _stay := 3.0
var _half := 130.0
var _size := 1.0
var _ticks := 0
var _since := 9.0


func _init() -> void:
	top_level = true
	z_index = -2
	quiet = true
	force = 0.35
	hide()


func lie(at: Vector2, half: float, size: float, after: float, stay: float) -> void:
	global_position = at
	_half = half
	_size = size
	_age = -after
	_stay = stay
	_ticks = 0
	_since = 9.0
	show()


## 장승이 굴렀다. 금이 벌어진다.
func jolt() -> void:
	if not visible or _age < 0.0:
		return
	_since = 0.0
	_ticks = LIVE_TICKS
	volley += 1
	swing = next_swing()


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_since += delta
	_ticks -= 1
	if _age > _stay + LEAVE:
		hide()
	queue_redraw()


func live() -> bool:
	return visible and _ticks > 0


func way_at(at: Vector2) -> Vector2:
	return Vector2.DOWN if at.y - CHEST.y > global_position.y else Vector2.UP


func touches(at: Vector2, radius: float) -> bool:
	var gap := at - CHEST - global_position
	return absf(gap.x) < _half + radius * 0.5 and absf(gap.y) < (WIDE * 0.5 * _size + radius) * FLOOR + 6.0


## 양쪽 장승의 발밑에서 가운데로 갈라져 들어온다.
func _draw() -> void:
	if _age < 0.0:
		return
	var part := ease(clampf(_age / GROW, 0.0, 1.0), 0.6)
	var left := 1.0 - clampf((_age - _stay) / LEAVE, 0.0, 1.0)
	var wide := (_half + UNDER) * part
	var high := WIDE * 1.25 * _size * (1.0 + 0.42 * exp(-_since * 9.0)) * lerpf(0.4, 1.0, left)
	var shade := Color(1, 1, 1, left * thin)
	var whole := CRACK.get_size()
	var full := _half + UNDER
	draw_texture_rect_region(CRACK, Rect2(-full, -high * 0.5, wide, high), Rect2(0, 0, whole.x * 0.5 * part, whole.y), shade)
	draw_texture_rect_region(CRACK, Rect2(full - wide, -high * 0.5, wide, high), Rect2(whole.x * (1.0 - 0.5 * part), 0, whole.x * 0.5 * part, whole.y), shade)
