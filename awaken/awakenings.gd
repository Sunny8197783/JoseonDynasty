class_name Awakenings
extends Node2D
## 무기마다의 깨달음을 지켜본다. 세 번 익힌 무기를 잘 쓰면 차오르고, 다 차면 다음 레벨업 때 두 갈래 가운데 하나를 고른다.

## 그 무기의 길이 더 찼다. part는 찬 정도(0~1)
signal stirred(path: WeaponPath, part: float)
## 다 찼다. 이제 고를 수 있다.
signal ripened(path: WeaponPath)
signal woke(way: Awakening)

## 이만큼 지난 번호는 잊는다(한 번에 맞힌 수를 셀 때).
const FORGET := 12

@export var paths: Array[WeaponPath] = []
@export var player: Player
@export var ghosts: GhostPack
@export var growth: Growth
@export var night: Night
## 깨달음을 더 키우는 카드의 본
@export var deepen: Upgrade

var parts: Dictionary[WeaponPath, float] = {}
## 무기마다 고른 갈래와, 그 뒤로 싸우는 것
var chosen: Dictionary[StringName, Awakening] = {}
var arts: Dictionary[StringName, Art] = {}

var _deepening: Dictionary[Upgrade, Art] = {}
## 무기마다, 몇 번째로 쓴 것이 지금까지 몇을 맞혔는가
var _counts: Dictionary[StringName, Dictionary] = {}


func _ready() -> void:
	y_sort_enabled = true
	ghosts.hit.connect(_on_hit)
	ghosts.downed.connect(_on_downed)
	growth.learned.connect(_on_learned)


## 이 무기의 길. 직업이 처음 쥔 무기면 그 직업의 길을 돌려준다.
func path_of(weapon: StringName) -> WeaponPath:
	for path in paths:
		if path.weapon == weapon and path.job in [&"", player.job.id]:
			return path
	return null


## 지금 차오를 수 있는 길인가
func open(path: WeaponPath) -> bool:
	return path != null and not chosen.has(path.weapon) and growth.mastery(path.weapon) >= WeaponPath.STEPS


func part_of(path: WeaponPath) -> float:
	return parts.get(path, 0.0)


## 다 차서 고르기를 기다리는 길들
func ripe() -> Array[WeaponPath]:
	return paths.filter(func(path: WeaponPath) -> bool: return part_of(path) >= 1.0 and not chosen.has(path.weapon))


## 마지막 보스를 만나기 전에, 거의 다 찬 길을 마저 채운다.
func hurry(from := 0.8) -> void:
	for path in paths:
		if part_of(path) >= from and part_of(path) < 1.0:
			_fill(path, 1.0)


func _on_hit(ghost: Ghost, strike: Strike) -> void:
	var path := path_of(strike.weapon)
	if not open(path) or path.how != WeaponPath.How.HIT:
		return
	var counts: Dictionary = _counts.get_or_add(path.weapon, {})
	if counts.size() > FORGET:
		counts.erase(counts.keys()[0])
	var before: int = counts.get(strike.swing, 0)
	counts[strike.swing] = before + (path.many if ghost.data.boss else 1)      # 보스는 혼자서도 여럿 몫이다
	if before < path.many and counts[strike.swing] >= path.many:
		_fill(path, part_of(path) + 1.0 / path.need)


func _on_downed(_ghost: Ghost, strike: Strike) -> void:
	var path := path_of(strike.weapon)
	if open(path) and path.how == WeaponPath.How.KILL:
		_fill(path, part_of(path) + 1.0 / path.need)


func _fill(path: WeaponPath, to: float) -> void:
	var before := part_of(path)
	if before >= 1.0 or player.fallen() or night.over:
		return
	parts[path] = 1.0 if to > 0.999 else to
	stirred.emit(path, parts[path])
	if parts[path] >= 1.0:
		ripened.emit(path)


## 이 갈래로 깨닫는다.
func wake(path: WeaponPath, way: Awakening) -> void:
	if chosen.has(path.weapon):
		return
	parts[path] = 1.0
	chosen[path.weapon] = way
	var art: Art = way.art.new()
	art.weapon = path.weapon
	art.player = player
	art.ghosts = ghosts
	art.night = night
	arts[path.weapon] = art
	add_child(art)
	art.wake()
	var card := way.deepening(deepen)
	_deepening[card] = art
	growth.add_choice(card)
	woke.emit(way)


func _on_learned(upgrade: Upgrade) -> void:
	if _deepening.has(upgrade):
		_deepening[upgrade].deepen(upgrade.steps[growth.taken[upgrade] - 1].force)
