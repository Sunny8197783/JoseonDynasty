class_name Souls
extends Node2D
## 귀신이 쓰러진 자리에 남는 넋불. 가까이 가면 빨려 와서 경험치가 된다. 노드를 만들지 않고 한꺼번에 그린다.

const PICTURE := preload("res://growth/soul.png")
const MOST := 300
const SIZE := 44.0
## 값이 큰 넋불은 크게 보인다. 이 값이 보통 크기다.
const USUAL_WORTH := 0.5
const BIGGEST := 2.1
## 이 안에 들면 주인공에게 빨려 온다. 닿으면 얻는다.
const PULL := 150.0
const TOUCH := 22.0
## 처음에 살짝 물러났다가 점점 빨라진다.
const RECOIL := -170.0
const HASTE := 1500.0
const APPEAR := 0.3
## 잇따라 주우면 소리가 조금씩 높아진다.
const STREAK_SECONDS := 0.7
const STREAK_MOST := 9

@export var player: Player
@export var ghosts: GhostPack
@export var growth: Growth

var _spots := PackedVector2Array()
var _worths := PackedFloat32Array()
var _ages := PackedFloat32Array()
## 빨려 오는 빠르기. 아직 가만히 있으면 INF
var _speeds := PackedFloat32Array()
var _streak := 0
var _since_pick := 9.0

@onready var _pick: AudioStreamPlayer = $Pick


func _ready() -> void:
	ghosts.fell.connect(drop)
	_pick.process_mode = PROCESS_MODE_ALWAYS      # 레벨이 올라 카드가 펼쳐져도 소리는 끝까지 난다


func drop(at: Vector2, worth: float) -> void:
	if _spots.size() >= MOST:      # 너무 많으면 있던 넋불에 얹는다
		_worths[randi() % MOST] += worth
		return
	_spots.append(at)
	_worths.append(worth)
	_ages.append(0.0)
	_speeds.append(INF)


## 새벽이 왔다. 남은 넋불도 스러진다.
func fade_away() -> void:
	set_physics_process(false)
	create_tween().tween_property(self, "modulate:a", 0.0, 1.2)


## 남은 넋불을 모두 부른다(마지막 보스를 만나기 전). 멀리 있는 것일수록 빨리 온다.
func call_all() -> void:
	for i in _spots.size():
		if _speeds[i] == INF:
			_speeds[i] = RECOIL + _spots[i].distance_to(player.global_position) * 0.8


## 가장 가까운 넋불의 자리. 없으면 from 그대로
func nearest(from: Vector2) -> Vector2:
	var best := from
	for spot in _spots:
		if best == from or from.distance_squared_to(spot) < from.distance_squared_to(best):
			best = spot
	return best


func _physics_process(delta: float) -> void:
	_since_pick += delta
	var heart := player.global_position + Vector2(0, -24)
	var gathered := 0.0
	for i in range(_spots.size() - 1, -1, -1):
		_ages[i] += delta
		var far := _spots[i].distance_to(heart)
		if _speeds[i] == INF:
			if far < PULL * player.arsenal.stats.of(Stats.Kind.PULL) and _ages[i] > APPEAR and not player.fallen():
				_speeds[i] = RECOIL
			continue
		_speeds[i] += HASTE * delta
		var step := _speeds[i] * delta
		if far < TOUCH or far < step:
			gathered += _worths[i]
			_forget(i)
		else:
			_spots[i] += _spots[i].direction_to(heart) * step
	queue_redraw()
	if gathered > 0.0:
		_ring()
		growth.gain(gathered)


func _ring() -> void:
	_streak = mini(_streak + 1, STREAK_MOST) if _since_pick < STREAK_SECONDS else 0
	_since_pick = 0.0
	_pick.pitch_scale = pow(2.0, _streak / 12.0)
	_pick.play()


## 맨 뒤의 것을 빈자리로 옮긴다.
func _forget(i: int) -> void:
	var last := _spots.size() - 1
	_spots[i] = _spots[last]
	_worths[i] = _worths[last]
	_ages[i] = _ages[last]
	_speeds[i] = _speeds[last]
	_spots.resize(last)
	_worths.resize(last)
	_ages.resize(last)
	_speeds.resize(last)


func _draw() -> void:
	for i in _spots.size():
		var grown := ease(clampf(_ages[i] / APPEAR, 0.0, 1.0), 0.4)
		var beat := _ages[i] * 5.0
		var big := minf(pow(_worths[i] / USUAL_WORTH, 0.33), BIGGEST)
		var size := SIZE * big * grown * Vector2(1.0 + 0.06 * sin(beat * 1.3), 1.0 + 0.10 * sin(beat))
		var at := _spots[i] + Vector2(0, -14.0 - 3.0 * sin(beat * 0.6))
		draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(0.16 * sin(beat * 0.8), 1.0), at))      # 불꽃 끝이 흔들린다
		draw_texture_rect(PICTURE, Rect2(-size.x * 0.5, -size.y * 0.75, size.x, size.y), false)
