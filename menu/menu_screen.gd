class_name MenuScreen
extends Control
## 탭을 고르면 오른쪽에 걸리는 족자 한 장. 새 탭은 menu_screen.tscn을 물려받아 Body 안을 채운다.
## 제목과 돌아가기는 이 바탕이 맡는다. 펼칠 때마다 새로 만들어지므로 _ready에서 저장 파일을 읽어 채우면 된다.

## 돌아가겠다고 했다.
signal closed
## 메뉴에 일을 부탁한다. &"start"는 바로 시작, &"reload"는 스테이지를 바꿔 다시 차리기
signal asked(action: StringName)

const UNROLL := 0.26

@onready var _title: Label = $Title


func _ready() -> void:
	$Back.pressed.connect(closed.emit)


func unroll(title: String) -> void:
	_title.text = title
	pivot_offset = Vector2(size.x * 0.5, 0.0)
	scale = Vector2(1.0, 0.06)
	create_tween().set_ignore_time_scale().tween_property(self, "scale", Vector2.ONE, UNROLL).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
