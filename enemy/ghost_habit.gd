class_name GhostHabit
extends Resource
## 귀신이 다가오는 것 말고 하는 짓(돌진, 눈물 쏘기, 내려치기). 여러 귀신이 함께 쓰므로 귀신마다 다른 값은 Ghost에 둔다.

## 하고 나서 다시 할 때까지의 시간(초)
@export var every := 4.0
## 주인공이 이 거리 안에 있어야 한다.
@export var reach := 330.0
## 주인공에게서 떨어져 있으려는 거리. 0이면 바싹 다가온다.
@export var keep := 0.0
## 하기 전에 미리 보여 주는 시간
@export var windup := 0.6
## 성난 뒤(Ghost.angry)에는 every에 이것을 곱한다.
@export var fury := 1.0


## 귀신이 나타났다. 지니고 다닐 것이 있으면 여기서 단다(Ghost.kit).
func arrive(_ghost: Ghost) -> void:
	pass


## 지금 시작할 만한가
func fits(ghost: Ghost, goal: Vector2) -> bool:
	return ghost.global_position.distance_to(goal) < reach


func begin(_ghost: Ghost, _goal: Vector2) -> void:
	pass


## 하는 동안 매 순간 불린다. 다 했으면 true
func act(_ghost: Ghost, _goal: Vector2, _delta: float) -> bool:
	return true


## 머리끝까지 화면에 들어왔는가. 큰 보스는 이때부터 무엇을 해야 누가 하는지 보인다.
static func shown(ghost: Ghost) -> bool:
	var seen := ghost.pack.camera.seen().grow(-70.0)
	var tall := ghost.data.foot.y * ghost.data.picture_scale
	return seen.grow_side(SIDE_TOP, -tall).has_point(ghost.global_position)


## 돌진이 실제로 닿는 자리(길이, 너비). 멈추며 미끄러지는 만큼과 두 몸의 크기까지 넣어, 붉은 자국 밖에서는 맞지 않게 한다.
static func dash_mark(ghost: Ghost, speed: float, seconds: float, brake: float) -> Vector2:
	var touch := ghost.data.radius + Player.RADIUS
	return Vector2(speed * seconds + speed / brake + touch, touch * 2.0)
