class_name TrickSweep
extends BossTrick
## 휩쓸기: 한 팔을 크게 휘둘러 앞을 할퀸다.

## 할퀸 자국 그림의 가로에 대한 세로
const CLAW_TALL := 0.94

@export var radius := 185.0
@export var ahead := 125.0


func begin(ghost: Ghost, _goal: Vector2) -> void:
	ghost.act_spot = inside(ghost, ghost.global_position + ghost.act_way * ahead)
	ghost.pack.omens.circle(ghost, ghost.act_spot, radius, windup)


func act(ghost: Ghost, goal: Vector2, _delta: float) -> bool:
	var t := ghost.act_clock
	ghost.velocity = Vector2.ZERO
	if t < windup:
		ghost.play(&"sweep_ready", 0.0)
		ghost.act_shake = 2.0 * t / windup
		return false
	ghost.play(&"sweep", (t - windup) / 0.12)
	if ghost.act_step == 0:
		ghost.act_step = 1
		ghost.act_shake = 0.0
		_swipe(ghost, goal)
	if t > windup + rest * 0.6:
		ghost.play(&"rise", 0.0)
	return t > windup + rest


func _swipe(ghost: Ghost, goal: Vector2) -> void:
	var omens := ghost.pack.omens
	omens.clear(ghost)
	# 할퀸 그림은 왼쪽을 볼 때의 것이라, 오른쪽을 보면 뒤집는다.
	var side := -1.0 if ghost.act_way.x > 0.0 else 1.0
	var turn := Vector2(absf(ghost.act_way.x), -ghost.act_way.y * side).angle()
	omens.air.burst(SkillInk.Kind.CLAW, ghost.act_spot + Vector2(0, -30), Vector2(side, CLAW_TALL) * radius * 2.3, turn, 0.45)
	ghost.pack.quaked.emit(0.42)
	if Omens.within(goal, ghost.act_spot, radius):
		ghost.pack.player.touched(ghost.global_position)
