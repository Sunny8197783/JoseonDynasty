class_name Bolt
extends Strike
## 벼락 한 줄기. 노린 자리 위에 먹구름이 모였다가 벼락이 내리꽂히고, 바닥에 그을린 자국이 남았다가 마른다.

const GATHER := 0.30
const FLICKER := 0.05
const SECONDS := 1.0
## 맞는 순간은 물리 장면 몇 장 동안만이다.
const LIVE_TICKS := 2
const RADIUS := 74.0
const FLOOR := 0.62
const CHEST := Vector2(0, -36)
const CLOUD_AT := Vector2(0, -290)
## 구름은 작고 옅게. 크면 귀신과 붉은 경고를 가린다.
const CLOUD_SIZE := 0.40
const CLOUD_THICK := 0.85
## 구름이 주인공 위에 뜨면 이만큼 옅어진다.
const OVER_HERO := 0.25
const BOLTS: Array[Texture2D] = [preload("res://player/bolt_1.png"), preload("res://player/bolt_2.png"), preload("res://player/bolt_3.png")]
const SCORCHES: Array[Texture2D] = [preload("res://player/scorch_1.png"), preload("res://player/scorch_2.png"), preload("res://player/scorch_3.png")]
## 번쩍임을 껐을 때의 짙기
const SOFT := 0.55

## 내리꽂혔다.
signal landed

## 몇 번째로 부른 벼락인가
var cast := 0

var _age := 0.0
var _size := 1.0
var _ticks := 0
var _first := 0
var _cloud := Sprite2D.new()
var _flash := Sprite2D.new()


func _init() -> void:
	top_level = true
	z_index = -1
	force = 0.85
	_cloud.texture = preload("res://player/cloud.png")
	_cloud.position = CLOUD_AT
	_flash.centered = false
	for part: Sprite2D in [_flash, _cloud]:
		part.z_index = 4
		part.z_as_relative = false
		add_child(part)
	hide()


func fall(at: Vector2, size: float, after: float) -> void:
	_age = -after
	_size = size
	_ticks = 0
	_first = randi() % BOLTS.size()
	volley += 1
	global_position = at
	texture = null
	scale = Vector2.ONE
	_cloud.position = CLOUD_AT
	_flash.hide()
	_cloud.scale = Vector2.ZERO
	_cloud.flip_h = randf() < 0.5
	show()


func _physics_process(delta: float) -> void:
	if not visible:
		return
	var before := _age
	_age += delta
	if _ticks > 0:
		_ticks -= 1
	if before < GATHER and _age >= GATHER:
		_ticks = LIVE_TICKS
		landed.emit()
	if _age > SECONDS:
		hide()
		return
	_show()


func _show() -> void:
	var since := _age - GATHER
	var gather := clampf(_age / GATHER, 0.0, 1.0)
	var gone := smoothstep(0.05, 0.28, since)
	_cloud.scale = Vector2.ONE * CLOUD_SIZE * _size * (ease(gather, 0.35) + 0.25 * gone)
	_cloud.modulate.a = gather * (1.0 - gone) * CLOUD_THICK * _clear_of_hero()
	_flash.visible = since >= 0.0 and since < FLICKER * 5.0
	if since < 0.0:
		return
	var step := int(since / FLICKER)
	_flash.texture = BOLTS[(_first + step) % BOLTS.size()]
	var bolt := _flash.texture.get_size()
	_flash.scale = Vector2(_size, -CLOUD_AT.y / bolt.y)      # 벼락은 구름 한가운데에서 시작한다
	_flash.offset = Vector2(-bolt.x * 0.5, -bolt.y + 6.0)
	_flash.modulate.a = (1.0 if Settings.flash else SOFT) * (1.0 - smoothstep(FLICKER * 2.0, FLICKER * 5.0, since))
	texture = SCORCHES[0 if since < 0.05 else 1 if since < 0.32 else 2]
	scale = Vector2(1.0, FLOOR) * _size * RADIUS * 3.1 / texture.get_width() * lerpf(0.85, 1.0, ease(minf(since / 0.2, 1.0), 0.3))
	self_modulate.a = 0.85 - 0.85 * smoothstep(0.35, SECONDS - GATHER, since)
	var behind := _over_hero()
	for part: Sprite2D in [_flash, _cloud]:      # 바닥 자국만 눌리고 하늘 쪽은 그대로
		part.scale /= scale
		part.z_index = -1 if behind else 4
	_cloud.position = CLOUD_AT / scale


## 천벌은 주인공을 따라다니므로, 부모의 자리가 곧 주인공의 자리다.
func _clear_of_hero() -> float:
	var gap := (get_parent() as Node2D).global_position + CHEST - global_position - CLOUD_AT
	return lerpf(OVER_HERO, 1.0, smoothstep(50.0, 105.0, gap.length()))


## 줄기가 주인공 몸 위를 지나는가. 그동안은 주인공 뒤에 그린다.
func _over_hero() -> bool:
	var gap := (get_parent() as Node2D).global_position - global_position
	return absf(gap.x) < 62.0 * _size and gap.y > CLOUD_AT.y - 30.0 and gap.y < 90.0


func way_at(at: Vector2) -> Vector2:
	var foot := at - CHEST
	return global_position.direction_to(foot) if foot.distance_to(global_position) > 6.0 else Vector2.from_angle(randf() * TAU)


## 자국이 남아 있는 동안은 때리지 않는다.
func live() -> bool:
	return visible and _ticks > 0


func touches(at: Vector2, radius: float) -> bool:
	var gap := at - CHEST - global_position
	return Vector2(gap.x, gap.y / FLOOR).length() < RADIUS * _size + radius
