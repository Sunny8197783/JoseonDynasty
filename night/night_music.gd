class_name NightMusic
extends Node
## 밤의 장단. 굿거리 위에 자진모리와 휘모리를 겹쳐, 신명이 오를수록 북이 잦아진다. 셋은 길이와 박자가 같아 함께 틀고 크기만 바꾼다.
## 박자는 소리 장치가 아니라 진짜 시간으로 센다. 그래서 소리 없는 시험에서도 똑같이 돈다.

## 한 박이 지났다.
signal beat(count: int)

const BEAT := 0.6
const SILENT := -60.0
const LOUD := {&"calm": -13.0, &"drive": -14.0, &"rush": -13.0}
const FADE := 26.0
## 카드나 멈춤 화면이 떠 있는 동안 줄이는 크기
const HUSH := -9.0
const DRIVE_FROM := 0.30
## 두억시니와 싸울 때 셋을 모두 이만큼 더 크게 튼다.
const FURY := 2.5

## 보통 / 끊겼다(두억시니가 다가올 때, 쓰러질 때) / 셋이 함께 몰아친다(두억시니와 싸울 때)
enum Mood { USUAL, CUT, RAGE }

@export var joy: Joy
@export var night: Night
@export var player: Player

var _clock := 0.0
var _count := 0
var _playing := false
var _mood := Mood.USUAL

@onready var _layers := {&"calm": $Calm as AudioStreamPlayer, &"drive": $Drive as AudioStreamPlayer, &"rush": $Rush as AudioStreamPlayer}


func _ready() -> void:
	process_mode = PROCESS_MODE_ALWAYS
	for layer: AudioStreamPlayer in _layers.values():
		(layer.stream as AudioStreamOggVorbis).loop = true
		layer.volume_db = SILENT


## 밤이 열렸다.
func begin() -> void:
	_playing = true
	_clock = 0.0
	for layer: AudioStreamPlayer in _layers.values():
		layer.play()


## 뚝 끊긴다.
func cut() -> void:
	_mood = Mood.CUT
	for layer: AudioStreamPlayer in _layers.values():
		layer.volume_db = SILENT


## 첫 박부터 다시, 셋이 한꺼번에 몰아친다.
func rage() -> void:
	_mood = Mood.RAGE
	_clock = 0.0
	_count = 0
	for which: StringName in _layers:
		_layers[which].volume_db = LOUD[which] + FURY
		_layers[which].play()


func _process(delta: float) -> void:
	if not _playing:
		return
	delta /= maxf(Engine.time_scale, 0.001)
	_clock += delta
	if int(_clock / BEAT) > _count:
		_count = int(_clock / BEAT)
		if not get_tree().paused:
			beat.emit(_count)
	var over := night.over or player.fallen() or _mood == Mood.CUT
	var fury := _mood == Mood.RAGE
	var hush := HUSH if get_tree().paused else 0.0
	if fury:
		hush += FURY
	_blend(&"calm", LOUD.calm if not over else SILENT, hush, delta)
	_blend(&"drive", LOUD.drive if not over and (fury or joy.level > DRIVE_FROM) else SILENT, hush, delta)
	_blend(&"rush", LOUD.rush if not over and (fury or joy.rushing) else SILENT, hush, delta)


func _blend(which: StringName, to: float, hush: float, delta: float) -> void:
	var layer: AudioStreamPlayer = _layers[which]
	layer.volume_db = move_toward(layer.volume_db, to + hush, delta * FADE * (2.0 if to > layer.volume_db else 1.0))
