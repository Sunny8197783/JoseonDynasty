class_name Growth
extends Node
## 경험치와 레벨, 그리고 레벨이 오를 때 고를 강화.

## 경험치를 얻었다. filled는 다음 레벨까지 찬 정도(0~1)
signal gained(filled: float)
signal leveled(level: int)

@export var player: Player
@export var choices: Array[Upgrade] = []
## 첫 레벨업에 드는 경험치와, 레벨마다 더 드는 양
@export var first_need := 2.0
@export var more_each := 1.0

var level := 1
## 강화마다 고른 횟수
var taken: Dictionary[Upgrade, int] = {}

var _have := 0.0


func need() -> float:
	return first_need + more_each * (level - 1)


func gain(experience: float) -> void:
	if player.fallen():
		return
	_have += experience
	while _have >= need():
		_have -= need()
		level += 1
		leveled.emit(level)
	gained.emit(_have / need())


## 지금 고를 수 있는 강화 가운데 서로 다른 것을 뽑는다. 다 배웠으면 빈 목록
func offer(count: int) -> Array[Upgrade]:
	var open: Array[Upgrade] = []
	for upgrade in choices:
		if _can_take(upgrade):
			open.append(upgrade)
	open.shuffle()
	open.resize(mini(open.size(), count))
	return open


func learn(upgrade: Upgrade) -> void:
	taken[upgrade] = taken.get(upgrade, 0) + 1
	player.learn(upgrade)


func _can_take(upgrade: Upgrade) -> bool:
	if upgrade.kind == Upgrade.Kind.MEND:
		return player.health.left < player.health.most
	return upgrade.most == 0 or taken.get(upgrade, 0) < upgrade.most
