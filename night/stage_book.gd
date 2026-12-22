class_name StageBook
extends Resource
## 스테이지 목록과, 그중 고른 것.

## 첫째는 처음부터 열려 있어야 한다.
@export var stages: Array[Stage] = []


## 고른 스테이지. 고른 적이 없거나 잠겨 있으면 첫째
func chosen() -> Stage:
	var id: Variant = Save.part("choice").get("stage")
	for stage in stages:
		if str(stage.id) == str(id) and stage.opened():
			return stage
	return stages[0]


## 고른다. 이미 차려진 싸움터는 바뀌지 않으므로, 메뉴 화면에서는 이어서 asked.emit(&"reload")를 부른다.
func choose(stage: Stage) -> void:
	Save.part("choice")["stage"] = str(stage.id)
	Save.write()
