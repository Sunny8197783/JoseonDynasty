extends MenuScreen
## 시작하기 전에 펼치는 족자. 이 스테이지에 어떤 귀신이 나오는지 보여 주고, 여기서 "시작"을 누르면 밤이 시작된다.
## 보스는 한 번 만나기 전까지 물음표로 가려 둔다(Main이 만난 것을 저장한다).

const FACE := preload("res://menu/ghost_face.tscn")
const BOSS_WORDS := "밤늦게 온다"

@export var stages: StageBook

@onready var _row: HBoxContainer = $Body/Ghosts
@onready var _list: MenuList = $Body/List


func _ready() -> void:
	super()
	var stage := stages.chosen()
	for ghost in stage.ghosts():
		_add().meet(ghost)
	var boss := stage.boss()
	if boss:
		if Save.level_of(&"boss", stage.id) > 0:
			_add().meet(boss)
		else:
			_add().hide_who(boss, BOSS_WORDS)
	_list.fill(["시작"])
	_list.picked.connect(func(_index: int) -> void: asked.emit(&"start"))


func unroll(_from: String) -> void:
	var stage := stages.chosen()
	super("스테이지 %s   %s" % [stage.label, stage.title])


func _add() -> GhostFace:
	var face: GhostFace = FACE.instantiate()
	_row.add_child(face)
	return face
