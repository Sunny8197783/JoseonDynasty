class_name FencePost
extends Strike
## 울타리의 부적 한 장. 바닥에서 떠올라 세로로 서 있다가, 다가온 귀신에게 날아가 붙어 아프게 하고 붙들어 둔다. 빈자리는 새 부적으로 다시 찬다.
## 원점은 바닥에 닿는 곳이다. 그래야 귀신과 앞뒤가 맞게 겹친다.

const RISE := 0.30
const FALL := 0.35
const REFILL := 0.8
const FLY := 0.10
const HOLD := 1.6
## 떠 있는 높이와 부적의 크기
const HIGH := 50.0
const PAPER := 0.62
## 줄은 부적의 위쪽 끝을 꿰고 지난다.
const TOP := 28.0
const SHADOW := Vector2(0.20, 0.16)

## 옆 부적까지 이어지는 먹 줄
var rope := Line2D.new()

var _up := false
## 다시 떠오르기까지 남은 시간과, 떠오르기 시작한 뒤 흐른 시간
var _wait := 0.0
var _age := 0.0
var _down := INF
var _clock := randf() * TAU
var _paper := Sprite2D.new()
var _shadow := Sprite2D.new()
## 귀신에게 붙은 부적. 자리가 다시 찰 때까지 두 장이 번갈아 쓰인다.
var _slips: Array[Slip] = []
var _prey: Ghost
var _ticks := 0


## 귀신에게 날아가 붙은 한 장
class Slip:
	extends Sprite2D
	var host: Ghost
	var from := Vector2.ZERO
	var age := INF
	var aside := Vector2.ZERO
	var tilt := 0.0

	func _init() -> void:
		texture = preload("res://player/talisman.png")
		material = preload("res://awaken/burn.tres")
		top_level = true
		z_index = 1
		hide()

	func go(at: Vector2, ghost: Ghost) -> void:
		host = ghost
		from = at
		age = 0.0
		tilt = randf_range(-0.22, 0.22)
		aside = Vector2(randf_range(-30.0, 30.0), randf_range(-46.0, -8.0)) if ghost.data.boss else Vector2(0.0, 2.0)
		show()

	## 붙어 있는 동안 귀신을 따라다니고, 풀릴 때 타서 없어진다.
	func tick(delta: float) -> void:
		if not visible:
			return
		age += delta
		if host and not host.can_be_hit():
			host = null
			age = maxf(age, HOLD)
		if host:
			global_position = from.lerp(host.chest() + aside * host.size(), ease(clampf(age / FLY, 0.0, 1.0), 0.6))
		var slap := 1.0 + 0.35 * maxf(1.0 - absf(age - FLY) * 9.0, 0.0)
		scale = Vector2.ONE * PAPER * slap
		rotation = PI * 0.5 + tilt + 0.10 * sin(age * 30.0) * exp(-age * 4.0)
		self_modulate.a = 1.0 - smoothstep(HOLD - 0.25, HOLD + 0.30, age)
		if age > HOLD + 0.30:
			hide()


func _init() -> void:
	force = 0.0
	staggers = true
	_paper.texture = preload("res://player/talisman.png")
	_paper.rotation = PI * 0.5
	_shadow.texture = preload("res://player/shadow.png")
	_shadow.z_index = -1
	rope.z_index = -1      # 부적과 귀신과 주인공을 가로지르지 않게 뒤에 둔다
	add_child(_shadow)
	add_child(rope)
	add_child(_paper)
	for i in 2:
		var slip := Slip.new()
		add_child(slip)
		_slips.append(slip)
	hide()


## after초 뒤 at의 바닥에서 떠오른다.
func rise(at: Vector2, after: float) -> void:
	position = at
	_up = true
	_wait = after
	_age = 0.0
	_down = INF
	show()
	_show()


func sink() -> void:
	_down = 0.0


## 지금 귀신에게 날아갈 수 있는가
func ready_to_go() -> bool:
	return _up and _wait <= 0.0 and _age > RISE and _down == INF


## ghost에게 날아가 붙는다.
func catch(ghost: Ghost, pain: float) -> void:
	for slip in _slips:
		if not slip.visible:
			slip.go(global_position + Vector2(0, -HIGH), ghost)
			break
	damage = pain
	_prey = ghost
	volley += 1
	swing = next_swing()
	_ticks = 2
	_wait = REFILL
	_age = 0.0


func _physics_process(delta: float) -> void:
	for slip in _slips:
		slip.tick(delta)
	if not _up:
		return
	_ticks -= 1
	_clock += delta
	_wait -= delta
	if _wait <= 0.0:
		_age += delta
	if _down < INF:
		_down += delta
		if _down > FALL:
			_up = false
	_show()


func _show() -> void:
	var up := clampf(_age / RISE, 0.0, 1.0)
	up = 1.0 + 1.9 * pow(up - 1.0, 3.0) + 0.9 * pow(up - 1.0, 2.0)      # 살짝 지나쳤다가 제자리에 선다
	var gone := clampf(_down / FALL, 0.0, 1.0) if _down < INF else 0.0
	_paper.visible = _up and _wait <= 0.0
	_paper.position = Vector2(0, -HIGH * up + 5.0 * gone + 2.5 * sin(_clock * 2.6))
	_paper.scale = Vector2(PAPER * maxf(up, 0.02), PAPER * lerpf(0.55, 1.0, clampf(up, 0.0, 1.0)))
	_paper.rotation = PI * 0.5 + 0.07 * sin(_clock * 1.9)
	_paper.modulate.a = (1.0 - gone) * clampf(up * 2.0, 0.0, 1.0)
	rope.modulate.a = 1.0 - gone if _up else 0.0
	_shadow.visible = _paper.visible
	_shadow.scale = SHADOW * maxf(up, 0.02)
	_shadow.modulate.a = 0.8 * _paper.modulate.a


func live() -> bool:
	return _ticks > 0


func way_at(at: Vector2) -> Vector2:
	return global_position.direction_to(at)


func touches(at: Vector2, _radius: float) -> bool:
	return _prey != null and at.distance_squared_to(_prey.chest()) < 4.0
