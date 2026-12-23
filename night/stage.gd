class_name Stage
extends Resource
## 싸우는 곳 하나. 새 스테이지는 이 자원을 하나 만들어 stages.tres의 목록에 넣으면 된다.

## 저장 파일에 적히는 이름. 한 번 정하면 바꾸지 않는다.
@export var id: StringName
## 스테이지 번호. 메인 화면에 크게 보인다.
@export var label := ""
@export var title := ""
@export var plan: NightPlan
## 가장 흔히 나오는 귀신
@export var ghost: GhostData
@export var size := Vector2(3840, 2400)
## 끄면 저장 파일에 열렸다고 적힐 때까지(Save.raise(&"stage", id)) 잠겨 있다.
@export var open_from_start := true


## 여기서 만나는 귀신들. 소개할 말(hint)이 있는 것만, 나오는 차례대로. 보스는 boss()로 따로 본다.
func ghosts() -> Array[GhostData]:
	var met: Array[GhostData] = [ghost]
	for guest in plan.guests:
		if guest.kind.hint and guest.kind not in met:
			met.append(guest.kind)
	return met


## 이 밤의 마지막 보스
func boss() -> GhostData:
	return plan.last


## 도중에 만나는 보스들. 나오는 차례대로
func mid_bosses() -> Array[GhostData]:
	var found: Array[GhostData] = []
	for event in plan.events:
		if event.kind.boss:
			found.append(event.kind)
	return found


func opened() -> bool:
	return open_from_start or Save.level_of(&"stage", id) > 0
