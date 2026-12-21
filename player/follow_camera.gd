class_name FollowCamera
extends Camera2D
## 주인공을 부드럽게 따라가고, 맵 끝에서는 멈춰 선다.

const FOLLOW := 9.0
## 쓰러졌을 때 확대하는 배수
const CLOSE := 1.35

@export var arena: Arena


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	var limit := arena.view_limit()
	limit_left = int(limit.position.x)
	limit_top = int(limit.position.y)
	limit_right = int(limit.end.x)
	limit_bottom = int(limit.end.y)
	position_smoothing_enabled = true
	position_smoothing_speed = FOLLOW
	reset_smoothing()


## 쓰러진 주인공에게 천천히 다가간다. 맵 끝에서도 주인공이 한가운데 오게 멈춤선을 푼다.
func close_in(seconds: float) -> void:
	var tween := create_tween().set_parallel().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	var view := get_viewport_rect().size
	tween.tween_property(self, "zoom", Vector2.ONE * CLOSE, seconds)
	tween.tween_property(self, "limit_left", limit_left - int(view.x), seconds)
	tween.tween_property(self, "limit_right", limit_right + int(view.x), seconds)
	tween.tween_property(self, "limit_top", limit_top - int(view.y), seconds)
	tween.tween_property(self, "limit_bottom", limit_bottom + int(view.y), seconds)


## 지금 화면에 보이는 곳
func seen() -> Rect2:
	var view := get_viewport_rect().size
	return Rect2(get_screen_center_position() - view * 0.5, view)
