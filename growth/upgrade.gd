class_name Upgrade
extends Resource
## 레벨업 때 고르는 강화 하나. 카드에 보이는 그림과 이름, 그리고 단계마다 얼마나 강해지는지를 담는다.

enum Kind { MORE_WAVES, BIG_WAVE, FAST_BLADE, BEHIND, TALISMANS, FAST_FEET, MEND, BELL, FAN, HEAVEN, KNIVES, TOTEM, TIGER }

## 저장 파일에 적히는 이름. 한 번 정하면 바꾸지 않는다.
@export var id: StringName
@export var kind := Kind.MORE_WAVES
@export var title := ""
## 단계가 없는 강화의 설명
@export var line := ""
@export var picture: Texture2D
## 고를 때마다 한 단계씩 오른다. 비어 있으면 몇 번이고 고를 수 있다.
@export var steps: Array[GrowthStep] = []
## 이 직업만 고를 수 있다. 비우면 누구나
@export var job: StringName
## 끄면 저장 파일에 열렸다고 적힐 때까지(Save.raise(&"relic", id)) 카드로 나오지 않는다.
@export var open_from_start := true


func opened() -> bool:
	return open_from_start or Save.level_of(&"relic", id) > 0


## have번 익힌 다음에 오를 단계. 단계가 없거나 다 익혔으면 null
func after(have: int) -> GrowthStep:
	return steps[have] if have < steps.size() else null
