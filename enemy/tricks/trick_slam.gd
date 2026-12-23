class_name TrickSlam
extends BossTrick
## 내려치기: 두 주먹을 치켜들었다가 앞바닥을 내려친다.

@export var radius := 165.0
@export var reach := 205.0


func begin(ghost: Ghost, goal: Vector2) -> void:
	var gap := goal - ghost.global_position
	ghost.act_spot = inside(ghost, ghost.global_position + gap.limit_length(reach))
	ghost.pack.omens.circle(ghost, ghost.act_spot, radius, windup)


func act(ghost: Ghost, goal: Vector2, _delta: float) -> bool:
	var t := ghost.act_clock
	ghost.velocity = Vector2.ZERO
	if t < windup:
		ghost.play(&"slam_ready", t / windup * 1.6)
		ghost.act_shake = 2.0 * t / windup
		return false
	ghost.play(&"slam", (t - windup) / 0.12)
	if ghost.act_step == 0:
		ghost.act_step = 1
		ghost.act_shake = 0.0
		land(ghost, goal, radius)
	if t > windup + rest * 0.6:
		ghost.play(&"rise", 0.0)
	return t > windup + rest
