class_name TrickRoar
extends BossTrick
## 포효: 눈을 감고 입을 벌려 외친다. 아프지는 않고, 온 바닥이 울린다. 고비가 바뀔 때마다 한다.

@export var seconds := 1.5


func act(ghost: Ghost, _goal: Vector2, _delta: float) -> bool:
	ghost.velocity = Vector2.ZERO
	return shout(ghost, seconds) and ghost.act_clock > seconds


## 숨을 들이쉬었다가 외친다. 외치는 중이면 true
static func shout(ghost: Ghost, whole: float) -> bool:
	var t := ghost.act_clock
	var ready := whole * 0.35
	ghost.act_shake = 1.5 if t < ready else 4.0
	if t < ready:
		ghost.play(&"roar_ready", 0.0)
		return false
	ghost.play(&"roar", (t - ready) / (whole - ready))      # 팔을 들고 외치다가 앞으로 숙이며 외친다
	if ghost.act_step == 0:
		ghost.act_step = 1
		ghost.squash(Vector2(1.14, 1.10))
		for i in 3:
			# 바닥에 깔아서 소리 지르는 얼굴을 가리지 않는다.
			ghost.pack.omens.ground.burst(SkillInk.Kind.ROAR, ghost.global_position + Vector2(0, -10), Vector2(820, 820 * Omens.FLOOR) * (0.8 + 0.3 * i), 0.0, 0.7, 0.16 * i)
		ghost.pack.quaked.emit(0.6)
	return true
