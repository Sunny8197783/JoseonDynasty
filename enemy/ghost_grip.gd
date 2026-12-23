class_name GhostGrip
extends RefCounted
## 귀신을 붙드는 힘. 부적이나 겁에 멈추고, 먹에 발이 빠져 느려지고, 바람에 끌려간다. 보스는 붙들리지 않는 대신 그동안 더 아프게 맞는다.

## 붙들리지 않는 보스가 그동안 더 아프게 맞는 배수
const SOFT := 1.25

## 겁에 질려 주저앉았는가
var cowering := false

var _boss := false
var _held := 0.0
var _soft := 0.0
var _slow := 1.0
var _slow_left := 0.0
var _drag := Vector2.ZERO


func start(boss: bool) -> void:
	_boss = boss
	cowering = false
	_held = 0.0
	_soft = 0.0
	_slow_left = 0.0
	_drag = Vector2.ZERO


## seconds 동안 꼼짝 못 하게 한다. cower면 납작 주저앉아 떤다.
func hold(seconds: float, cower := false) -> void:
	if _boss:
		_soft = maxf(_soft, seconds)
	else:
		_held = maxf(_held, seconds)
		cowering = cower


## seconds 동안 part배로 느려진다. 보스는 절반만 느려진다.
func slow(part: float, seconds: float) -> void:
	_slow = lerpf(1.0, part, 0.5) if _boss else part
	_slow_left = seconds


## 이번 장면에 초당 velocity만큼 끌려간다. 보스는 끌리지 않는다.
func drag(velocity: Vector2) -> void:
	if not _boss:
		_drag += velocity


func held() -> bool:
	return _held > 0.0


func speed() -> float:
	return _slow if _slow_left > 0.0 else 1.0


## 맞는 배수
func times() -> float:
	return SOFT if _soft > 0.0 else 1.0


## 시간이 흐른다. 이번 장면에 끌려간 만큼을 돌려준다.
func tick(delta: float) -> Vector2:
	_held -= delta
	_soft -= delta
	_slow_left -= delta
	var moved := _drag * delta
	_drag = Vector2.ZERO
	return moved
