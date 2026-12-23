class_name GhostTally
extends Node
## 이 밤에 쓰러뜨린 귀신을 종류마다 세어 두었다가, 판이 끝날 때 한 번에 저장 파일에 적는다. 도감이 읽는다.
## 보스는 베지 않아도 먼동에 스러질 수 있으므로 boss_fell로만 센다. 처음 쓰러뜨린 귀신은 만난 것으로도 적는다(보스는 나타나기만 해도 Main이 적는다).

@export var ghosts: GhostPack

var _count: Dictionary[StringName, int] = {}


func _ready() -> void:
	ghosts.downed.connect(func(ghost: Ghost, _strike: Strike) -> void:
		if not ghost.data.boss:
			_add(ghost.data))
	ghosts.boss_fell.connect(func(kind: GhostData, _at: Vector2) -> void: _add(kind))


func _add(kind: GhostData) -> void:
	_count[kind.id] = _count.get(kind.id, 0) + 1


## 센 만큼 적고 비운다. 여러 번 불러도 두 번 더해지지 않는다.
func keep() -> void:
	if _count.is_empty():
		return
	var felled := Save.part("felled")
	for id in _count:
		felled[str(id)] = felled_of(id) + _count[id]
		if Save.level_of(&"met", id) == 0:
			Save.raise(&"met", id)
	_count.clear()
	Save.write()


## 지금까지 쓰러뜨린 수
static func felled_of(id: StringName) -> int:
	var many: Variant = Save.part("felled").get(str(id))
	return maxi(int(many), 0) if many is float or many is int else 0
