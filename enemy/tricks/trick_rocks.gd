class_name TrickRocks
extends BossTrick
## 바위비: 포효하면 하늘에서 먹바위가 떨어진다. 하나는 늘 주인공이 선 자리를 노린다.

@export var radius := 85.0
@export var count := 8
## 바위마다 알리는 시간과, 다음 바위까지의 사이
@export var warn := 1.1
@export var every := 0.17
## 바위끼리 떨어진 거리와, 주인공 둘레에 떨어지는 넓이
@export var apart := 235.0
@export var around := Vector2(620, 380)
@export var roar_seconds := 1.2

var _rocks: Rocks


func act(ghost: Ghost, goal: Vector2, _delta: float) -> bool:
	ghost.velocity = Vector2.ZERO
	if ghost.act_step < 2:
		if TrickRoar.shout(ghost, roar_seconds) and ghost.act_step == 1:
			ghost.act_step = 2
			_call(ghost, goal)
		return false
	if ghost.act_clock < roar_seconds:
		TrickRoar.shout(ghost, roar_seconds)
		return false
	ghost.act_shake = 0.0
	ghost.play(&"rise", 0.0)
	return ghost.act_clock > roar_seconds + rest and not ghost.pack.omens.hazards.busy(ghost)


func _call(ghost: Ghost, goal: Vector2) -> void:
	var spots := _spots(ghost, goal)
	for i in spots.size():
		ghost.pack.omens.hazards.circle(ghost, spots[i], radius, warn, i * every, _burst.bind(ghost))
		rocks(ghost.pack).drop(spots[i], radius, i * every + warn)


## 떨어지는 바위를 그리는 것. 처음 부를 때 만든다.
func rocks(pack: GhostPack) -> Rocks:
	if not is_instance_valid(_rocks):
		_rocks = Rocks.new()
		pack.omens.air.add_child(_rocks)
	return _rocks


## 주인공 자리와, 서로 apart보다 먼 둘레의 자리들
func _spots(ghost: Ghost, goal: Vector2) -> Array[Vector2]:
	var made: Array[Vector2] = [goal]
	for _try in 160:
		if made.size() == count:
			break
		var at := inside(ghost, goal + Vector2(randf_range(-1.0, 1.0), randf_range(-1.0, 1.0)) * around)
		if made.all(func(other: Vector2) -> bool: return other.distance_to(at) > apart):
			made.append(at)
	return made


func _burst(at: Vector2, ghost: Ghost) -> void:
	var omens := ghost.pack.omens
	omens.ground.burst(SkillInk.Kind.CRACK, at, Vector2(radius, radius * Omens.FLOOR) * 2.3, randf_range(-0.2, 0.2), 0.8)
	omens.air.burst(SkillInk.Kind.DUST, at + Vector2(0, -18), Vector2(radius * 2.3, radius * 1.2), 0.0, 0.45)
	ghost.pack.quaked.emit(0.28)
