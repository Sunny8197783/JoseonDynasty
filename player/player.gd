class_name Player
extends CharacterBody2D
## 삿갓 무당. 닌자처럼 낮게 달린다. 베기는 저절로 나가며 이동을 막지 않는다.

## 베는 순간
signal slashed

enum State { FREE, SLASH, THROW, HURT, DOWN }

const RUN_SPEED := 270.0
const START := 3600.0
const STOP := 3000.0
## 저절로 베는 간격, 칼자루를 쥐고 움찔하는 시간, 검이 나갔다 들어오는 시간, 찰칵 하는 때, 베기 전체 시간
const SLASH_EVERY := 1.0
const COIL_SECONDS := 0.07
const FLASH_SECONDS := 0.07
const CLICK_AT := 0.30
const SLASH_SECONDS := 0.42
const WAVES := 3
const THROW_SECONDS := 0.17
## 이 거리 안의 가장 가까운 귀신을 벤다. 검기가 닿는 거리와 같다.
const SEEK := 460.0
## 못 던지는 순간에 누른 것을 기억해 두는 시간
const THROW_MEMORY := 0.25
const HURT_SECONDS := 0.26
const KNOCKBACK := 380.0
## 귀신에게 닿는 몸 반지름과, 맞은 뒤 다시 맞지 않는 시간
const RADIUS := 13.0
const SAFE_SECONDS := 1.1
## 밀려날 때 발 끌린 자국을 남기는 간격(픽셀)
const SKID_EVERY := 11.0
const KEYS := {
	&"left": [KEY_A, KEY_LEFT], &"right": [KEY_D, KEY_RIGHT], &"up": [KEY_W, KEY_UP], &"back": [KEY_S, KEY_DOWN],
	&"throw": [KEY_K], &"hurt": [KEY_L], &"down": [KEY_O],
}
const SHADOW := preload("res://player/shadow.png")
const BUTTONS := {&"throw": MOUSE_BUTTON_RIGHT}

## 돌아다닐 맵
@export var arena: Arena

## 지금 귀신을 벨 수 있는 것들(검기와 부적)
var strikes: Array[Strike] = []

## 내 자리를 넣으면 가장 가까운 귀신의 자리를 돌려주는 함수. 없으면 달리는 쪽으로 벤다.
var seek := Callable()

var _state := State.FREE
var _clock := 0.0
var _throw_asked := 0.0
var _aim := Vector2.LEFT
var _until_slash := SLASH_EVERY
var _struck := false
var _clicked := false
var _waves: Array[SwordWave] = []
var _next_wave := 0
var _skid_from := Vector2.ZERO
var _safe := 0.0

@onready var _body: NinjaBody = $Body
@onready var _ribbons: Array[Ribbon] = [$RibbonA, $RibbonB]
@onready var _flash: IaiFlash = $Body/Lean/Flash
@onready var _talisman: Talisman = $Talisman
## 종이에 먹 자국을 남기는 곳
@onready var ink: InkMarks = $Ink


func _ready() -> void:
	motion_mode = MOTION_MODE_FLOATING
	_register_keys()
	_body.stepped.connect(_leave_footprint)
	for ribbon in _ribbons:
		ribbon.reset(_body.knot())
	for i in WAVES:
		var wave := SwordWave.new()
		wave.ink = ink
		add_child(wave)
		_waves.append(wave)
		strikes.append(wave)
	strikes.append(_talisman)


func _draw() -> void:
	draw_texture_rect(SHADOW, Rect2(-54.0, -16.0, 108.0, 34.0), false)


func _physics_process(delta: float) -> void:
	_clock += delta
	_throw_asked -= delta
	_safe -= delta
	var direction := Input.get_vector(&"left", &"right", &"up", &"back")
	_read_actions(direction)
	match _state:
		State.FREE, State.THROW, State.SLASH:
			_run(direction, delta)
			_auto_slash(delta)
			if _state == State.THROW and _clock > THROW_SECONDS:
				_state = State.FREE
		State.HURT:
			velocity = velocity.move_toward(Vector2.ZERO, STOP * 0.75 * delta)
			_skid()
			if _clock > HURT_SECONDS:
				_state = State.FREE
				_body.squash(Vector2(1.05, 0.95))
		State.DOWN:
			_fall(direction, delta)
	move_and_slide()
	var ground := arena.ground()
	position = position.clamp(ground.position, ground.end)
	_body.speed = get_real_velocity().length()
	# 맞은 뒤 잠깐은 먹이 옅어졌다 짙어졌다 한다.
	_body.modulate.a = 1.0 if _safe <= 0.0 or _state == State.HURT else 0.72 + 0.28 * cos(_safe * 28.0)
	_choose_pose()


func _process(delta: float) -> void:
	var moving := get_real_velocity()
	for ribbon in _ribbons:
		ribbon.wind = -moving * 3.2 + Vector2(30.0 if not _body.faces_right() else -30.0, -moving.length() * 0.9)
		ribbon.ground = global_position.y + 2.0
		ribbon.follow(_body.knot(), delta)


func _read_actions(direction: Vector2) -> void:
	if _state == State.DOWN:
		return
	if Input.is_action_just_pressed(&"throw"):
		_throw_asked = THROW_MEMORY
	if Input.is_action_just_pressed(&"down"):
		_enter(State.DOWN)
		velocity = Vector2(_back() * 270.0, 0.0)
	elif Input.is_action_just_pressed(&"hurt"):
		_take_hit(Vector2(_back(), 0.0))
	elif _throw_asked > 0.0 and _can_throw():
		_throw()


## 검이 나갔다 들어오는 짧은 순간만 빼고 언제든 던진다.
func _can_throw() -> bool:
	return _state in [State.FREE, State.THROW] or (_state == State.SLASH and _clock >= COIL_SECONDS + FLASH_SECONDS)


func _run(direction: Vector2, delta: float) -> void:
	velocity = velocity.move_toward(direction * RUN_SPEED, (START if direction else STOP) * delta)
	if direction:
		_aim = direction.normalized()
	# 베는 짧은 순간에는 달리는 쪽이 아니라 벨 귀신을 본다.
	if absf(direction.x) > 0.1 and not (_state == State.SLASH and _clock < CLICK_AT):
		_body.face(direction.x > 0.0)


## 발도. 움찔한 다음 순간 이미 베었고, 몸은 벌써 검집을 쥐고 있다. 베인 자국과 검기만 남는다.
func _auto_slash(delta: float) -> void:
	_until_slash -= delta
	if _state == State.FREE and _until_slash <= 0.0:
		_enter(State.SLASH)
		_until_slash = SLASH_EVERY
		_struck = false
		_clicked = false
		_find_target()
		_body.squash(Vector2(1.07, 0.92), 0.05)
	elif _state != State.SLASH:
		return
	elif not _struck and _clock >= COIL_SECONDS:
		_struck = true
		_find_target()
		slashed.emit()
		_body.squash(Vector2(1.14, 0.94), -0.10)
		_flash.cut()
		_waves[_next_wave].fly(global_position + Vector2(0, -36) + _aim * 50.0, _aim, maxf(velocity.dot(_aim), 0.0))
		_next_wave = (_next_wave + 1) % WAVES
	elif not _clicked and _clock >= CLICK_AT:
		_clicked = true
		_body.squash(Vector2(0.97, 1.03))
		_flash.click()
	elif _clock > SLASH_SECONDS:
		_state = State.FREE


## 가장 가까운 귀신 쪽으로 겨누고 몸을 돌린다.
func _find_target() -> void:
	if not seek.is_valid():
		return
	var gap: Vector2 = seek.call(global_position) - global_position
	if gap.length() < 1.0 or gap.length() > SEEK:
		return
	_aim = gap.normalized()
	if absf(_aim.x) > 0.15:
		_body.face(_aim.x > 0.0, true)


func _throw() -> void:
	_throw_asked = 0.0
	_enter(State.THROW)
	_body.squash(Vector2(1.10, 0.94), -0.13)
	_talisman.fly(global_position + Vector2(-_back() * 48.0, -60.0), -_back())


func _fall(direction: Vector2, delta: float) -> void:
	velocity = velocity.move_toward(Vector2.ZERO, 1300.0 * delta)
	if _clock < 0.30:
		# 뒤로 떠올랐다가 떨어진다.
		_body.position.y = -30.0 * sin(_clock / 0.30 * PI)
		_body.squash(Vector2.ONE, _clock / 0.30 * 0.9)
	elif _body.pose != &"down":
		_body.position.y = 0.0
		_body.take(&"down")
		_body.squash(Vector2(1.18, 0.72))
		ink.thud(global_position + Vector2(0, -4), Vector2(46.0, 12.0))
	elif _clock > 0.8 and direction:
		_state = State.FREE
		_body.squash(Vector2(0.85, 1.15))


## 막 맞아서 잠깐 다시 맞지 않는 동안인가
func safe() -> bool:
	return _safe > 0.0


## 귀신이 닿았다. 닿은 쪽을 보며 반대로 밀려난다.
func touched(from: Vector2) -> void:
	if _safe > 0.0 or _state == State.DOWN:
		return
	var push := from.direction_to(global_position) if from != global_position else Vector2(_back(), 0.0)
	if absf(push.x) > 0.1:
		_body.face(push.x < 0.0)
	_take_hit(push)


## 맞는다. push는 밀려나는 방향이고, 먹도 그쪽으로 뿜어 나간다.
func _take_hit(push: Vector2) -> void:
	_enter(State.HURT)
	_safe = SAFE_SECONDS
	velocity = push * KNOCKBACK
	_skid_from = global_position
	_body.squash(Vector2(0.9, 1.08), 0.22)
	ink.spray(global_position + Vector2(0, -38), push)


## 밀려나는 동안 두 발이 바닥에 끌린 자국
func _skid() -> void:
	if global_position.distance_to(_skid_from) < SKID_EVERY:
		return
	ink.skid(global_position, global_position - _skid_from)
	_skid_from = global_position


## 발이 닿은 자리에 자국을 찍는다. 다리는 옆모습이라 앞뒤 거리는 가로로 움직이는 만큼만 준다.
func _leave_footprint(near: bool, ahead: float) -> void:
	if velocity.length() < 60.0:
		return
	var way := velocity.normalized()
	ink.footprint(global_position + Vector2(way.x * ahead, 0.0), way, near)


func _choose_pose() -> void:
	var moving := velocity.length() > 40.0
	match _state:
		State.FREE:
			if _body.pose == &"run" and not moving:
				_body.squash(Vector2(1.08, 0.93), 0.06)      # 멈출 때 몸이 살짝 뒤로 버틴다
			_body.take(&"run" if moving else &"idle")
		State.THROW:
			_body.take(&"throw_run" if moving else &"throw")
		State.SLASH:
			if _clock >= COIL_SECONDS and _clock < COIL_SECONDS + FLASH_SECONDS:
				_body.take(&"strike_run" if moving else &"strike")
			else:
				_body.take(&"run" if moving else &"ready")
		State.HURT:
			_body.take(&"hurt")
		State.DOWN:
			if _body.pose != &"down":
				_body.take(&"hurt")


func _enter(state: State) -> void:
	_state = state
	_clock = 0.0


## 등 쪽 방향(+1 = 오른쪽)
func _back() -> float:
	return -1.0 if _body.faces_right() else 1.0


func _register_keys() -> void:
	for action: StringName in KEYS:
		InputMap.add_action(action)
		for key: Key in KEYS[action]:
			var event := InputEventKey.new()
			event.physical_keycode = key
			InputMap.action_add_event(action, event)
		if BUTTONS.has(action):
			var click := InputEventMouseButton.new()
			click.button_index = BUTTONS[action]
			InputMap.action_add_event(action, click)
