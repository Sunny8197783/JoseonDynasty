class_name SaveLift
## 예전 저장 파일을 지금 모양으로 옮긴다. 예전 기록은 하나도 버리지 않는다.

## 예전에 한 밤마다 돌려주는 엽전과 그 한도
const COINS_EACH := 60
const COINS_MOST := 600


## 저장 파일의 모양(version)을 보고 필요한 만큼 옮긴다.
static func lift(data: Dictionary) -> void:
	if int(data.get("version", 0)) < 2:
		_to_2(data)


## 1에서 2로: 밤이 5분에서 10분으로 늘고, 엽전과 잠긴 것이 생겼다.
## 예전에 쓰던 천벌, 호랑이, 무당은 그대로 열어 주고, 5분 밤의 기록은 따로 옮겨 둔다.
static func _to_2(data: Dictionary) -> void:
	var nights := _part(data, "nights")
	var count := 0
	if nights.get("first") is Dictionary:
		var first: Dictionary = nights["first"]
		count = int(first.get("count", 0))
		nights["first_5min"] = first
		nights.erase("first")
	if count == 0:
		return
	var owned := _part(data, "owned")
	for pair: Array in [["relic", "heaven"], ["relic", "tiger"], ["job", "shaman"]]:
		_part(owned, pair[0])[pair[1]] = 1
	if owned.get("boss") is Dictionary and owned["boss"].has("first"):
		_part(owned, "met")["dueok"] = 1
	_part(data, "purse")["coins"] = mini(count * COINS_EACH, COINS_MOST)


static func _part(data: Dictionary, title: String) -> Dictionary:
	if not data.get(title) is Dictionary:
		data[title] = {}
	return data[title]
