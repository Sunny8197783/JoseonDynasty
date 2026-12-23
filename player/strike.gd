class_name Strike
extends Sprite2D
## 날아가며 귀신을 베는 것(검기, 부적)의 공통 부분

static var _swings := 0

## 어느 무기에서 나왔는가. 무기의 이름은 그 무기를 익히는 카드의 id와 같다.
var weapon: StringName
var damage := 9.0
var aim := Vector2.LEFT
## 몇 번째 공격인가. 같은 공격에 두 번 맞지 않게 한다.
var volley := 0
## 밀어내는 힘
var force := 1.0
## 몇 번째로 쓴 것인가. 같은 무기의 같은 번호는 한 번에 나간 공격이다. 한 번에 몇을 맞혔는지 셀 때 쓴다.
var swing := 0
## 끄면 맞아도 뒤로 비틀거리지 않는다(고인 먹물처럼 거듭 닿는 것).
var staggers := true
## 켜면 맞을 때 화면이 멈칫하거나 소리가 나지 않는다.
var quiet := false


## 한 번 쓸 때마다 붙이는 새 번호
static func next_swing() -> int:
	_swings += 1
	return _swings


## last번째 공격에 맞았던 귀신이 지금 또 맞을 수 있는가
func fresh(last: int) -> bool:
	return last != volley


## at에 있는 귀신이 밀려나는 쪽
func way_at(_at: Vector2) -> Vector2:
	return aim


## 지금 때리는 중인가. 아니면 귀신마다 살피지 않고 건너뛴다.
func live() -> bool:
	return visible


## 반지름 radius인 몸이 지금 이 공격에 닿았는가
func touches(_at: Vector2, _radius: float) -> bool:
	return false
