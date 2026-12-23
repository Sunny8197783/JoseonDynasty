class_name SparkChain
extends Strike
## 떨어진 벼락에서 옆 귀신으로 옮겨붙는 번개 한 줄기. 벼락과 같은 그림을 눕혀, 한 마리씩 차례로 이어진다.
## 옮겨붙을 귀신이 없으면 같은 귀신에게 세 번 더 번쩍인다.

const BOLTS: Array[Texture2D] = [preload("res://player/bolt_1.png"), preload("res://player/bolt_2.png"), preload("res://player/bolt_3.png")]
## 벼락 그림의 꼭대기와 끝
const TOP := Vector2(88, 2)
const TIP := Vector2(100, 356)
const FLICKER := 0.05
## 다음 귀신으로 옮겨 가는 데 걸리는 시간과, 끝까지 이어진 뒤 온 줄기가 함께 머무는 시간
const HOP := 0.05
const STAY := 0.22
const LIVE_TICKS := 2
## 같은 귀신에게 다시 번쩍이는 간격
const AGAIN := 0.17
const THICK := 0.95
## 짧은 마디에서도 번개 그림을 이보다 더 누르지 않고, 대신 그림의 끝쪽만 쓴다.
const SQUASH := 0.62
## 거듭 번쩍이는 번개는 보스 몸에서 이만큼 크고, 이만큼 위에서 휘감는다.
const BOSS_BIG := 1.7
const BOSS_UP := Vector2(0, -52)
const INK := Color(0.07, 0.06, 0.075)
const PAPER := Color(0.99, 0.975, 0.93)

## 주인공에게 이만큼 가까이 지나는 줄기는 옅어진다.
const CLEAR := 58.0
const OVER_HERO := 0.22

## 줄기가 몸 위를 지나지 않게 살필 주인공
var hero: Node2D
## 한 마디에서 번개가 닿는 넓이
var reach := 54.0
## 짙기 배수. 붉은 자국이 떠 있으면 낮춘다.
var faint := 1.0

var _marks := PackedVector2Array()
var _age := INF
var _ticks := 0
var _echo := false
var _prey: Ghost
var _hit_at := Vector2.ZERO


func _init() -> void:
	top_level = true
	z_index = 1      # 귀신보다 위, 주인공보다 아래
	force = 0.3
	hide()


## 첫 자리에서 차례로 옮겨붙는다.
func leap(marks: PackedVector2Array) -> void:
	_echo = false
	_marks = marks
	_start()


## 이 귀신에게 거듭 번쩍인다.
func again(prey: Ghost) -> void:
	_echo = true
	_prey = prey
	_marks = PackedVector2Array([prey.chest(), prey.chest(), prey.chest(), prey.chest()])
	_start()


func _start() -> void:
	_age = 0.0
	_ticks = 0
	volley += 1
	show()


func _beat() -> float:
	return AGAIN if _echo else HOP


func _physics_process(delta: float) -> void:
	if not visible:
		return
	var before := _age
	_age += delta
	_ticks -= 1
	for i in range(1, _marks.size()):
		var at := _beat() * i
		if before < at and _age >= at:
			if _echo:
				volley += 1
				if _prey.can_be_hit() and _prey.chest().distance_to(_marks[i - 1]) < 90.0:
					for k in range(i, _marks.size()):
						_marks[k] = _prey.chest()
			_hit_at = _marks[i]
			_ticks = LIVE_TICKS
	queue_redraw()
	if _age > _beat() * (_marks.size() - 1) + STAY:
		hide()


func live() -> bool:
	return visible and _ticks > 0


func way_at(at: Vector2) -> Vector2:
	return _hit_at.direction_to(at) if at.distance_to(_hit_at) > 4.0 else _marks[0].direction_to(at)


func touches(at: Vector2, radius: float) -> bool:
	return at.distance_squared_to(_hit_at) < (reach + radius * 0.3) * (reach + radius * 0.3)


func _draw() -> void:
	var rng := RandomNumberGenerator.new()
	for i in range(1, _marks.size()):
		var since := _age - _beat() * i
		if since < 0.0:
			break
		var over := since if _echo else _age - _beat() * (_marks.size() - 1)      # 옮겨붙은 줄기는 다 이어진 뒤 함께 스러진다
		if over > STAY:
			continue
		var step := int(since / FLICKER)
		rng.seed = hash([volley if not _echo else i, i, step])
		var there := faint * (1.0 - smoothstep(STAY * 0.45, STAY, over))
		if _echo:
			var big := BOSS_BIG if _prey.data.boss else 1.0
			var middle := _marks[i] + (BOSS_UP if _prey.data.boss else Vector2.ZERO)
			for k in 3:      # 몸을 휘감는 짧은 번개 세 가닥
				var way := Vector2.from_angle(rng.randf_range(0.0, TAU))
				var bent := way.orthogonal() * rng.randf_range(-26.0, 26.0)
				_bolt(middle + (way * rng.randf_range(84.0, 120.0) + bent) * big, middle - way * 20.0, 0.42 * big, rng.randi() % 3, there)
		else:
			_bolt(_marks[i - 1], _marks[i], THICK, (step + i) % 3, there * _clear_of_hero(_marks[i - 1], _marks[i]))
		_spark(_marks[i] + (BOSS_UP if _echo and _prey.data.boss else Vector2.ZERO), since / STAY, there, rng)


## a에서 b까지의 줄기가 주인공 몸 위를 지나면 옅어진다.
func _clear_of_hero(a: Vector2, b: Vector2) -> float:
	var chest := hero.global_position + Vector2(0, -36)
	return lerpf(OVER_HERO, 1.0, smoothstep(CLEAR * 0.6, CLEAR, Geometry2D.get_closest_point_to_segment(chest, a, b).distance_to(chest)))


## 벼락 그림을 a에서 b까지 눕혀 그린다.
func _bolt(a: Vector2, b: Vector2, thick: float, which: int, there: float) -> void:
	var gap := b - a
	var high := minf(gap.length() / (SQUASH * thick), TIP.y - TOP.y)
	var wide := float(BOLTS[which].get_width())
	draw_set_transform(a, gap.angle() - PI * 0.5, Vector2(thick * (1.0 if which % 2 else -1.0), gap.length() / high))
	draw_texture_rect_region(BOLTS[which], Rect2(-TIP.x, 0.0, wide, high), Rect2(0.0, TIP.y - high, wide, high), Color(1, 1, 1, there * (1.0 if Settings.flash else Bolt.SOFT)))
	draw_set_transform(Vector2.ZERO)


## 옮겨붙은 자리에서 튀는 불똥. 먹선 끝이 뾰족하고 가운데가 하얗게 빈다.
func _spark(at: Vector2, part: float, thick: float, rng: RandomNumberGenerator) -> void:
	if part >= 0.8:
		return
	var there := thick * (1.0 - part / 0.8)
	for k in 7:
		var way := Vector2.from_angle(TAU * (k + rng.randf_range(-0.3, 0.3)) / 7.0)
		var far := rng.randf_range(24.0, 46.0) * lerpf(0.7, 1.15, part)
		var side := way.orthogonal() * lerpf(5.0, 2.0, part)
		draw_colored_polygon(PackedVector2Array([at + way * 8.0 + side, at + way * far, at + way * 8.0 - side]), Color(INK, there))
	draw_circle(at, lerpf(13.0, 5.0, part), Color(INK, there), true, -1.0, true)
	draw_circle(at, lerpf(9.0, 2.0, part), Color(PAPER, there), true, -1.0, true)
