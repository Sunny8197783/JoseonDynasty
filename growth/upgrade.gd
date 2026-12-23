class_name Upgrade
extends Resource
## 레벨업 때 고르는 강화 하나. 카드에 보이는 그림과 이름, 그리고 단계마다 얼마나 강해지는지를 담는다.

enum Kind { MORE_WAVES, BIG_WAVE, FAST_BLADE, BEHIND, TALISMANS, STAT, MEND, BELL, FAN, HEAVEN, KNIVES, TOTEM, TIGER, POOL, DEEPEN, WAY }

## 하나 더 늘 때 붙여 적는 말
const UNITS := {Kind.MORE_WAVES: "줄기", Kind.HEAVEN: "줄기", Kind.TALISMANS: "장", Kind.KNIVES: "자루", Kind.TOTEM: "그루", Kind.TIGER: "마리", Kind.POOL: "곳"}

## 저장 파일에 적히는 이름. 한 번 정하면 바꾸지 않는다.
@export var id: StringName
@export var kind := Kind.MORE_WAVES
## kind가 STAT일 때 오르는 능력치. 단계의 force가 그 능력치의 값이다.
@export var stat := Stats.Kind.POWER
@export var title := ""
## 단계가 없는 강화의 설명
@export var line := ""
@export var picture: Texture2D
## 직업마다 다르게 보일 그림. 적지 않은 직업은 picture를 쓴다.
@export var pictures: Dictionary[StringName, Texture2D] = {}
## 오르는 만큼 대신 적을 말(비급이 어떤 때 강한지를 적는다)
var note := ""
## 고를 때마다 한 단계씩 오른다. 비어 있으면 몇 번이고 고를 수 있다.
@export var steps: Array[GrowthStep] = []
## 이 직업만 고를 수 있다. 비우면 누구나
@export var job: StringName
## 여는 값(엽전). 0이면 처음부터 열려 있고, 아니면 살 때까지(Purse.buy(&"relic", id, price)) 카드로 나오지 않는다.
@export var price := 0


func picture_for(who: StringName) -> Texture2D:
	return pictures.get(who, picture)


func opened() -> bool:
	return price == 0 or Save.level_of(&"relic", id) > 0


## 무구가 아니라 몸에 붙는 능력치인가
func is_stat() -> bool:
	return kind in [Kind.STAT, Kind.MEND]


## 깨달음에 딸린 카드인가(깨달음 키우기, 비급)
func is_rite() -> bool:
	return kind in [Kind.DEEPEN, Kind.WAY]


## 처음 쥔 것 말고 새로 드는 무구인가
func is_relic() -> bool:
	return not is_stat() and not is_rite() and job == &"" or id == &"heaven"


## 카드 맨 위에 적는 갈래
func sort_of(have: int) -> String:
	if is_rite():
		return "깨달음"
	if is_stat():
		return "능력치"
	return "새 무기" if is_relic() and have == 0 else "무기 강화"


## have번 익힌 다음에 오를 단계. 단계가 없거나 다 익혔으면 null
func after(have: int) -> GrowthStep:
	return steps[have] if have < steps.size() else null


## 이번에 고르면 얼마나 오르는지. 표의 수치에서 바로 셈하므로 카드의 숫자와 실제가 어긋나지 않는다. 새로 배우는 무구는 빈 글
func gain(have: int) -> String:
	if note:
		return note
	var next := after(have)
	if not next:
		return ""
	if kind == Kind.STAT:
		var was := steps[have - 1].force if have else Stats.plain(stat)
		return "+%d 획" % roundi(next.force - was) if stat == Stats.Kind.VIGOR else _percent(next.force - was)
	if have == 0 and is_relic():
		return ""
	var before := steps[have - 1] if have else GrowthStep.new()
	if next.count > before.count and have:
		return "+%d %s" % [next.count - before.count, UNITS.get(kind, "")]
	if next.force > before.force:
		return _percent(next.force / before.force - 1.0)
	if next.every < before.every:
		return _percent(before.every / next.every - 1.0)
	return _percent(next.size / before.size - 1.0) if next.size > before.size else ""


## 능력치가 지금 얼마이고 고르면 얼마가 되는지. 능력치 카드가 아니거나 처음이면 빈 글
func total(have: int) -> String:
	if kind != Kind.STAT or have == 0 or not after(have) or stat == Stats.Kind.VIGOR:
		return ""
	var plain := Stats.plain(stat)
	return "지금 %s  →  %s" % [_percent(steps[have - 1].force - plain), _percent(steps[have].force - plain)]


## 능력치가 지금 얼마나 올라 있는지(멈춤 화면)
func now(have: int) -> String:
	var much := steps[have - 1].force - Stats.plain(stat)
	return "+%d 획" % roundi(much) if stat == Stats.Kind.VIGOR else _percent(much)


static func _percent(part: float) -> String:
	return "+%d%%" % roundi(part * 100.0)
