class_name SevenStars
extends Strike
## 칠성검의 검기를 뒤따르는 노란 별 일곱. 북두칠성 모양으로 날다가 멈추고, 하나씩 차례로 귀신에게 떨어져 박힌다.
## 별은 하나씩만 떨어지므로 공격은 하나로 일곱을 모두 친다(별마다 volley가 새로워진다).

## 별 하나가 박혔다.
signal landed(order: int)

const MANY := 7
## 국자의 머리(먼저 떨어진다)에서 자루 끝까지. 오른쪽으로 날 때의 모양이고, 왼쪽으로 날면 뒤집는다.
const SHAPE: Array[Vector2] = [Vector2(1.10, -0.46), Vector2(1.00, 0.16), Vector2(0.40, 0.34), Vector2(0.20, -0.16), Vector2(-0.34, -0.12), Vector2(-0.74, 0.04), Vector2(-1.10, 0.48)]
const WIDE := 108.0
## 검기를 이만큼(초) 따라가다 멈추고, 별이 하나씩 떨어지는 간격과 떨어지는 데 걸리는 시간
const FOLLOW := 0.30
const EACH := 0.075
const FALL := 0.18
const STUCK := 0.40
const BEHIND := 34.0
## 떨어지기 전에 이만큼 솟는다.
const RISE := 130.0
const LIVE_TICKS := 2
## 꼬리의 마디 수
const TAIL := 9
const DOT := preload("res://awaken/star.png")
## 먹 테까지의 반지름
const HALF := 11.0
const INK := Color(0.07, 0.06, 0.075)
## 튀는 먹의 길이. 고르지 않다.
const UNEVEN: Array[float] = [1.0, 0.72, 1.12, 0.84, 1.2, 0.68, 0.94, 1.08, 0.78]

## (자리)를 넣으면 다음 별이 박힐 귀신을 돌려주는 함수. 없으면 null
var seek := Callable()
## 별 하나가 닿는 넓이
var reach := 68.0

var _age := INF
var _ticks := 0
var _center := Vector2.ZERO
var _drift := Vector2.ZERO
var _side := 1.0
var _wave: SwordWave
var _wave_volley := 0
var _spot := Vector2.ZERO
var _from := PackedVector2Array()
var _to := PackedVector2Array()
var _prey: Array[Ghost] = []


func _init() -> void:
	top_level = true
	z_index = 2
	staggers = false      # 박힌 귀신이 밀려나지 않아 뒤따르는 검기에 마저 베인다
	_from.resize(MANY)
	_to.resize(MANY)
	_prey.resize(MANY)
	hide()


func follow(wave: SwordWave) -> void:
	_wave = wave
	_wave_volley = wave.volley
	_age = 0.0
	_ticks = 0
	_side = 1.0 if wave.aim.x >= 0.0 else -1.0
	_center = wave.global_position
	_drift = Vector2.ZERO
	_prey.fill(null)
	show()


func resting() -> bool:
	return not visible


func _physics_process(delta: float) -> void:
	if not visible:
		return
	var before := _age
	_age += delta
	_ticks -= 1
	if _age < FOLLOW and _wave.visible and _wave.volley == _wave_volley:
		var goal := _wave.global_position - _wave.aim * BEHIND
		_drift = (goal - _center) / delta
		_center = goal
	else:
		_drift *= exp(-11.0 * delta)
		_center += _drift * delta
	for i in MANY:
		var drop := FOLLOW + 0.04 + i * EACH
		if before < drop and _age >= drop:
			_let_go(i)
		if _age >= drop and _prey[i]:
			_track(i)
			if before < drop + FALL and _age >= drop + FALL:
				_land(i)
	queue_redraw()
	if _age > FOLLOW + 0.04 + MANY * EACH + FALL + STUCK:
		hide()


func _let_go(i: int) -> void:
	_from[i] = _place(i)
	_prey[i] = seek.call(_from[i])
	if _prey[i]:
		_to[i] = _prey[i].chest()


## 떨어지는 동안 귀신을 따라간다. 쓰러져 다른 자리에서 새로 나온 귀신은 따라가지 않는다.
func _track(i: int) -> void:
	var at := _prey[i].chest()
	if _prey[i].can_be_hit() and at.distance_to(_to[i]) < 60.0:
		_to[i] = at


func _land(i: int) -> void:
	_spot = _to[i]
	_ticks = LIVE_TICKS
	volley += 1
	landed.emit(i)


func live() -> bool:
	return visible and _ticks > 0


func way_at(at: Vector2) -> Vector2:
	return _spot.direction_to(at) if at.distance_to(_spot) > 4.0 else Vector2.DOWN


func touches(at: Vector2, _radius: float) -> bool:
	return at.distance_squared_to(_spot) < reach * reach


## 국자 모양 속 i째 별의 자리. 검에서 나올 때는 한데 모여 있다가 벌어진다.
func _place(i: int) -> Vector2:
	var open := ease(clampf(_age / 0.20, 0.0, 1.0), 0.45)
	return _center + SHAPE[i] * Vector2(_side, 1.0) * WIDE * lerpf(0.25, 1.0, open)


func _draw() -> void:
	var there := smoothstep(0.06, 0.18, _age)      # 주인공 곁을 벗어난 뒤에 짙어진다
	var next := floori((_age - FOLLOW - 0.04) / EACH) + 1      # 아직 떨어지지 않은 첫 별
	for i in range(maxi(next, 0) + 1, MANY):
		_join(_place(i - 1), _place(i), there)
	for i in MANY:
		var since := _age - (FOLLOW + 0.04 + i * EACH)
		if since < 0.0:
			_dot(_place(i), HALF, i, there)
		elif not _prey[i]:
			_dot(_from[i], HALF, i, 1.0 - smoothstep(0.0, 0.3, since))      # 박힐 귀신이 없으면 스러진다
		elif since < FALL:
			_falling(i, since / FALL)
		elif since < FALL + STUCK:
			_stuck(i, since - FALL)


## 두 별을 잇는 가는 먹선. 별에 닿지 않게 두 끝을 비운다.
func _join(from: Vector2, to: Vector2, there: float) -> void:
	var a := from.lerp(to, 0.20)
	var b := from.lerp(to, 0.80)
	draw_line(a, a.lerp(b, 0.62), Color(INK, 0.9 * there), 4.2, true)
	draw_line(a.lerp(b, 0.5), b, Color(INK, 0.8 * there), 2.8, true)


func _on_way(i: int, t: float) -> Vector2:
	var top := _from[i].lerp(_to[i], 0.45)
	top.y = minf(_from[i].y, _to[i].y) - RISE
	return _from[i].lerp(top, t).lerp(top.lerp(_to[i], t), t)


## 짧은 먹 꼬리를 끌며 떨어진다.
func _falling(i: int, part: float) -> void:
	var t := pow(part, 1.5)
	var from := _on_way(i, t)
	var long := minf(t, 0.42)
	for k in TAIL:      # 휘어진 길을 따라 마디마다 가늘어져, 막 떨어지기 시작할 때도 끝이 뾰족하다
		var to := _on_way(i, t - long * (k + 1) / TAIL)
		draw_line(from, to, Color(INK, 0.9), lerpf(9.5, 0.8, float(k + 1) / TAIL), true)
		from = to
	_dot(_on_way(i, t), HALF * 1.12, i, 1.0)


## 박힌 자리에서 먹이 사방으로 튀고, 별은 잠깐 박혀 있다가 스러진다.
func _stuck(i: int, since: float) -> void:
	var burst := clampf(since / 0.16, 0.0, 1.0)
	if burst < 1.0:
		for k in 8:
			var way := Vector2.from_angle(TAU * (k + 0.3 * i) / 8.0)
			var far := lerpf(8.0, 54.0 * UNEVEN[(k + i) % UNEVEN.size()], ease(burst, 0.4))
			draw_line(_to[i] + way * lerpf(7.0, far, burst), _to[i] + way * far, Color(INK, 1.0 - burst * 0.5), lerpf(5.0, 1.5, burst), true)
	_dot(_to[i] + Vector2(3.0 * (i - 3), 5.0 * (i % 3 - 1)), HALF * lerpf(1.35, 1.0, burst), i, 1.0 - smoothstep(STUCK * 0.55, STUCK, since))


## 먹 테를 두른 노란 붓점. 별마다 조금씩 돌려 같은 도장처럼 보이지 않게 한다.
func _dot(at: Vector2, size: float, turn: int, there: float) -> void:
	draw_set_transform(at, turn * 0.9)
	draw_texture_rect(DOT, Rect2(Vector2.ONE * -size, Vector2.ONE * size * 2.0), false, Color(1, 1, 1, there))
	draw_set_transform(Vector2.ZERO)
