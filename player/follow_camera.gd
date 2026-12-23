class_name FollowCamera
extends Camera2D
## 주인공을 부드럽게 따라가고, 맵 끝에서는 멈춰 선다.

const FOLLOW := 9.0
## 싸울 때 보는 배수. 작을수록 멀리서 넓게 본다.
const FIGHT := 0.85
## 쓰러졌을 때 확대하는 배수
const CLOSE := 1.35
## 메인 화면에서 주인공을 크게 보는 배수
const PORTRAIT := 2.4
## 주인공 발에서 화면 가운데까지
const HOME := Vector2(0, -30)
## 보스 쪽으로 기울어 볼 때, 보스까지의 거리에서 기우는 몫과 따라가는 빠르기. 천천히 기울어 어지럽지 않다.
const LEAN := 0.42
const LEAN_SPEED := 2.0

@export var arena: Arena

## 기울지 않았을 때 보는 자리. 올려다보기와 물러나기는 이것을 움직인다.
var gaze := HOME:
	set(to):
		gaze = to
		position = gaze + _lean

var _lean := Vector2.ZERO
var _back: Tween


func _ready() -> void:
	process_callback = Camera2D.CAMERA2D_PROCESS_PHYSICS
	_stop_at_edges()
	zoom = Vector2.ONE * FIGHT
	position_smoothing_enabled = true
	position_smoothing_speed = FOLLOW
	reset_smoothing()
	arena.changed.connect(_on_changed)


func _stop_at_edges() -> void:
	var limit := arena.view_limit()
	limit_left = int(limit.position.x)
	limit_top = int(limit.position.y)
	limit_right = int(limit.end.x)
	limit_bottom = int(limit.end.y)


## 다른 싸움터로 바뀌었다. 멈춤선을 다시 재고 그 싸움터에 맞춰 본다.
func _on_changed() -> void:
	if _back:
		_back.kill()
	_stop_at_edges()
	zoom = Vector2.ONE * arena.field.zoom
	_lean = Vector2.ZERO
	gaze = arena.field.gaze
	reset_smoothing()


## gap(주인공에게서 보스까지) 쪽으로 많아야 most만큼 기울어, 둘이 함께 보이게 한다.
func lean_to(gap: Vector2, most: float, delta: float) -> void:
	_lean = _lean.lerp((gap * LEAN).limit_length(most), 1.0 - exp(-LEAN_SPEED * delta))
	position = gaze + _lean


## 위쪽 먼 곳을 above만큼 올려다보다가, after초 뒤 seconds 동안 주인공에게 돌아온다.
func look_up(above: float, seconds: float, after: float) -> void:
	var home := arena.field.gaze if arena.field else HOME
	if _back:
		_back.kill()
	gaze = home + Vector2(0.0, -above)
	reset_smoothing()
	_back = create_tween().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_back.tween_property(self, "gaze", home, seconds).set_delay(after)


## 주인공을 크게 보며, 발이 화면의 at에 오게 한다.
func look_close(at: Vector2) -> void:
	zoom = Vector2.ONE * PORTRAIT
	gaze = (get_viewport_rect().size * 0.5 - at) / PORTRAIT
	reset_smoothing()


## 싸우는 자리로 물러난다.
func pull_back(seconds: float, after: float) -> void:
	_back = create_tween().set_parallel().set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_IN_OUT)
	_back.tween_property(self, "zoom", Vector2.ONE * FIGHT, seconds).set_delay(after)
	_back.tween_property(self, "gaze", HOME, seconds).set_delay(after)


## 물러나는 중이면 바로 자리에 선다.
func arrive() -> void:
	if _back:
		_back.kill()
	zoom = Vector2.ONE * FIGHT
	gaze = HOME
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
	var view := get_viewport_rect().size / zoom
	return Rect2(get_screen_center_position() - view * 0.5, view)
