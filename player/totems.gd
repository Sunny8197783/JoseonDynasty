class_name Totems
extends Node2D
## 장승 세우기. 가까운 귀신 떼 가운데에 장승을 내리꽂는다.

signal pounded(strength: float)

## 한꺼번에 셋까지. 앞서 세운 것이 사라지기 전에 또 세울 수 있어 두 벌을 둔다.
const KEPT := 6
const REACH := 360.0
const STAY := 3.7
const APART := 170.0
## 보스를 노릴 때는 이만큼 비켜 서서 보스의 몸짓을 가리지 않는다. 울림은 그래도 닿는다.
const BESIDE := 100.0

## 익힌 단계의 세기. 아직 익히지 않았으면 null
var step: GrowthStep
var seek_any := Callable()
## 보스의 자리를 돌려주는 함수. 없으면 INF
var seek_boss := Callable()
var posts: Array[Totem] = []
## 깨달음이 세우는 법을 바꿀 때 끼우는 함수. (자리, 크기, 한 방, 늦게 서는 시간)을 받는다. 비어 있으면 하나씩 세운다.
var stand := Callable()

var _until := 0.5
var _next := 0
var _voice := AudioStreamPlayer.new()


func _init() -> void:
	for i in KEPT:
		var post := Totem.new()
		post.pounded.connect(_on_pounded)
		add_child(post)
		posts.append(post)
	_voice.stream = preload("res://player/sound/totem.wav")
	_voice.max_polyphony = 3
	add_child(_voice)


func use(ink: InkMarks) -> void:
	for post in posts:
		post.ink = ink


func tend(at: Vector2, damage: float, delta: float) -> void:
	if not step:
		return
	for post in posts:
		post.clear_view(at, delta)
	_until -= delta
	if _until > 0.0:
		return
	var picked: Array[Vector2] = []
	for mark: Vector2 in seek_any.call(at, REACH):
		if picked.size() < step.count and picked.all(func(other: Vector2) -> bool: return other.distance_to(mark) > APART):
			picked.append(mark)
	if picked.is_empty():
		return
	_until = step.every
	for i in picked.size():
		if stand.is_valid():
			stand.call(picked[i], step.size, damage * step.force, i * 0.18)
			continue
		posts[_next].plant(_beside(picked[i], at), step.size, STAY, damage * step.force, i * 0.18)
		_next = (_next + 1) % KEPT


## 보스라면 주인공에게서 먼 쪽 옆으로 비킨 자리
func _beside(mark: Vector2, hero: Vector2) -> Vector2:
	if not seek_boss.is_valid() or mark != seek_boss.call():
		return mark
	return mark + Vector2(BESIDE if mark.x >= hero.x else -BESIDE, 0.0)


func _on_pounded(strength: float) -> void:
	_voice.volume_db = -7.0 if strength > 0.0 else -17.0
	_voice.pitch_scale = randf_range(0.92, 1.06)
	_voice.play()
	if strength > 0.0:
		pounded.emit(strength)
