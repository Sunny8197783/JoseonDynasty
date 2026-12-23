class_name WeaponPath
extends Resource
## 무기 하나가 깨달음에 이르는 길. 충분히 익힌 무기를 제대로 쓸 때마다 차오르고, 다 차면 두 갈래 가운데 하나를 고른다.

## HIT 한 번 써서 many 이상을 맞히기, KILL 쓰러뜨리기
enum How { HIT, KILL }

## 이만큼 익힌 무기부터 차오른다.
const STEPS := 3

## 무기의 이름(그 무기를 익히는 카드의 id)과, 화면에 적을 이름
@export var weapon: StringName
@export var title := ""
## 그림 한 장(ui/icons.png)에서 이 무기의 그림 이름(RelicMarks.ORDER)
@export var icon: StringName
## 이 직업이 처음 쥔 무기의 길. 비어 있으면 새로 드는 무기
@export var job: StringName
@export var how := How.HIT
@export var many := 1
## 몇 번이면 다 차는가
@export var need := 10
@export var ways: Array[Awakening] = []


func way(id: StringName) -> Awakening:
	for each in ways:
		if each.id == id:
			return each
	return null
