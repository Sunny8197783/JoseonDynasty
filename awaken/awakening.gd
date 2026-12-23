class_name Awakening
extends Resource
## 깨달음 하나. 한 무기가 갈 수 있는 두 갈래 가운데 하나이고, 비급에 보일 말과 그림, 깨달은 뒤에 싸우는 것(art)을 담는다.

## 어떤 때 더 강한가
enum Good { CROWD, ONE, BOTH }

const GOODS := {Good.CROWD: "귀신 떼에 강하다", Good.ONE: "보스에게 강하다", Good.BOTH: "두루 강하다"}

## 저장 파일에 적히는 이름. 한 번 정하면 바꾸지 않는다.
@export var id: StringName
@export var title := ""
## 비급과 이름 아래에 적는 한마디: 이 무기가 어떻게 달라지는가
@export var line := ""
@export var good := Good.CROWD
@export var page: Texture2D
## 직업마다 따로 찍은 비급 그림. 없는 직업에는 page를 보인다.
@export var pages: Dictionary[StringName, Texture2D] = {}
@export var art: GDScript


## 비급 한 장
func scroll() -> Upgrade:
	var card := Upgrade.new()
	card.id = id
	card.kind = Upgrade.Kind.WAY
	card.title = title
	card.line = line
	card.note = GOODS[good]
	card.picture = page
	card.pictures = pages
	return card


## 이 깨달음을 더 키우는 카드
func deepening(plain: Upgrade) -> Upgrade:
	var card: Upgrade = plain.duplicate()
	card.id = &"deepen_" + id
	card.title = title
	card.picture = page
	card.pictures = pages
	return card
