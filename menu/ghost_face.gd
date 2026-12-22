class_name GhostFace
extends Control
## 귀신 하나를 소개하는 칸. 그림, 이름, 무엇을 하는지 한마디. 아직 만나지 못한 보스는 검은 그림자와 물음표로만 보인다.

const SHADOW := Color(0.05, 0.045, 0.055, 0.88)

@onready var _picture: TextureRect = $Picture
@onready var _title: Label = $Title
@onready var _line: Label = $Line
@onready var _mark: Label = $Mark


func meet(ghost: GhostData) -> void:
	_picture.texture = _close_up(ghost.drift)
	_title.text = ghost.title
	_line.text = ghost.hint
	_mark.hide()


func hide_who(ghost: GhostData, words: String) -> void:
	meet(ghost)
	_picture.self_modulate = SHADOW
	_title.text = "?"
	_line.text = words
	_mark.show()


## 그림 둘레의 빈 곳을 잘라 귀신마다 비슷한 크기로 보이게 한다.
func _close_up(picture: Texture2D) -> Texture2D:
	var part := AtlasTexture.new()
	part.atlas = picture
	part.region = picture.get_image().get_used_rect()
	return part
