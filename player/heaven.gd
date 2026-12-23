class_name Heaven
extends Node2D
## 천벌. 둘레의 귀신들 머리 위에서 벼락이 떨어진다. 주인공에게서 나가지 않으므로 등 뒤나 멀리 있는 귀신도 맞는다.

## 무당이 끝까지 익히면 반 초마다 아홉 줄기를 부른다. 적으면 떨어지기 전의 벼락을 끌어다 쓴다.
const KEPT := 28
const REACH := 440.0
const STAGGER := 0.09
## 두 벼락이 이보다 가까이 떨어지지 않는다.
const APART := 95.0
## 칠 귀신이 모자라면 남은 줄기 하나마다 이만큼 힘이 모인다(보스와 단둘일 때).
const GATHERED := 0.45

## 벼락 한 줄기가 at에 떨어졌다. 한꺼번에 부른 벼락은 cast가 같다.
signal landed(at: Vector2, cast: int)

## 익힌 단계의 세기. 아직 익히지 않았으면 null
var step: GrowthStep
## 무당은 방울을 흔들 때 직접 부른다. 저절로 떨어지지는 않는다.
var by_hand := false
## (자리, 거리)를 넣으면 그 안의 귀신들 자리를 뒤섞어 돌려주는 함수
var seek_any := Callable()
## (자리, 거리)를 넣으면 먼저 노릴 귀신들(먹물을 밟은)의 자리를 돌려주는 함수
var seek_first := Callable()
var bolts: Array[Bolt] = []
## 몇 번째로 부르는가
var cast := 0

var _until := 0.6
var _next := 0
var _voice := AudioStreamPlayer.new()


func _init() -> void:
	for i in KEPT:
		var bolt := Bolt.new()
		bolt.landed.connect(_on_landed.bind(bolt))
		add_child(bolt)
		bolts.append(bolt)
	_voice.stream = preload("res://player/sound/thunder.wav")
	_voice.volume_db = -9.0
	_voice.max_polyphony = 3
	add_child(_voice)


func tend(at: Vector2, damage: float, delta: float) -> void:
	if not step or by_hand:
		return
	_until -= delta
	if _until <= 0.0 and call_down(at, step.count, damage * step.force, step.size):
		_until = step.every


## 벼락을 count줄기까지 부른다. first에 적힌 자리부터 치고 나머지는 아무 귀신에게나. 칠 귀신이 없으면 false
func call_down(at: Vector2, count: int, damage: float, size: float, first: Array[Vector2] = []) -> bool:
	var marks: Array[Vector2] = []
	if seek_first.is_valid():
		marks += seek_first.call(at, REACH) as Array[Vector2]
	marks += first + (seek_any.call(at, REACH) as Array[Vector2])
	var picked: Array[Vector2] = []
	for mark in marks:
		if picked.size() == count:
			break
		if picked.all(func(other: Vector2) -> bool: return other.distance_to(mark) > APART):
			picked.append(mark)
	cast += 1
	if not picked.is_empty():
		damage *= 1.0 + GATHERED * (count - picked.size()) / picked.size()
	for i in picked.size():
		var bolt := bolts[_next]
		_next = (_next + 1) % KEPT
		bolt.damage = damage
		bolt.swing = cast
		bolt.cast = cast
		bolt.fall(picked[i], size, i * STAGGER)
	return not picked.is_empty()


func _on_landed(bolt: Bolt) -> void:
	landed.emit(bolt.global_position, bolt.cast)
	_voice.pitch_scale = randf_range(0.9, 1.12)
	_voice.play()
