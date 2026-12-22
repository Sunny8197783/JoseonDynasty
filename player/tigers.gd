class_name Tigers
extends Node2D
## 호랑이 부르기. 때가 되면 화면 한쪽에서 뛰어들어 가까운 귀신이 있는 줄을 가로지른다.

const MOST := 3
const REACH := 420.0
## 화면 밖 이만큼 떨어진 곳에서 나타난다.
const BEYOND := 190.0
const STAGGER := 0.34

## 익힌 단계의 세기. 아직 익히지 않았으면 null
var step: GrowthStep
var seek_any := Callable()
var pack: Array[Tiger] = []

var _until := 0.5
var _voice := AudioStreamPlayer.new()


func _init() -> void:
	for i in MOST:
		var tiger := Tiger.new()
		add_child(tiger)
		pack.append(tiger)
	_voice.stream = preload("res://player/sound/tiger.wav")
	_voice.volume_db = -7.0
	add_child(_voice)


func use(ink: InkMarks) -> void:
	for tiger in pack:
		tiger.ink = ink


func tend(at: Vector2, damage: float, delta: float) -> void:
	if not step:
		return
	_until -= delta
	if _until > 0.0:
		return
	var marks: Array[Vector2] = seek_any.call(at, REACH)
	if marks.is_empty():
		return
	_until = step.every
	_voice.pitch_scale = randf_range(0.93, 1.06)
	_voice.play()
	var middle := get_viewport().get_camera_2d().get_screen_center_position().x      # 맵 끝에서는 주인공이 화면 가운데가 아니다
	var half := get_viewport_rect().size.x * 0.5 + BEYOND
	var side := 1.0 if randf() < 0.5 else -1.0
	for i in step.count:
		var through := marks[i % marks.size()]
		var slope := randf_range(-0.10, 0.10)
		var from := Vector2(middle + half * side, through.y + half * side * slope)
		var to := Vector2(middle - half * side, through.y - half * side * slope)
		pack[i].damage = damage * step.force
		pack[i].rush(from, to, step.size, i * STAGGER)
		side = -side

