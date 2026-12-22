class_name ChargeHabit
extends GhostHabit
## 몸을 뒤로 당겨 떨다가 곧게 돌진한다. 달려올 길을 바닥에 붉은 붓자국으로 먼저 보여 준다.

@export var dash_speed := 640.0
@export var dash_seconds := 0.46
@export var rest := 0.55
@export var dash_brake := 16.0
## 이보다 가까우면 그냥 다가간다.
@export var nearest := 110.0


func fits(ghost: Ghost, goal: Vector2) -> bool:
	return super(ghost, goal) and ghost.global_position.distance_to(goal) > nearest


func begin(ghost: Ghost, goal: Vector2) -> void:
	ghost.act_way = ghost.global_position.direction_to(goal)
	ghost.look(ghost.act_way.x)
	var mark := dash_mark(ghost, dash_speed, dash_seconds, dash_brake)
	ghost.pack.omens.path(ghost, ghost.global_position, ghost.act_way, mark.x, mark.y, windup)


func act(ghost: Ghost, _goal: Vector2, delta: float) -> bool:
	var t := ghost.act_clock
	if t < windup:
		ghost.velocity = ghost.velocity.lerp(Vector2.ZERO, 1.0 - exp(-16.0 * delta))
		ghost.act_lean = 0.24 * minf(t / windup * 1.6, 1.0)
		ghost.act_shake = 2.2 * t / windup
		ghost.play(&"ready", 0.0)
		return false
	if ghost.act_step == 0:
		ghost.act_step = 1
		ghost.act_shake = 0.0
		ghost.act_lean = 0.0
	if t < windup + dash_seconds:
		ghost.velocity = ghost.act_way * dash_speed
		ghost.play(&"strike", fposmod((t - windup) * 5.0, 1.0))
		return false
	ghost.play(&"skid", 0.0)
	ghost.velocity = ghost.velocity.lerp(Vector2.ZERO, 1.0 - exp(-dash_brake * delta))
	return t > windup + dash_seconds + rest
