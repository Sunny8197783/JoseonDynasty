class_name Pay
extends Node
## 한 밤의 엽전 삯. 버틴 시간과 쓰러뜨린 보스만큼, 밤이 어떻게 끝나든 한 번만 준다.

const START := 10
const EACH_MINUTE := 10
const EACH_MID := 25
const LAST := 80
## 첫 밤에는 무엇이든 하나 사 볼 수 있게 이만큼은 채워 준다.
const FIRST_NIGHT := 100

@export var night: Night
@export var ghosts: GhostPack

## 이번 밤에 받은 엽전과, 그 가운데 첫 밤 선물
var coins := 0
var gift := 0

var _mids := 0
var _last := false
var _paid := false


func _ready() -> void:
	ghosts.boss_fell.connect(_on_boss_fell)


func _on_boss_fell(kind: GhostData, _at: Vector2) -> void:
	if kind.rank == GhostData.Rank.LAST:
		_last = true
	else:
		_mids += 1


## 엽전을 셈해서 준다. 두 번째부터는 아무 일도 하지 않는다. first는 이 저장 파일의 첫 밤인가
func settle(first: bool) -> void:
	if _paid:
		return
	_paid = true
	coins = START + int(night.seconds / 60.0) * EACH_MINUTE + _mids * EACH_MID + (LAST if _last else 0)
	if first:
		gift = maxi(FIRST_NIGHT - coins, 0)
		coins += gift
	Purse.earn(coins)
