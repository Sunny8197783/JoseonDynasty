class_name Warning
extends Label
## 귀신 떼가 오기 직전에 화면 위쪽에 불쑥 뜨는 말

const STAY := 2.2


func _ready() -> void:
	modulate.a = 0.0


func tell(words: String) -> void:
	text = words
	pivot_offset = size * 0.5
	scale = Vector2.ONE * 1.25
	modulate.a = 0.0
	var tween := create_tween()
	tween.tween_property(self, "modulate:a", 1.0, 0.18)
	tween.parallel().tween_property(self, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_property(self, "modulate:a", 0.0, 0.5).set_delay(STAY)
