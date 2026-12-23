class_name Sprout
extends Strike
## 땅에서 솟아 귀신을 치고 가라앉는 것(산봉우리, 뿌리, 파도). 원점은 땅에 닿는 곳이다.

const RISE := 0.12
const SINK := 0.24
const FLOOR := 0.62
const CHEST := Vector2(0, -36)

## 솟은 채 머무는 시간, 보통 크기일 때 치는 반지름, 그림을 줄이는 비율, 떠 있는 동안 나아가는 빠르기(초당 픽셀)
var stay := 0.32
var reach := 60.0
var shown := 0.5
var drift := Vector2.ZERO
## 이 사람이나 붉은 예고를 가리는 동안에는 옅어진다.
var hero: Node2D
var omens: Omens

var _age := INF
var _size := 1.0


func _init(picture: Texture2D) -> void:
	texture = picture
	centered = false
	offset = Vector2(-picture.get_width() * 0.5, -picture.get_height() * 0.95)
	hide()


func rise(at: Vector2, size: float, after := 0.0) -> void:
	position = at
	volley += 1
	_age = -after
	_size = size
	_show()
	show()


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	if _age > 0.0:
		position += drift * delta
	if _age > RISE + stay + SINK:
		hide()
		return
	_show()


func _show() -> void:
	var up := ease(clampf(_age / RISE, 0.0, 1.0), 0.35)
	var down := clampf((_age - RISE - stay) / SINK, 0.0, 1.0)
	scale = Vector2(1.0, maxf(up * (1.0 - down * down), 0.001)) * shown * _size
	modulate.a = (1.0 - ease(down, 2.0)) * (0.30 if _hides() else 1.0)
	visible = visible or _age < 0.0


func _hides() -> bool:
	var size := texture.get_size() * scale
	if size.y < 24.0:      # 막 솟거나 거의 가라앉아 가릴 것이 없다
		return false
	var mine := Rect2(position - Vector2(size.x * 0.5, size.y), size)
	if hero and mine.grow(-6.0).intersects(Rect2(hero.global_position - Vector2(26, 92), Vector2(52, 96))):
		return true
	if omens:
		for omen in omens.live:
			var far := omen.size.x if omen.way == Vector2.ZERO else 40.0
			if mine.grow(far).has_point(omen.at) or (omen.way != Vector2.ZERO and mine.grow(40.0).has_point(omen.at + omen.way * omen.size.x * 0.5)):
				return true
	return false


func live() -> bool:
	return visible and _age > RISE * 0.3 and _age < RISE + stay


func way_at(at: Vector2) -> Vector2:
	if drift != Vector2.ZERO:
		return drift.normalized()
	return position.direction_to(at - CHEST) if at - CHEST != position else Vector2.UP


func touches(at: Vector2, radius: float) -> bool:
	var gap := at - CHEST - position
	return Vector2(gap.x, gap.y / FLOOR).length() < reach * _size + radius
