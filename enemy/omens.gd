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
const UNDER := preload("res://enemy/omen_under.gdshader")
## 몸 위로 비치는 테두리와 속의 짙기
const OVER_RING := 0.55
const OVER_FILL := 0.15


class Omen:
	var owner: Ghost
	var at: Vector2
	var way := Vector2.ZERO      # 0이면 동그라미
	var size: Vector2
	var seconds: float
	var age := 0.0

	## 그 자리에 선 사람이 이 자국 안에 있는가
	func holds(spot: Vector2) -> bool:
		if way == Vector2.ZERO:
			return Omens.within(spot, at, size.x)
		var gap := (spot - at).rotated(-way.angle())
		return gap.x > 0.0 and gap.x < size.x and absf(gap.y) < size.y * 0.5


var live: Array[Omen] = []
## 보스 기술의 이펙트. 바닥에 깔리는 것과 귀신들 위로 덮이는 것
var ground := SkillInk.new()
var air := SkillInk.new()
## 시간차로 터지는 자국들
var hazards := Hazards.new(self)

## 예고 밑에 까는 종이색. 검은 붓획이나 먹물 위에서도 붉은색이 그대로 보인다.
var _under := Node2D.new()
## 귀신이나 장승이 자국을 가리면 그 위로도 옅게 비친다. 주인공보다는 아래다.
var _over := Node2D.new()


func _ready() -> void:
	z_index = -1
	air.z_index = 3
	_under.show_behind_parent = true
	_under.material = ShaderMaterial.new()
	(_under.material as ShaderMaterial).shader = UNDER
	_under.draw.connect(_draw_under)
	add_child(_under)
	add_child(ground)
	add_child(air)
	_over.z_index = 2
	_over.draw.connect(_draw_over)
	add_child(_over)
	add_child(hazards)


func circle(owner_ghost: Ghost, at: Vector2, radius: float, seconds: float) -> Omen:
	return put(shape(at, Vector2.ZERO, Vector2(radius, radius * FLOOR), seconds), owner_ghost)


func path(owner_ghost: Ghost, from: Vector2, way: Vector2, length: float, width: float, seconds: float) -> Omen:
	return put(shape(from, way, Vector2(length, width), seconds), owner_ghost)


## 이 자국 하나만 지운다.
func drop(omen: Omen) -> void:
	live.erase(omen)
	_redraw()


## 모든 자국을 지운다(싸움터가 바뀔 때).
func wipe() -> void:
	live.clear()
	_redraw()


## 하던 짓을 그만두거나 마쳤다.
func clear(owner_ghost: Ghost) -> void:
	for i in range(live.size() - 1, -1, -1):
		if live[i].owner == owner_ghost:
			live.remove_at(i)
	_redraw()


static func within(at: Vector2, center: Vector2, radius: float) -> bool:
	var gap := at - center
	return Vector2(gap.x, gap.y / FLOOR).length() < radius


static func shape(at: Vector2, way: Vector2, size: Vector2, seconds: float) -> Omen:
	var omen := Omen.new()
	omen.at = at
	omen.way = way
	omen.size = size
	omen.seconds = seconds
	return omen


func put(omen: Omen, owner_ghost: Ghost = null) -> Omen:
	omen.owner = owner_ghost
	live.append(omen)
	return omen


func _physics_process(delta: float) -> void:
	if live.is_empty():
		return
	for i in range(live.size() - 1, -1, -1):
		live[i].age += delta
		if live[i].age > live[i].seconds + 0.12:
			live.remove_at(i)
	_redraw()


func _redraw() -> void:
	queue_redraw()
	_under.queue_redraw()
	_over.queue_redraw()


func _draw_under() -> void:
	for omen in live:
		var there := Color(1, 1, 1, 0.8 * _faint(omen))
		if omen.way == Vector2.ZERO:
			var half := omen.size / RING_AT
			_under.draw_set_transform(omen.at)
			_under.draw_texture_rect(FILL, Rect2(-half, half * 2.0), false, there)
		else:
			var wide := omen.size.y / PATH_FULL
			_under.draw_set_transform(omen.at, omen.way.angle())
			_under.draw_texture_rect(PATH, Rect2(0, -wide * 0.5, omen.size.x, wide), false, there)


func _draw_over() -> void:
	for omen in live:
		if omen.way == Vector2.ZERO:
			var half := omen.size / RING_AT
			_over.draw_set_transform(omen.at)
			_over.draw_texture_rect(RING, Rect2(-half, half * 2.0), false, Color(1, 1, 1, OVER_RING * _faint(omen)))
			_over.draw_texture_rect(FILL, Rect2(-half, half * 2.0), false, Color(1, 1, 1, OVER_FILL * _faint(omen)))
		else:
			var wide := omen.size.y / PATH_FULL
			_over.draw_set_transform(omen.at, omen.way.angle())
			_over.draw_texture_rect(PATH, Rect2(0, -wide * 0.5, omen.size.x, wide), false, Color(1, 1, 1, OVER_FILL * _faint(omen)))


## 나타나고 사라질 때의 옅음
func _faint(omen: Omen) -> float:
	return minf(omen.age / 0.12, 1.0) * clampf(1.0 - (omen.age - omen.seconds) / 0.12, 0.0, 1.0)


func _draw() -> void:
	for omen in live:
		var filled := clampf(omen.age / omen.seconds, 0.0, 1.0)
		var faint := _faint(omen)
		if omen.way == Vector2.ZERO:
			var half := omen.size / RING_AT
			draw_set_transform(omen.at)
			draw_texture_rect(RING, Rect2(-half, half * 2.0), false, Color(1, 1, 1, faint))
			draw_texture_rect(FILL, Rect2(-half * filled, half * 2.0 * filled), false, Color(1, 1, 1, faint * 0.6))
		else:
			draw_set_transform(omen.at, omen.way.angle())
			var whole := PATH.get_size()
			var wide := omen.size.y / PATH_FULL
			draw_texture_rect(PATH, Rect2(0, -wide * 0.5, omen.size.x, wide), false, Color(1, 1, 1, faint * 0.42))
			draw_texture_rect_region(PATH, Rect2(0, -wide * 0.5, omen.size.x * filled, wide), Rect2(0, 0, whole.x * filled, whole.y), Color(1, 1, 1, faint * 0.70))
	draw_set_transform(Vector2.ZERO)
