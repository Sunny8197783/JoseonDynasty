class_name PageEntry
extends Resource
## 두루마리의 한 장. 새 장은 장면(MenuPage)을 만들고, 이 자원을 하나 만들어 main_menu.tscn의 Pager에 넣으면 된다.

## 돌아올 때 이 이름으로 찾는다.
@export var id: StringName
@export var title := ""
## 아래 탭에 보일 작은 그림
@export var picture: Texture2D
@export var page: PackedScene
## 왼쪽을 비워 서 있는 주인공이 보이게 한다.
@export var beside_hero := false
