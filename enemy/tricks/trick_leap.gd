class_name TrickLeap
extends BossTrick
## 뛰어 찍기: 웅크렸다가 높이 뛰어올라 붉은 동그라미 위로 떨어진다. times가 여럿이면 쫓아가며 이어서 찍는다.

@export var radius := 150.0
@export var reach := 560.0
@export var high := 230.0
## 떠 있는 시간
@export var seconds := 0.6
@export var times := 1
## 둘째부터 웅크리는 시간
@export var again := 0.45


func begin(ghost: Ghost, goal: Vector2) -> void:
	_aim(ghost, goal, windup)


## act_step은 두 번에 한 번 뛰어오른다(짝수면 웅크림, 홀수면 떠 있음).
func act(ghost: Ghost, goal: Vector2, _delta: float) -> bool:
	var t := ghost.act_clock
	if ghost.act_step >= times * 2:
		ghost.velocity = Vector2.ZERO
		ghost.play(&"slam" if t < rest * 0.75 else &"rise", 1.0)
		return t > rest
	if ghost.act_step % 2 == 0:
		var ready := windup if ghost.act_step == 0 else again
		ghost.velocity = Vector2.ZERO
		ghost.play(&"crouch" if ghost.act_step == 0 or t > 0.14 else &"slam", 1.0)
		ghost.act_shake = 2.5 * t / ready
		if t >= ready:
			_spring(ghost)
		return false
	ghost.play(&"leap", t / seconds)
	ghost.act_lift = high * 4.0 * t / seconds * (1.0 - t / seconds)
	if t >= seconds:
		_come_down(ghost, goal)
	return false


func _aim(ghost: Ghost, goal: Vector2, ready: float) -> void:
	var gap := goal - ghost.global_position
	ghost.look(gap.x)
	ghost.act_spot = inside(ghost, ghost.global_position + gap.limit_length(reach))
	ghost.pack.omens.circle(ghost, ghost.act_spot, radius, ready + seconds)


func _spring(ghost: Ghost) -> void:
	ghost.act_step += 1
	ghost.act_clock = 0.0
	ghost.act_shake = 0.0
	ghost.velocity = (ghost.act_spot - ghost.global_position) / seconds
	ghost.pack.omens.ground.burst(SkillInk.Kind.DUST, ghost.global_position + Vector2(0, -16), Vector2(320, 160), 0.0, 0.5)
	ghost.pack.quaked.emit(0.4)


func _come_down(ghost: Ghost, goal: Vector2) -> void:
	ghost.act_step += 1
	ghost.act_clock = 0.0
	ghost.act_lift = 0.0
	ghost.velocity = Vector2.ZERO
	ghost.global_position = ghost.act_spot
	land(ghost, goal, radius)
	if ghost.act_step < times * 2:
		_aim(ghost, goal, again)
