class_name TrickKneel
extends BossTrick
## 무릎 꿇기: 한 고비를 넘겨 주먹으로 바닥을 짚고 헐떡인다. 이동안은 아무 짓도 하지 않고, 더 깎이지도 않는다.

@export var seconds := 2.5


func begin(ghost: Ghost, _goal: Vector2) -> void:
	ghost.squash(Vector2(1.16, 0.82))
	ghost.pack.omens.ground.burst(SkillInk.Kind.CRACK, ghost.global_position, Vector2(330, 205), 0.0, 1.1)
	ghost.pack.omens.air.burst(SkillInk.Kind.DUST, ghost.global_position + Vector2(0, -20), Vector2(400, 190), 0.0, 0.6)
	ghost.pack.quaked.emit(1.0)


func act(ghost: Ghost, _goal: Vector2, _delta: float) -> bool:
	var t := ghost.act_clock
	ghost.velocity = Vector2.ZERO
	ghost.play(&"kneel", 0.0)
	ghost.act_lean = 0.022 * sin(t * 5.2)      # 헐떡인다
	ghost.act_shake = 1.2
	return t >= seconds
