class_name Training
extends Resource
## 수련 하나. 엽전으로 한 단계씩 올리면 다음 밤부터 늘 그만큼 세다. 수치는 art_source/training_plan.py의 표에서 고친다.

## 저장 파일에 적히는 이름. 한 번 정하면 바꾸지 않는다.
@export var id: StringName
@export var title := ""
@export var line := ""
@export var picture: Texture2D
@export var stat := Stats.Kind.POWER
## 한 단계에 오르는 만큼
@export var each := 0.03
## 단계마다의 값(엽전). 길이가 곧 단계 수다.
@export var prices: Array[int] = []


func level() -> int:
	return mini(Save.level_of(&"stat", id), prices.size())


## 다음 단계의 값. 다 올렸으면 0
func price() -> int:
	return prices[level()] if level() < prices.size() else 0


func buy() -> bool:
	return Purse.buy(&"stat", id, price())


## 그 단계에서 얼마나 올라 있는지 적은 말
func worth(at: int) -> String:
	return "+%d 획" % roundi(each * at) if stat == Stats.Kind.VIGOR else "+%d%%" % roundi(each * at * 100.0)
