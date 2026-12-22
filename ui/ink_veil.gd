class_name InkVeil
extends ColorRect
## 화면을 덮는 먹. 시작할 때 걷히고, 맞으면 가장자리가 물들고, 쓰러지면 주인공만 남기고 덮는다.

const CLOSED := -160.0
## 쓰러진 주인공 둘레에 남기는 빈 종이의 반지름
const AROUND_FALLEN := 165.0
## 마지막 한 번 남았을 때 화면 네 귀퉁이가 물드는 정도
const LAST_LIFE := 760.0
const GLOW := 0.62

## 처음 걷힌 적이 있는가
var opened := false

var _look: ShaderMaterial
var _tween: Tween
## 다 걷혔을 때의 반지름. 주인공이 어디에 서 있든 먼 귀퉁이까지 걷히게 창 크기에 맞춘다.
var _open := 1600.0
## 마지막 목숨이라 귀퉁이가 물들어 있는가
var _tinted := false
## 쓰러졌거나 판을 닫아서 덮는 중인가
var _covering := false


func _ready() -> void:
	_look = material
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.seed = 4
	var blot := NoiseTexture2D.new()
	blot.width = 256
	blot.height = 256
	blot.seamless = true
	blot.noise = noise
	_look.set_shader_parameter(&"blot", blot)
	resized.connect(_fit)
	_fit()


func _fit() -> void:
	_look.set_shader_parameter(&"size", size)
	_open = size.length() + 130.0
	if opened and not _tinted and not _covering and not (_tween and _tween.is_running()):
		_set_hole(_open)


func put(at: Vector2) -> void:
	_look.set_shader_parameter(&"center", at)


## 새 판이 열린다.
func open() -> void:
	opened = true
	_set_edge(18.0, 1.0)
	_move(CLOSED, _open, 0.9, Tween.EASE_IN)


## 맞은 순간 가장자리가 확 물들었다 돌아온다. last면 네 귀퉁이가 계속 물들어 있다.
func wince(last: bool) -> void:
	_tinted = last
	_set_edge(330.0, GLOW)
	_move(430.0, LAST_LIFE if last else 1000.0, 0.55, Tween.EASE_OUT)
	_tween.tween_method(_set_hole, LAST_LIFE if last else 1000.0, LAST_LIFE if last else _open, 0.1)


## 숨을 돌려 귀퉁이의 먹이 걷힌다.
func calm() -> void:
	if not _tinted:
		return
	_tinted = false
	_move(LAST_LIFE, _open, 0.8, Tween.EASE_IN)


func close_around() -> void:
	_covering = true
	_set_edge(18.0, 1.0)
	_move(1000.0, AROUND_FALLEN, 1.3, Tween.EASE_OUT)


## 판을 닫는다. 쓰러진 뒤면 남은 빈자리부터, 새벽을 본 뒤면 화면 끝부터 덮는다.
func shut(from_open := false) -> Signal:
	_covering = true
	_set_edge(18.0, 1.0)
	_move(_open if from_open else AROUND_FALLEN, CLOSED, 0.35, Tween.EASE_IN)
	_tween.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)      # 멈춘 채로 떠날 때도 덮인다
	return _tween.finished


func _set_edge(soft: float, strength: float) -> void:
	_look.set_shader_parameter(&"soft", soft)
	_look.set_shader_parameter(&"strength", strength)


func _move(from: float, to: float, seconds: float, how: Tween.EaseType) -> void:
	if _tween:
		_tween.kill()
	_set_hole(from)
	_tween = create_tween().set_ignore_time_scale().set_trans(Tween.TRANS_CUBIC).set_ease(how)
	_tween.tween_method(_set_hole, from, to, seconds)


func _set_hole(hole: float) -> void:
	_look.set_shader_parameter(&"hole", hole)
