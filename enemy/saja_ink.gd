class_name SajaInk
extends Node2D
## 저승사자가 바닥에 부리는 먹: 번지는 먹물 웅덩이와, 그 속에서 솟아 움켜쥐는 먹 손

const POOL := preload("res://enemy/saja_pool.png")
const HANDS: Array[Texture2D] = [preload("res://enemy/saja_hand1.png"), preload("res://enemy/saja_hand2.png"), preload("res://enemy/saja_hand3.png")]
## 손 그림의 크기와, 그림에서 손이 솟는 먹물의 가운데 높이(0~1)
const HAND := 176.0
const WRIST := 0.90
## 드나드는 손의 밑동을 덮는 먹물의 크기
const COVER := Vector2(112, 40)
## 손이 다 솟는 때, 오므리기 시작하는 때, 다 움켜쥐는 때, 가라앉기 시작하는 때, 사라지는 때
const RISEN := 0.09
const CURL := 0.30
const SHUT := 0.38
const SINK := 0.58
const HAND_SECONDS := 0.86
## 웅덩이가 번지는 시간과 마르는 시간
const SPREAD := 0.28
const DRY := 0.7


class Pool:
	var at: Vector2
	var wide: float
	var seconds: float
	var age := 0.0


class Hand:
	var at: Vector2
	var side := 1.0
	var age := 0.0


var _pools: Array[Pool] = []
var _hands: Array[Hand] = []
var _front := Node2D.new()


func _init() -> void:
	_front.z_index = 3
	_front.draw.connect(_draw_hands)
	add_child(_front)


## 먹물이 번졌다가 seconds 뒤부터 마른다.
func spill(at: Vector2, wide: float, seconds: float) -> void:
	var pool := Pool.new()
	pool.at = at
	pool.wide = wide
	pool.seconds = seconds
	_pools.append(pool)


func grab(at: Vector2) -> void:
	var hand := Hand.new()
	hand.at = at
	hand.side = 1.0 if randf() < 0.5 else -1.0
	_hands.append(hand)
	spill(at, 150.0, 0.5)


func busy() -> bool:
	return not (_pools.is_empty() and _hands.is_empty())


func _physics_process(delta: float) -> void:
	if not busy():
		return
	for i in range(_pools.size() - 1, -1, -1):
		_pools[i].age += delta
		if _pools[i].age > _pools[i].seconds + DRY:
			_pools.remove_at(i)
	for i in range(_hands.size() - 1, -1, -1):
		_hands[i].age += delta
		if _hands[i].age > HAND_SECONDS:
			_hands.remove_at(i)
	queue_redraw()
	_front.queue_redraw()


func _draw() -> void:
	var tall := float(POOL.get_height()) / POOL.get_width()
	for pool in _pools:
		var size := Vector2(1.0, tall) * pool.wide * ease(minf(pool.age / SPREAD, 1.0), 0.4)
		draw_texture_rect(POOL, Rect2(pool.at - size * 0.5, size), false, Color(1, 1, 1, 0.92 * (1.0 - smoothstep(0.0, DRY, pool.age - pool.seconds))))


## 솟고 가라앉는 동안에는 아래를 잘라 그려, 먹물 속으로 드나드는 것처럼 보인다.
func _draw_hands() -> void:
	for hand in _hands:
		var t := hand.age
		var up := 1.0
		if t < RISEN:
			up = ease(t / RISEN, 0.5)
		elif t > SINK:
			up = 1.0 - ease((t - SINK) / (HAND_SECONDS - SINK), 1.8)
		var picture := HANDS[0 if t < CURL else 1 if t < SHUT else 2]
		var side := float(picture.get_width())
		var size := HAND * (1.0 + 0.10 * clampf(1.0 - absf(t - RISEN) / 0.08, 0.0, 1.0))
		var shown := up if up < 1.0 else 1.0 / WRIST      # 다 솟으면 그림 밑동의 먹물까지 보인다
		_front.draw_set_transform(hand.at + Vector2(0, 8), 0.0, Vector2(hand.side, 1.0))
		_front.draw_texture_rect_region(picture, Rect2(-size * 0.5, -size * WRIST * up, size, size * WRIST * shown), Rect2(0, 0, side, side * WRIST * shown))
		if up < 1.0:      # 잘린 밑동을 먹물로 덮는다
			_front.draw_texture_rect(POOL, Rect2(-COVER * 0.5, COVER), false)
	_front.draw_set_transform(Vector2.ZERO)
