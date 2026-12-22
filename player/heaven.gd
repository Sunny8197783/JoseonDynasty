class_name Heaven
extends Node2D
## 천벌. 둘레의 귀신들 머리 위에서 벼락이 떨어진다. 주인공에게서 나가지 않으므로 등 뒤나 멀리 있는 귀신도 맞는다.

## 무당이 끝까지 익히면 반 초마다 아홉 줄기를 부른다. 적으면 떨어지기 전의 벼락을 끌어다 쓴다.
const KEPT := 28
const REACH := 440.0
const STAGGER := 0.09
## 두 벼락이 이보다 가까이 떨어지지 않는다.
const APART := 95.0

## 익힌 단계의 세기. 아직 익히지 않았으면 null
var step: GrowthStep
## 무당은 방울을 흔들 때 직접 부른다. 저절로 떨어지지는 않는다.
var by_hand := false
## (자리, 거리)를 넣으면 그 안의 귀신들 자리를 뒤섞어 돌려주는 함수
var seek_any := Callable()
var bolts: Array[Bolt] = []

var _until := 0.6
var _next := 0
var _voice := AudioStreamPlayer.new()


func _init() -> void:
	for i in KEPT:
		var bolt := Bolt.new()
		bolt.landed.connect(_on_landed)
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
	var marks: Array[Vector2] = first + (seek_any.call(at, REACH) as Array[Vector2])
	var picked: Array[Vector2] = []
	for mark in marks:
		if picked.size() == count:
			break
		if picked.all(func(other: Vector2) -> bool: return other.distance_to(mark) > APART):
			picked.append(mark)
	for i in picked.size():
		var bolt := bolts[_next]
		_next = (_next + 1) % KEPT
		bolt.damage = damage
		bolt.fall(picked[i], size, i * STAGGER)
	return not picked.is_empty()


func _on_landed() -> void:
	_voice.pitch_scale = randf_range(0.9, 1.12)
	_voice.play()
