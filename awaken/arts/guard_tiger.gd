class_name GuardTiger
extends Strike
## 산신 호랑이의 몸. 주인공 뒤를 어슬렁 따라다니다가 곁에 앉고, 귀신에게 몸을 날려 덮친 뒤 돌아온다. 그림은 왼쪽을 본다.

## 덮쳐서 땅에 내려앉은 순간
signal landed(at: Vector2)

enum State { FOLLOW, SIT, CROUCH, LEAP, LAND, BACK }

const WALK: Array[Texture2D] = [preload("res://awaken/guard_1.png"), preload("res://awaken/guard_2.png"), preload("res://awaken/guard_3.png"), preload("res://awaken/guard_4.png")]
const SITTING := preload("res://awaken/guard_sit.png")
const RISING := preload("res://awaken/guard_leap_1.png")
const DIVING := preload("res://awaken/guard_leap_2.png")
const SHADOW := preload("res://player/shadow.png")
## 여느 호랑이의 0.6배. 그림은 크게 그려 두었다.
const SCALE := 0.41
const SOLE := 6.0
const CHEST := Vector2(0, -36)
## 걸음 한 장마다 나아가는 거리, 어슬렁거리는 빠르기와 뒤처졌을 때의 빠르기
const STRIDE := 25.0
const STROLL := 130.0
const CHASE := 620.0
const REST := 0.5
const ROUND := 108.0
const CROUCH_SECONDS := 0.15
const LAND_SECONDS := 0.20
const LEAP_SPEED := 820.0
const LEAP_HIGH := 74.0
## 보스를 덮치고 물러나 다시 노리는 거리
const RECOIL := 165.0
const LIVE_TICKS := 4

## 있어야 할 자리(주인공의 등 뒤)와, 앉아서 바라볼 쪽
var home := Vector2.ZERO
var watch := Vector2.LEFT
## 주인공의 자리. 제자리로 돌아갈 때 이 둘레를 돌아서 간다.
var master := Vector2.ZERO
var reach := 78.0
var clear := 1.0

var _state := State.SIT
var _since := 0.0
var _still := 0.0
var _walked := 0.0
var _side := -1.0
var _from := Vector2.ZERO
var _goal := Vector2.ZERO
var _long := 0.3
var _up := 0.0
var _ticks := 0


func _init() -> void:
	force = 1.3


func free_now() -> bool:
	return _state in [State.FOLLOW, State.SIT]


## goal에 내려앉게 몸을 날린다.
func pounce(goal: Vector2) -> void:
	_goal = goal
	_enter(State.CROUCH)
	_face(goal.x - global_position.x)


## 덮친 뒤 한 번 물러나 다시 노린다.
func recoil(way: Vector2) -> void:
	_goal = global_position + Vector2(way.x, way.y * 0.6) * RECOIL
	_from = global_position
	_long = 0.26
	_enter(State.BACK)


func landed_now() -> bool:
	return _state == State.LAND and _since > LAND_SECONDS


## 꼬리와 발을 뺀 몸통이 차지하는 곳
func box() -> Rect2:
	return Rect2(global_position + Vector2(-54.0, -70.0 - _up), Vector2(108.0, 62.0))


func _enter(state: State) -> void:
	_state = state
	_since = 0.0


func _face(x: float) -> void:
	if absf(x) > 4.0:
		_side = signf(x)


func _physics_process(delta: float) -> void:
	_since += delta
	_ticks -= 1
	modulate.a = move_toward(modulate.a, clear, delta * 5.0)
	match _state:
		State.FOLLOW, State.SIT:
			_stroll(delta)
		State.CROUCH:
			if _since > CROUCH_SECONDS:
				_from = global_position
				_long = clampf(_from.distance_to(_goal) / LEAP_SPEED, 0.2, 0.42)
				_enter(State.LEAP)
		State.LEAP, State.BACK:
			var t := clampf(_since / _long, 0.0, 1.0)
			global_position = _from.lerp(_goal, t)
			_up = sin(t * PI) * (LEAP_HIGH if _state == State.LEAP else 30.0)
			if t >= 1.0:
				_up = 0.0
				if _state == State.LEAP:
					_ticks = LIVE_TICKS
					_enter(State.LAND)
					landed.emit(global_position)
				else:
					_enter(State.FOLLOW)
		State.LAND:
			if _since > LAND_SECONDS + 0.05:
				_enter(State.FOLLOW)
	queue_redraw()


## 뒤처지면 달리고, 가까우면 걷고, 다 왔으면 앉는다.
func _stroll(delta: float) -> void:
	var gap := home - global_position
	var far := gap.length()
	if far > 900.0:
		global_position = home
	if _state == State.SIT and far < 70.0:
		_face(watch.x)
		return
	if far < 14.0:
		_still += delta
		_face(watch.x)
		if _still > REST:
			_enter(State.SIT)
		return
	_still = 0.0
	if _state == State.SIT:
		_enter(State.FOLLOW)
	var speed := clampf(far * 3.2, STROLL, CHASE)
	var moved := minf(speed * delta, far)
	global_position += _around(gap / far) * moved
	_walked += moved
	_face(gap.x)


## 주인공을 가로지르지 않고 돌아가는 쪽
func _around(way: Vector2) -> Vector2:
	var off := global_position - master
	var near := clampf((ROUND - off.length()) / 45.0, 0.0, 1.0)
	if near <= 0.0 or off.dot(way) > 0.0:
		return way
	var beside := off.orthogonal().normalized()
	return way.lerp(beside * (1.0 if beside.dot(way) + beside.y * -0.3 > 0.0 else -1.0) + off.normalized() * 0.4, near).normalized()


func live() -> bool:
	return _ticks > 0


func way_at(at: Vector2) -> Vector2:
	return _from.direction_to(at - CHEST)


func touches(at: Vector2, radius: float) -> bool:
	var gap := at - CHEST - global_position
	return Vector2(gap.x, gap.y / 0.7).length() < reach + radius


func _draw() -> void:
	var picture := SITTING if _state == State.SIT else WALK[int(_walked / STRIDE) % 4]
	var shape := Vector2.ONE
	var turn := 0.0
	match _state:
		State.SIT:
			shape.y = 1.0 + 0.012 * sin(_since * 3.0)      # 숨을 쉰다
		State.CROUCH:
			var low := smoothstep(0.0, 1.0, _since / CROUCH_SECONDS)
			picture = WALK[2]
			shape = Vector2(1.0 + 0.10 * low, 1.0 - 0.18 * low)
		State.LEAP:
			var t := _since / _long
			picture = RISING if t < 0.45 else DIVING
			turn = lerpf(0.22, -0.20, smoothstep(0.0, 1.0, t))
			shape = Vector2(1.10, 0.95)
		State.LAND:
			var hit := exp(-_since * 14.0)
			picture = DIVING if _since < 0.09 else WALK[1]
			shape = Vector2(1.0 + 0.10 * hit, 1.0 - 0.16 * hit)
	var flat := 1.0 - _up / 150.0
	draw_texture_rect(SHADOW, Rect2(-72.0 * flat, -11.0 * flat, 144.0 * flat, 26.0 * flat), false, Color(1, 1, 1, 0.8 * flat))
	draw_set_transform(Vector2(0, -_up), turn * -_side, Vector2(-_side, 1.0) * shape * SCALE)
	draw_texture(picture, Vector2(-picture.get_width() * 0.5, -picture.get_height() + SOLE))
	draw_set_transform(Vector2.ZERO)
