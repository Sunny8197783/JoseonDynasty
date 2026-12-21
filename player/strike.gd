class_name Strike
extends Sprite2D
## 날아가며 귀신을 베는 것(검기, 부적)의 공통 부분

var damage := 9.0
var aim := Vector2.LEFT
## 몇 번째 공격인가. 같은 공격에 두 번 맞지 않게 한다.
var volley := 0


## 반지름 radius인 몸이 지금 이 공격에 닿았는가
func touches(_at: Vector2, _radius: float) -> bool:
	return false
