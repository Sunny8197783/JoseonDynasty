class_name ShootHabit
extends GhostHabit
## 멀찍이 서서 두 팔을 들어 핏빛 눈물을 맺고, 다 맺히면 주인공에게 날린다. 맺히는 동안 베면 흩어진다.

@export var speed := 235.0
@export var rest := 0.5


## 화면 밖에서는 쏘지 않는다.
func fits(ghost: Ghost, goal: Vector2) -> bool:
	return super(ghost, goal) and ghost.pack.camera.seen().grow(-30.0).has_point(ghost.global_position)


func begin(ghost: Ghost, goal: Vector2) -> void:
	ghost.act_way = ghost.global_position.direction_to(goal)
	ghost.look(ghost.act_way.x)
	ghost.pack.tears.gather(ghost, windup)


func act(ghost: Ghost, goal: Vector2, delta: float) -> bool:
	ghost.velocity = ghost.velocity.lerp(Vector2.ZERO, 1.0 - exp(-9.0 * delta))
	if ghost.act_clock < windup:
		ghost.play(&"ready", ghost.act_clock / windup)
	else:
		ghost.play(&"strike", 0.0)
	if ghost.act_clock > windup and ghost.act_step == 0:
		ghost.act_step = 1
		ghost.act_lean = -0.12
		ghost.pack.tears.let_go(ghost, ghost.global_position.direction_to(goal) * speed)
	return ghost.act_clock > windup + rest
