class_name Omens
extends Node2D
## 곧 위험해질 바닥을 붉은 붓자국으로 미리 보여 준다. 다 차오르는 순간 공격이 온다.

## 길 그림에서 붓이 칠해진 너비의 몫
const PATH_FULL := 0.85
const RING := preload("res://enemy/omen_ring.png")
const FILL := preload("res://enemy/omen_fill.png")
const PATH := preload("res://enemy/omen_path.png")
## 비스듬히 내려다본 바닥이라 동그라미는 위아래로 눌린다.
const FLOOR := 0.62
## 그림에서 붓선이 놓인 반지름의 비율
const RING_AT := 0.86


class Omen:
	var owner: Ghost
	var at: Vector2
	var way := Vector2.ZERO      # 0이면 동그라미
	var size: Vector2
	var seconds: float
	var age := 0.0


var live: Array[Omen] = []
## 보스 기술의 이펙트. 바닥에 깔리는 것과 귀신들 위로 덮이는 것
var ground := SkillInk.new()
var air := SkillInk.new()


func _ready() -> void:
	z_index = -1
	air.z_index = 3
	add_child(ground)
	add_child(air)


func circle(owner_ghost: Ghost, at: Vector2, radius: float, seconds: float) -> void:
	_add(owner_ghost, at, Vector2.ZERO, Vector2(radius, radius * FLOOR), seconds)


func path(owner_ghost: Ghost, from: Vector2, way: Vector2, length: float, width: float, seconds: float) -> void:
	_add(owner_ghost, from, way, Vector2(length, width), seconds)


## 하던 짓을 그만두거나 마쳤다.
func clear(owner_ghost: Ghost) -> void:
	for i in range(live.size() - 1, -1, -1):
		if live[i].owner == owner_ghost:
			live.remove_at(i)
	queue_redraw()


static func within(at: Vector2, center: Vector2, radius: float) -> bool:
	var gap := at - center
	return Vector2(gap.x, gap.y / FLOOR).length() < radius


func _add(owner_ghost: Ghost, at: Vector2, way: Vector2, size: Vector2, seconds: float) -> void:
	var omen := Omen.new()
	omen.owner = owner_ghost
	omen.at = at
	omen.way = way
	omen.size = size
	omen.seconds = seconds
	live.append(omen)


func _physics_process(delta: float) -> void:
	if live.is_empty():
		return
	for i in range(live.size() - 1, -1, -1):
		live[i].age += delta
		if live[i].age > live[i].seconds + 0.12:
			live.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for omen in live:
		var filled := clampf(omen.age / omen.seconds, 0.0, 1.0)
		var faint := minf(omen.age / 0.12, 1.0) * clampf(1.0 - (omen.age - omen.seconds) / 0.12, 0.0, 1.0)
		if omen.way == Vector2.ZERO:
			var half := omen.size / RING_AT
			draw_set_transform(omen.at)
			draw_texture_rect(RING, Rect2(-half, half * 2.0), false, Color(1, 1, 1, faint))
			draw_texture_rect(FILL, Rect2(-half * filled, half * 2.0 * filled), false, Color(1, 1, 1, faint * 0.6))
		else:
			draw_set_transform(omen.at, omen.way.angle())
			var whole := PATH.get_size()
			var wide := omen.size.y / PATH_FULL
			draw_texture_rect(PATH, Rect2(0, -wide * 0.5, omen.size.x, wide), false, Color(1, 1, 1, faint * 0.30))
			draw_texture_rect_region(PATH, Rect2(0, -wide * 0.5, omen.size.x * filled, wide), Rect2(0, 0, whole.x * filled, whole.y), Color(1, 1, 1, faint * 0.62))
	draw_set_transform(Vector2.ZERO)
