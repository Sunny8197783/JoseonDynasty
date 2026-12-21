class_name Run
extends CanvasLayer
## 한 판의 처음과 끝, 그리고 화면 표시. 쓰러지면 먹이 덮이고, 아무 때나 바로 다시 시작한다.

## 쓰러지고 나서 먹이 덮이기까지, 글씨가 나오기까지의 시간
const VEIL_AFTER := 0.75
const WORDS_AFTER := 1.5
## 한 번에 펼치는 카드 수와, 고르고 돌아온 뒤 맞지 않는 시간
const OFFER := 3
const SHELTER := 0.9
## 조작 안내가 떠 있는 시간
const HINT_SECONDS := 7.0

## 조작 안내는 게임을 켜고 첫 판에만 보인다.
static var _hint_seen := false

@export var player: Player
@export var ghosts: GhostPack
@export var camera: FollowCamera
@export var growth: Growth

## 이번 판에 버틴 시간(초)
var seconds := 0.0

var _over := false
var _can_retry := false
var _levels_waiting := 0
var _shown_second := -1
var _shown_felled := -1

@onready var _veil: InkVeil = $Veil
@onready var _hud: Control = $Hud
@onready var _portrait: TextureRect = $Hud/Portrait
@onready var _life: LifeBar = $Hud/Life
@onready var _time: Label = $Hud/Time
@onready var _felled: Label = $Hud/Felled
@onready var _line: GrowthBar = $Hud/Growth
@onready var _level: Label = $Hud/Level
@onready var _cards: Cards = $Cards
@onready var _hint: Label = $Hint
@onready var _ending: Control = $Ending
@onready var _result: Label = $Ending/Result


func _ready() -> void:
	_life.fill(player.health.most, player.health.left)
	player.health.lost.connect(_on_lost)
	player.health.mended.connect(_on_mended)
	player.health.emptied.connect(_on_emptied)
	growth.gained.connect(func(filled: float) -> void: _line.fill(growth.level, filled))
	growth.leveled.connect(_on_leveled)
	_cards.chosen.connect(_on_chosen)
	_ending.hide()
	_hint.visible = not _hint_seen
	_hint_seen = true
	for shown: CanvasItem in [_hud, _hint]:      # 먹이 걷힌 뒤에 나타난다
		shown.modulate.a = 0.0
		_fade(shown, 1.0, 0.4, 0.7)
	get_tree().create_timer(HINT_SECONDS).timeout.connect(_fade.bind(_hint, 0.0, 0.8))
	_veil.put.call_deferred(_player_on_screen())
	_veil.open()


func _process(delta: float) -> void:
	if not _over:
		seconds += delta
	else:
		_veil.put(_player_on_screen())
	if int(seconds) != _shown_second:
		_shown_second = int(seconds)
		_time.text = "%d:%02d" % [_shown_second / 60, _shown_second % 60]
	if ghosts.felled != _shown_felled:
		_shown_felled = ghosts.felled
		_felled.text = str(_shown_felled)


func _unhandled_input(event: InputEvent) -> void:
	if _can_retry and event.is_action_pressed(&"again"):
		_can_retry = false
		_fade(_ending, 0.0, 0.2)
		await _veil.shut()
		get_tree().reload_current_scene()


## 레벨이 올랐다. 싸움을 멈추고 카드를 펼친다.
func _on_leveled(level: int) -> void:
	_level.text = "레벨 %d" % level
	_levels_waiting += 1
	if not get_tree().paused:
		_open_cards()


func _open_cards() -> void:
	var offer := growth.offer(OFFER)
	if offer.is_empty():      # 다 익혔다
		_levels_waiting = 0
		return
	get_tree().paused = true
	_time.hide()      # 카드 제목과 겹치지 않게
	_cards.open(offer, growth.taken)


func _on_chosen(upgrade: Upgrade) -> void:
	get_tree().paused = false
	growth.learn(upgrade)
	_levels_waiting -= 1
	if _levels_waiting > 0:
		_open_cards()
	if get_tree().paused:      # 카드가 또 펼쳐졌다
		return
	_time.show()
	player.shelter(SHELTER)
	ghosts.burst()


## 카드를 고를 차례인가
func choosing() -> bool:
	return _cards.waiting()


## 다시 시작할 수 있는가
func waiting() -> bool:
	return _can_retry


func _on_lost(left: int) -> void:
	_life.lose(left)
	var shake := create_tween()      # 얼굴이 움찔한다
	for turn: float in [-0.16, 0.12, -0.06, 0.0]:
		shake.tween_property(_portrait, "rotation", turn, 0.06)
	if left > 0:
		_veil.put(get_viewport().get_visible_rect().size * 0.5)
		_veil.wince(left == 1)


func _on_mended(left: int) -> void:
	_life.mend(left)
	_veil.calm()


func _on_emptied() -> void:
	_over = true
	camera.close_in(1.6)
	await get_tree().create_timer(VEIL_AFTER, true, false, true).timeout
	_veil.close_around()
	_fade(_hud, 0.0, 0.5)
	_fade(_hint, 0.0, 0.3)
	await get_tree().create_timer(WORDS_AFTER - VEIL_AFTER, true, false, true).timeout
	_result.text = "버틴 시간  %s        벤 귀신  %d" % [_time.text, ghosts.felled]
	_ending.modulate.a = 0.0
	_ending.show()
	_fade(_ending, 1.0, 0.6)
	_can_retry = true


func _player_on_screen() -> Vector2:
	return player.get_global_transform_with_canvas() * Vector2(0, -18)


func _fade(what: CanvasItem, to: float, how_long: float, after := 0.0) -> void:
	create_tween().set_ignore_time_scale().tween_property(what, "modulate:a", to, how_long).set_delay(after)
