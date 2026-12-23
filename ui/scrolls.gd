class_name Scrolls
extends Cards
## 무기가 무르익으면 카드 대신 펼쳐지는 비급 두 장. 고르는 법은 카드와 같고, 다시 뽑을 수는 없다.

@onready var _head: Label = $Head


func show_ways(path: WeaponPath) -> void:
	_head.text = "%s, 깨달음의 때가 왔다" % path.title
	var offer: Array[Upgrade] = []
	for way in path.ways:
		offer.append(way.scroll())
	for card: WayCard in _cards:
		card.before = RelicMarks.icon_of(path)
	open(offer, {})
