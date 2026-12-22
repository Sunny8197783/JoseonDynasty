class_name Strike
extends Sprite2D
## 날아가며 귀신을 베는 것(검기, 부적)의 공통 부분

var damage := 9.0
var aim := Vector2.LEFT
## 몇 번째 공격인가. 같은 공격에 두 번 맞지 않게 한다.
var volley := 0
## 밀어내는 힘
var force := 1.0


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
