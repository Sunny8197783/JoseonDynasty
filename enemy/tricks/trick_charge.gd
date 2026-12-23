class_name TrickCharge
extends BossTrick
## 돌진: 웅크렸다가 곧게 내달린다. 붉은 길 안에서 달리는 몸에 닿으면 맞는다. 길은 다 달릴 때까지 남아 있다.

@export var speed := 760.0
@export var seconds := 0.70
@export var brake := 14.0

## 다 달린 뒤 미끄러지며 아직 닿으면 아픈 시간
const SKID := 0.12


func begin(ghost: Ghost, _goal: Vector2) -> void:
	var mark := GhostHabit.dash_mark(ghost, speed, seconds, brake)
	ghost.pack.omens.path(ghost, ghost.global_position, ghost.act_way, mark.x, mark.y, windup)


func act(ghost: Ghost, goal: Vector2, delta: float) -> bool:
	var t := ghost.act_clock
	if t < windup:
		ghost.velocity = Vector2.ZERO
		ghost.play(&"crouch", 0.0)
		ghost.act_lean = 0.08 * t / windup
		ghost.act_shake = 3.0 * t / windup
	elif t < windup + seconds:
		ghost.play(&"run", fposmod((t - windup) * 5.5, 1.0))
		ghost.act_shake = 0.0
		ghost.act_lean = -0.06
		ghost.velocity = ghost.act_way * speed
		_trample(ghost, goal)
		if t > windup + ghost.act_step * 0.12:      # 달리는 동안 먼지가 줄지어 인다
			ghost.pack.omens.ground.burst(SkillInk.Kind.DUST, ghost.global_position + Vector2(0, -12), Vector2(260, 130), 0.0, 0.5)
			if ghost.act_step % 2 == 0:
				ghost.pack.quaked.emit(0.4)
			ghost.act_step += 1
	else:
		ghost.play(&"skid", 0.0)
		if t < windup + seconds + SKID:
			_trample(ghost, goal)
		ghost.act_lean = 0.0
		ghost.velocity = ghost.velocity.lerp(Vector2.ZERO, 1.0 - exp(-brake * delta))
	return t > windup + seconds + rest


## 길이 사라지지 않게 붙들어 두고, 그 안에서 몸에 닿았는지 본다.
func _trample(ghost: Ghost, goal: Vector2) -> void:
	for mark in ghost.pack.omens.live:
		if mark.owner == ghost:
			mark.age = minf(mark.age, mark.seconds)
			if mark.holds(goal) and ghost.global_position.distance_to(goal) < ghost.data.radius + Player.RADIUS:
				ghost.pack.player.touched(ghost.global_position)
			return
