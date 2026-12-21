class_name Impact
extends Node
## 베는 손맛. 맞는 순간 온 화면이 아주 잠깐 멈추고, 벤 쪽으로 밀리고, 소리가 난다.

const SWINGS: Array[AudioStream] = [preload("res://enemy/sound/swing_1.wav"), preload("res://enemy/sound/swing_2.wav"), preload("res://enemy/sound/swing_3.wav")]
const HITS: Array[AudioStream] = [preload("res://enemy/sound/hit_1.wav"), preload("res://enemy/sound/hit_2.wav"), preload("res://enemy/sound/hit_3.wav")]
const KILLS: Array[AudioStream] = [preload("res://enemy/sound/kill_1.wav"), preload("res://enemy/sound/kill_2.wav"), preload("res://enemy/sound/kill_3.wav")]
const VOICES := 8
## 멈춘 동안의 시간 빠르기와 멈추는 시간(초). 여럿을 한꺼번에 베어도 움직임이 뚝뚝 끊기지 않게 REST만큼 쉰다.
const FROZEN := 0.04
const HIT_STOP := 0.050
const KILL_STOP := 0.085
const HURT_STOP := 0.13
const FALL_STOP := 0.34
const REST := 0.30
## 화면이 밀리는 거리(픽셀), 되돌아오는 빠르기, 떨리는 빠르기
const HIT_KICK := 4.0
const KILL_KICK := 9.0
const HURT_KICK := 17.0
const SETTLE := 15.0
const RATTLE := 62.0
const SOUND_GAP := 0.045

@export var player: Player
@export var ghosts: GhostPack
@export var camera: Camera2D

var _stop := 0.0
var _rest := 0.0
var _kick := Vector2.ZERO
var _since_kick := 1.0
var _since_sound := 1.0
var _voices: Array[AudioStreamPlayer] = []
var _next := 0


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS      # 카드를 고르는 동안에도 멈춘 시간을 되돌리고 소리를 끝까지 낸다
	for i in VOICES:
		var voice := AudioStreamPlayer.new()
		add_child(voice)
		_voices.append(voice)
	if AudioServer.get_bus_effect_count(0) == 0:
		var limiter := AudioEffectHardLimiter.new()      # 여럿을 한꺼번에 베어도 소리가 깨지지 않게
		limiter.ceiling_db = -1.5
		AudioServer.add_bus_effect(0, limiter)
	player.slashed.connect(_on_slashed)
	ghosts.struck.connect(_on_struck)
	player.hurt.connect(_on_hurt)


func _exit_tree() -> void:
	Engine.time_scale = 1.0


func _process(delta: float) -> void:
	var real := delta / Engine.time_scale      # 멈춘 동안에도 흐르는 진짜 시간
	_since_kick += real
	_since_sound += real
	_rest -= real
	if _stop > 0.0:
		_stop -= real
		if _stop <= 0.0:
			Engine.time_scale = 1.0
	var push := (_kick * exp(-_since_kick * SETTLE) * cos(_since_kick * RATTLE)).round()
	camera.offset = -push


func _on_slashed() -> void:
	_play(SWINGS, -13.0)


func _on_struck(aim: Vector2, dead: bool) -> void:
	var strength := KILL_KICK if dead else HIT_KICK
	if strength >= _kick.length() * exp(-_since_kick * SETTLE):
		_kick = aim * strength
		_since_kick = 0.0
	if _rest <= 0.0:
		_stop = KILL_STOP if dead else HIT_STOP
		_rest = REST
		Engine.time_scale = FROZEN
	if dead or _since_sound > SOUND_GAP:
		_since_sound = 0.0
		_play(KILLS if dead else HITS, -6.0 if dead else -8.0)


## 주인공이 맞으면 벨 때보다 크게 멈추고 흔들리고, 소리는 낮고 무겁다.
func _on_hurt(push: Vector2) -> void:
	_kick = push * HURT_KICK
	_since_kick = 0.0
	_stop = FALL_STOP if player.fallen() else HURT_STOP
	_rest = REST
	Engine.time_scale = FROZEN
	_play(KILLS if player.fallen() else HITS, -4.0, 0.62)


func _play(sounds: Array[AudioStream], volume: float, pitch := 1.0) -> void:
	var voice := _voices[_next]
	_next = (_next + 1) % VOICES
	voice.stream = sounds.pick_random()
	voice.volume_db = volume
	voice.pitch_scale = randf_range(0.94, 1.07) * pitch
	voice.play()
