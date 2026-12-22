extends MenuRow
## 화면 귀퉁이에 놓는 작은 글씨 단추. 장면에서 글씨를 적는다.

@export var words := ""
@export var tall := 34
## 어두운 바탕 위에 놓을 때 켠다.
@export var on_dark := false


func _ready() -> void:
	text = words
	letter = tall
	if on_dark:
		ink = PAPER
		rim = Color.TRANSPARENT
		hot = Color(0.86, 0.34, 0.36)
	mouse_exited.connect(func() -> void: chosen = false)
	pointed.connect(func() -> void: chosen = true)
