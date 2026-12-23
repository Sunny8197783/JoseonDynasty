class_name TrickFissure
extends BossTrick
## 땅 가르기: 발을 굴러 땅을 여러 갈래로 가른다. again이 있으면 갈라진 사이로 주인공을 노려 한 번 더 가른다.

@export var length := 660.0
@export var width := 94.0
@export var ways := 3
## 갈래 사이의 각도(라디안)
@export var spread := 0.44
## 두 번째로 가르기까지 알리는 시간. 0이면 한 번만 가른다.
@export var again := 0.0


func begin(ghost: Ghost, _goal: Vector2) -> void:
	_mark(ghost, windup)


func act(ghost: Ghost, goal: Vector2, _delta: float) -> bool:
	var ready := windup if ghost.act_step == 0 else again
	var t := ghost.act_clock
	ghost.velocity = Vector2.ZERO
	var last := 1 if again == 0.0 else 2
	if ghost.act_step < last:
		if t < ready:
			ghost.play(&"stomp_ready" if ghost.act_step == 0 or t > 0.22 else &"stomp", 0.0)
			ghost.act_shake = 2.0 * t / ready
			return false
		ghost.act_step += 1
		ghost.act_clock = 0.0
		ghost.act_shake = 0.0
		_split(ghost, goal)
		if ghost.act_step < last:
			ghost.act_way = ghost.global_position.direction_to(goal)
			ghost.look(ghost.act_way.x)
			_mark(ghost, again)
		return false
	ghost.play(&"stomp" if t < rest * 0.6 else &"rise", 0.0)
	return t > rest


func _mark(ghost: Ghost, seconds: float) -> void:
	ghost.act_spot = ghost.global_position      # 그사이 벽에 밀려 옮겨져도 붉은 길을 그은 자리에서 가른다
	for way in _ways(ghost):
		ghost.pack.omens.path(ghost, ghost.act_spot, way, length, width, seconds)


func _ways(ghost: Ghost) -> Array[Vector2]:
	var made: Array[Vector2] = []
	for i in ways:
		made.append(ghost.act_way.rotated((i - (ways - 1) * 0.5) * spread if ways % 2 else i * spread))
	return made


func _split(ghost: Ghost, goal: Vector2) -> void:
	var omens := ghost.pack.omens
	var here := ghost.act_spot
	var caught := false
	ghost.squash(Vector2(1.08, 0.90))
	omens.clear(ghost)
	omens.air.burst(SkillInk.Kind.DUST, here + Vector2(0, -16), Vector2(300, 150), 0.0, 0.5)
	for way in _ways(ghost):
		omens.ground.burst(SkillInk.Kind.FISSURE, here + way * length * 0.5, Vector2(length, width * 1.9), way.angle(), 0.9)
		var gap := (goal - here).rotated(-way.angle())
		caught = caught or (gap.x > 0.0 and gap.x < length and absf(gap.y) < width * 0.5)
	ghost.pack.quaked.emit(0.9)
	if caught:
		ghost.pack.player.touched(here)
