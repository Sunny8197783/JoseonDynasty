class_name BurningTalisman
extends Strike
## 귀신 가슴에 붙어 타들어 가다가 먹 불꽃으로 터지는 부적 한 장. 붙어 있던 귀신이 먼저 쓰러지면 그 자리에서 바로 터진다.

const BURN := 0.8
## 귀신이 쓰러진 뒤에는 이만큼만 더 타고 터진다.
const LAST := 0.10
const FLARE := 0.42
const RADIUS := 82.0
const PAPER := 0.60
## 터질 때까지 타 없어지는 몫과, 부적 높이의 절반(픽셀)
const GONE := 0.46
const HALF := 32.0
## 불꽃 그림에서 반지름 RADIUS가 놓이는 곳(픽셀)
const FLARE_AT := 140.0
const FLAMES: Array[Texture2D] = [preload("res://awaken/ink_flame_1.png"), preload("res://awaken/ink_flame_2.png")]

var host: Ghost
## 터지는 크기의 배수
var size := 1.0
## 붉은 자국이 떠 있으면 켠다. 터진 불꽃이 절반의 시간에 흩어져 자국을 오래 가리지 않는다.
var brief := false

## 이 한 장이 타는 시간과 남은 시간
var _long := BURN
var _left := 0.0
var _age := INF
var _tilt := 0.0
var _aside := Vector2.ZERO
var _paper := Sprite2D.new()
var _flame := Sprite2D.new()


func _init() -> void:
	top_level = true
	z_index = 1      # 귀신보다 위, 주인공보다 아래
	force = 0.55
	_paper.texture = preload("res://player/talisman.png")
	_paper.material = preload("res://awaken/burn.tres")
	_flame.material = preload("res://awaken/flare.tres")
	_flame.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS      # 작게 줄여 그려도 자글거리지 않게
	add_child(_flame)
	add_child(_paper)
	hide()


## 붙어서 타는 중인가
func stuck() -> bool:
	return _left > 0.0


func idle() -> bool:
	return not visible


## ghost의 가슴에 붙는다. 보스에게는 여러 장이 조금씩 비켜 붙는다.
func stick(ghost: Ghost, big: float) -> void:
	host = ghost
	size = big
	_long = BURN * randf_range(0.76, 1.24)      # 한꺼번에 붙은 것도 하나씩 차례로 터진다
	_left = _long
	_age = INF
	_tilt = randf_range(-0.20, 0.20)
	_aside = Vector2(randf_range(-28.0, 28.0), randf_range(-46.0, -10.0)) if ghost.data.boss else Vector2(randf_range(-4.0, 4.0), 2.0)
	_flame.texture = FLAMES[randi() % FLAMES.size()]
	_flame.flip_h = randf() < 0.5
	_paper.show()
	show()
	_follow()
	_show_paper()


func _physics_process(delta: float) -> void:
	if not visible:
		return
	if stuck():
		if host and not host.can_be_hit():
			host = null
			_left = minf(_left, LAST)
		_follow()
		_left -= delta
		if _left > 0.0:
			_show_paper()
		else:
			_burst()
		return
	_age += delta
	if _age > FLARE:
		hide()
		return
	_show_flare()


func _follow() -> void:
	if host:
		global_position = host.chest() + _aside * host.size()


## 타는 부적 뒤에서 작은 먹 불꽃이 너울거리며 자란다.
func _show_paper() -> void:
	var burnt := 1.0 - clampf(_left / _long, 0.0, 1.0)
	var slap := 1.0 + 0.5 * maxf(1.0 - burnt * 9.0, 0.0)      # 붙는 순간 철썩 커졌다 제 크기로
	_paper.scale = Vector2.ONE * PAPER * slap
	_paper.rotation = PI * 0.5 + _tilt + 0.05 * sin(_left * 40.0) * burnt
	var gone := smoothstep(0.08, 1.0, burnt) * GONE
	_paper.self_modulate.a = 1.0 - gone
	_flame.scale = Vector2(0.9 + 0.12 * sin(_left * 47.0), 1.0 + 0.16 * sin(_left * 61.0)) * lerpf(0.08, 0.26, smoothstep(0.35, 1.0, burnt))
	_flame.position = Vector2(0, -HALF * gone).rotated(_tilt)      # 불꽃은 아직 남은 종이 뒤에서 너울거린다
	_flame.rotation = 0.10 * sin(_left * 33.0)
	_flame.self_modulate.a = 1.0


func _burst() -> void:
	_left = 0.0
	_age = 0.0
	host = null
	volley += 1
	swing = next_swing()
	_paper.hide()
	_flame.position = Vector2.ZERO
	_flame.rotation = randf_range(-0.25, 0.25)
	_show_flare()


func _show_flare() -> void:
	var open := lerpf(0.72, 1.0, ease(clampf(_age / 0.10, 0.0, 1.0), 0.35)) + 0.12 * _age / FLARE
	_flame.scale = Vector2.ONE * RADIUS * size / FLARE_AT * open
	_flame.self_modulate.a = 1.0 - smoothstep(0.05 if brief else 0.10, FLARE * (0.5 if brief else 1.0), _age)


func live() -> bool:
	return visible and _age < 0.05


func way_at(at: Vector2) -> Vector2:
	return global_position.direction_to(at) if at.distance_squared_to(global_position) > 4.0 else Vector2.UP


func touches(at: Vector2, radius: float) -> bool:
	var far := RADIUS * size + radius * 0.5
	return at.distance_squared_to(global_position) < far * far
