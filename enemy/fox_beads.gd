class_name FoxBeads
extends Node2D
## 구미호가 뱉는 여우구슬. 붉은 길로 미리 알린 뒤, 그 길을 따라서만 난다. 길 밖에 선 사람은 스치지 않는다.

const BEAD := preload("res://enemy/gumiho_bead.png")
const SHADOW := preload("res://player/shadow.png")
## 그림에서 구슬의 가운데와, 지름 26픽셀로 보이게 하는 그림 크기
const HEART := Vector2(0.68, 0.5)
const SIZE := 80.0
const RADIUS := 13.0
## 바닥에서 떠서 나는 높이와, 그 높이까지 내려오는 거리
const HIGH := 32.0
const SINK := 110.0
## 남은 길을 옅게 보이는 정도
const TRACE := 0.34
const FADE_SECONDS := 0.16


class Bead:
	var at: Vector2      # 바닥의 자리
	var way: Vector2
	var gone := 0.0
	var long: float
	var from_high: float


var live: Array[Bead] = []
## 길의 폭
var wide := 40.0

var _speed := 0.0
var _mouth := Vector2.ZERO
var _brewing := 0.0
var _clock := 0.0
var _player: Player
var _road := Node2D.new()
## 길 밑에 까는 종이색. 먹물 위에서도 길이 끊겨 보이지 않는다.
var _under := Node2D.new()


func _init(player: Player) -> void:
	_player = player
	z_index = 3
	_road.z_index = -3      # 바닥에 깔린다
	_road.draw.connect(_draw_roads.bind(_road, TRACE))
	add_child(_road)
	_under.show_behind_parent = true
	_under.material = ShaderMaterial.new()
	(_under.material as ShaderMaterial).shader = Omens.UNDER
	_under.draw.connect(_draw_roads.bind(_under, 0.8))
	_road.add_child(_under)


## 입에 구슬이 맺힌다. part(0~1)만큼 자랐다.
func brew(mouth: Vector2, part: float) -> void:
	_mouth = mouth
	_brewing = part


## from(바닥)에서 ways 쪽으로 하나씩 난다. high는 입의 높이
func fire(from: Vector2, ways: Array[Vector2], long: float, speed: float, high: float) -> void:
	_brewing = 0.0
	_speed = speed
	for way in ways:
		var bead := Bead.new()
		bead.at = from
		bead.way = way
		bead.long = long
		bead.from_high = high
		live.append(bead)


func clear() -> void:
	_brewing = 0.0
	live.clear()
	_redraw()


func _physics_process(delta: float) -> void:
	_clock += delta
	if live.is_empty() and _brewing <= 0.0:
		return
	for i in range(live.size() - 1, -1, -1):
		var bead := live[i]
		bead.at += bead.way * _speed * delta
		bead.gone += _speed * delta
		if bead.gone > bead.long:
			live.remove_at(i)
		elif _hits(bead) and not _player.safe() and not _player.fallen():
			_player.touched(bead.at - bead.way * 20.0)
			live.remove_at(i)
	_redraw()


## 구슬에 닿았고, 또 길 안에 서 있는가
func _hits(bead: Bead) -> bool:
	var gap := (_player.global_position - bead.at).rotated(-bead.way.angle())
	return absf(gap.x) < RADIUS + Player.RADIUS and absf(gap.y) < wide * 0.5


func _redraw() -> void:
	queue_redraw()
	_road.queue_redraw()
	_under.queue_redraw()


## 구슬이 앞으로 지나갈 길
func _draw_roads(on: Node2D, thick: float) -> void:
	var whole := Omens.PATH.get_size()
	var tall := wide / Omens.PATH_FULL
	for bead in live:
		var part := bead.gone / bead.long
		on.draw_set_transform(bead.at, bead.way.angle())
		on.draw_texture_rect_region(Omens.PATH, Rect2(0, -tall * 0.5, bead.long - bead.gone, tall), Rect2(whole.x * part, 0, whole.x * (1.0 - part), whole.y), Color(1, 1, 1, thick))


func _draw() -> void:
	for bead in live:
		var high := lerpf(bead.from_high, HIGH, minf(bead.gone / SINK, 1.0))
		var faint := clampf((bead.long - bead.gone) / _speed / FADE_SECONDS, 0.0, 1.0)
		draw_set_transform(bead.at)
		draw_texture_rect(SHADOW, Rect2(-18, -6, 36, 12), false, Color(1, 1, 1, 0.7 * faint))
		_ball(bead.at + Vector2(0, -high), bead.way.angle(), 1.0 + 0.05 * sin(_clock * 17.0 + bead.at.x), faint)
	if _brewing > 0.0:
		_ball(_mouth, 0.0, ease(_brewing, 0.6) * (1.0 + 0.08 * sin(_clock * 24.0)), 1.0, true)
	draw_set_transform(Vector2.ZERO)


## still이면 꼬리 없이 구슬만 그린다.
func _ball(at: Vector2, turn: float, grown: float, faint: float, still := false) -> void:
	var size := SIZE * grown
	draw_set_transform(at, turn)
	if still:
		var side := BEAD.get_width()
		var half := 0.18
		draw_texture_rect_region(BEAD, Rect2(-size * half, -size * half, size * half * 2.0, size * half * 2.0), Rect2((HEART.x - half) * side, (HEART.y - half) * side, half * 2.0 * side, half * 2.0 * side))
	else:
		draw_texture_rect(BEAD, Rect2(-HEART * size, Vector2.ONE * size), false, Color(1, 1, 1, faint))
