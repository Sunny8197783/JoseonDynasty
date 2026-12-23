class_name Growth
extends Node
## 경험치와 레벨, 그리고 레벨이 오를 때 고를 강화.

## 경험치를 얻었다. filled는 다음 레벨까지 찬 정도(0~1)
signal gained(filled: float)
signal leveled(level: int)
## 강화 하나를 익혔다.
signal learned(upgrade: Upgrade)

## 처음 쥔 것 말고 들 수 있는 무기 수
const HANDS := 4
## 이 레벨까지는 셋째 카드가 새 무기다.
const EARLY := 6

@export var player: Player
@export var choices: Array[Upgrade] = []
## 첫 레벨업에 드는 경험치와, 레벨마다 더 드는 양
@export var first_need := 2.0
@export var more_each := 1.45

var level := 1
## 강화마다 고른 횟수
var taken: Dictionary[Upgrade, int] = {}

var _have := 0.0


func need() -> float:
	return first_need + more_each * (level - 1)


func gain(experience: float) -> void:
	if player.fallen():
		return
	_have += experience * player.arsenal.stats.of(Stats.Kind.WISDOM)
	while _have >= need():
		_have -= need()
		level += 1
		leveled.emit(level)
	gained.emit(_have / need())


## 이 밤에만 나오는 카드를 더한다(깨달음을 키우는 카드).
func add_choice(card: Upgrade) -> void:
	choices = choices + ([card] as Array[Upgrade])


## 고를 카드를 뽑는다. 첫 자리는 익히던 무기, 둘째는 능력치, 셋째는 새 무기(레벨이 오르면 아무거나).
## 그 자리에 맞는 것이 없으면 아무거나 채운다. 다 배웠으면 빈 목록
func offer(count: int) -> Array[Upgrade]:
	var open: Array[Upgrade] = []
	for upgrade in choices:
		if _can_take(upgrade):
			open.append(upgrade)
	var picked: Array[Upgrade] = []
	for i in count:
		var fit := open
		if i == 0:
			fit = _known(open)
		elif i == 1 and count > 2:
			fit = open.filter(func(card: Upgrade) -> bool: return card.is_stat())
		elif level <= EARLY:
			fit = _bought(open)
		if fit.is_empty():
			fit = open
		if fit.is_empty():
			break
		var next: Upgrade = fit.pick_random()
		picked.append(next)
		open.erase(next)
	return picked


## 익히던 무기의 다음 단계. 처음 쥔 무기의 카드도 여기에 든다.
func _known(open: Array[Upgrade]) -> Array[Upgrade]:
	var known := open.filter(func(card: Upgrade) -> bool: return not card.is_stat() and (taken.has(card) or not card.is_relic()))
	var begun := known.filter(func(card: Upgrade) -> bool: return taken.has(card))
	var close := begun.filter(func(card: Upgrade) -> bool: return card.is_relic() and taken[card] < WeaponPath.STEPS)
	return known + begun + close + close      # 익히던 것은 두 배로, 깨달음까지 얼마 안 남은 새 무기는 네 배로 잘 나온다


## 새 무기 자리에 올 것. 메인 화면에서 방금 연 무기가 있으면 그 밤에는 그것부터 한 번 보인다.
func _bought(open: Array[Upgrade]) -> Array[Upgrade]:
	var fresh := _fresh(open)
	var id := str(Save.part("choice").get("new_relic", ""))
	var just := fresh.filter(func(card: Upgrade) -> bool: return str(card.id) == id)
	if just.is_empty():
		return fresh
	Save.part("choice").erase("new_relic")
	Save.write()
	return just


## 새로 들 무기
func _fresh(open: Array[Upgrade]) -> Array[Upgrade]:
	return open.filter(func(card: Upgrade) -> bool: return card.is_relic() and not taken.has(card))


## 이 이름의 카드를 익힌 단계 수
func steps_of(id: StringName) -> int:
	for card in taken:
		if card.id == id:
			return taken[card]
	return 0


## 이 무기를 익힌 단계 수. 처음 쥔 무기는 그 직업의 카드를 모두 더한다.
func mastery(weapon: StringName) -> int:
	if weapon != player.job.weapon_id():
		return steps_of(weapon)
	var sum := 0
	for card in taken:
		if card.job == player.job.id and not card.is_relic():
			sum += taken[card]
	return sum


## 처음 쥔 것 말고 지금 들고 있는 무기들. 든 차례대로
func relics() -> Array[Upgrade]:
	return taken.keys().filter(func(card: Upgrade) -> bool: return card.is_relic())


func learn(upgrade: Upgrade) -> void:
	var step := upgrade.after(taken.get(upgrade, 0))
	taken[upgrade] = taken.get(upgrade, 0) + 1
	if upgrade.kind != Upgrade.Kind.DEEPEN:
		player.learn(upgrade, step)
	learned.emit(upgrade)


func _can_take(upgrade: Upgrade) -> bool:
	if not upgrade.opened() or upgrade.job not in [&"", player.job.id]:
		return false
	if upgrade.is_relic() and not taken.has(upgrade) and relics().size() >= HANDS:
		return false
	if upgrade.kind == Upgrade.Kind.MEND:
		return player.health.left < player.health.most
	return upgrade.steps.is_empty() or upgrade.after(taken.get(upgrade, 0)) != null
