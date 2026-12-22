class_name MenuEntry
extends Resource
## 메뉴 한 줄. 새 탭은 화면(MenuScreen 장면)을 만들고, 이 자원을 하나 만들어 메뉴의 목록에 넣으면 된다.

@export var title := ""
## 고르면 오른쪽에 펼칠 화면. 비우면 action을 알린다.
@export var screen: PackedScene
## 화면이 없는 줄이 하는 일: start, resume, home, quit
@export var action: StringName
## 첫 판을 하고 난 뒤에 나타난다.
@export var after_first_night := false
## 웹에서는 보이지 않는다.
@export var desktop_only := false


func shown() -> bool:
	return not (after_first_night and Save.count() == 0) and not (desktop_only and OS.has_feature("web"))
