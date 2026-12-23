class_name BossTrick
extends Resource
## 보스가 하는 짓 하나. 먼저 붉은 자국으로 알리고(windup), 때리고, 숨을 고른다(rest). 보스마다 다른 값은 Ghost의 act_*에 둔다.
## 붉은 자국 밖에서는 절대 맞지 않는다. 알리는 시간은 0.25초 + (빠져나갈 거리 + 15) / 270초보다 길게 잡는다.

@export var windup := 1.05
@export var rest := 0.75


## 시작한다. 겨눈 자리에 붉은 자국을 깐다.
func begin(_ghost: Ghost, _goal: Vector2) -> void:
	pass


## 하는 동안 매 순간 불린다. 다 했으면 true
func act(_ghost: Ghost, _goal: Vector2, _delta: float) -> bool:
	return true


## 발이 닿을 수 있는 곳 안의 자리로 옮긴다.
static func inside(ghost: Ghost, at: Vector2) -> Vector2:
	var hall := ghost.pack.arena.ground()
	return at.clamp(hall.position, hall.end)


## 두 주먹이나 온몸이 바닥에 닿았다. 붉은 동그라미 안에 있으면 맞는다.
static func land(ghost: Ghost, goal: Vector2, radius: float) -> void:
	var omens := ghost.pack.omens
	var flat := Vector2(radius, radius * Omens.FLOOR) * 2.0
	ghost.squash(Vector2(1.10, 0.88))
	omens.clear(ghost)
	omens.ground.burst(SkillInk.Kind.CRACK, ghost.act_spot, flat * 1.25, 0.0, 0.95)
	omens.air.burst(SkillInk.Kind.DUST, ghost.act_spot + Vector2(0, -24), Vector2(radius * 2.2, radius * 1.1), 0.0, 0.55)
	ghost.pack.player.ink.thud(ghost.act_spot, flat * 0.35)
	ghost.pack.quaked.emit(1.0)
	if Omens.within(goal, ghost.act_spot, radius):
		ghost.pack.player.touched(ghost.act_spot)
