class_name WayCard
extends Card
## 비급 한 장. 지금 무기에서 깨달은 모습으로 이어지는 그림과, 무엇이 달라지는지를 보인다. 보통 카드보다 크다.

## 지금 무기의 그림 칸(RelicMarks.ORDER의 차례)
var before := 0

@onready var _was: TextureRect = $Was
@onready var _good: Label = $Good


func _write(upgrade: Upgrade, _have: int, job: StringName) -> void:
	var cell := AtlasTexture.new()
	cell.atlas = RelicMarks.ICONS
	cell.region = Rect2(RelicMarks.CELL * before, 0.0, RelicMarks.CELL, RelicMarks.CELL)
	_was.texture = cell
	_picture.texture = upgrade.picture_for(job)
	_title.text = upgrade.title
	_line.text = upgrade.line
	_good.text = upgrade.note
