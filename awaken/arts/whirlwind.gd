class_name Whirlwind
extends Strike
## 먹 회오리 하나. 천천히 떠다니며 둘레의 귀신을 끌어다 제 둘레로 돌리고, 닿은 귀신을 거듭 친다. 원점은 땅에 닿는 곳이다.

const FRAMES: Array[Texture2D] = [preload("res://awaken/whirl_1.png"), preload("res://awaken/whirl_2.png"), preload("res://awaken/whirl_3.png")]
const CURL := preload("res://awaken/wind_curl.png")
const SECONDS := 2.6
const GROW := 0.28
const SCATTER := 0.36
const EVERY := 0.5
const LIVE_TICKS := 2
## 치는 반지름, 빨아들이는 반지름, 귀신이 감겨 도는 반지름
const RADIUS := 88.0
const PULL := 215.0
## 둘레의 귀신을 이만큼마다 다시 찾는다. 장면마다 온 귀신을 훑으면 느리다.
const FIND_EVERY := 5
const ORBIT := 50.0
const SUCK := 290.0
const SPIN := 310.0
const FAST := 135.0
const FLOOR := 0.62
const CHEST := Vector2(0, -36)
## 그림을 줄이는 비율과 넘기는 빠르기(초당 장)
const SHOWN := 0.62
const FLIP := 15.0
## 주인공에게 이보다 가까이 가지 않는다.
const SHY := 165.0
const FLECKS := 7
## 주인공이나 붉은 자국에 겹칠 때와, 보스에 겹칠 때의 짙기
const OVER := 0.34
const OVER_BOSS := 0.42
const BOSS_TALL := 120.0
## 몸이 이보다 크면 끌려오지 않는 무거운 것이다.
const HEAVY_BODY := 26.0


## 끌려오지 않는 무거운 것에 달라붙어 더 세게 깎는 것. 회오리와 같은 박자에 친다.
class Bite:
	extends Strike
	var whirl: Whirlwind

	func live() -> bool:
		return whirl.live()

	func way_at(at: Vector2) -> Vector2:
		return whirl.way_at(at)

	func touches(at: Vector2, radius: float) -> bool:
		return radius >= HEAVY_BODY and whirl.holds(at, radius)


var player: Player
var ghosts: GhostPack
## 떠가려는 곳과 짙기 배수
var goal := Vector2.ZERO
var thin := 1.0
var bite := Bite.new()

var _age := INF
var _size := 1.0
var _ticks := 0
var _beats := 0
var _velocity := Vector2.ZERO
var _near: Array[Ghost] = []
var _until_find := 0
var _shown := 1.0
var _floor := Node2D.new()
var _curl := Sprite2D.new()


func _init() -> void:
	quiet = true
	staggers = false
	force = 0.3
	bite.whirl = self
	bite.staggers = false
	bite.force = 0.0
	_curl.texture = CURL
	_floor.scale = Vector2(1.0, FLOOR)
	_floor.z_index = -2
	_floor.add_child(_curl)
	add_child(_floor)
	hide()


func rise(at: Vector2, toward: Vector2, size: float, much: float) -> void:
	global_position = at
	goal = at + toward * 200.0
	damage = much
	_velocity = toward * FAST * 2.2
	_size = size
	_age = 0.0
	_beats = 0
	_ticks = 0
	_until_find = 0
	_shown = 1.0
	show()


## 스러지기까지 남은 시간
func left() -> float:
	return SECONDS - _age if visible else 0.0


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_ticks -= 1
	if _age > SECONDS + SCATTER:
		hide()
		return
	if _age < SECONDS:
		_steer(delta)
		_suck()
		if _age > GROW + EVERY * _beats:
			_beats += 1
			_ticks = LIVE_TICKS
			volley += 1
			swing = next_swing()
			bite.volley += 1
			bite.swing = swing
	var over := _covers()
	z_index = -1 if over < 1.0 else 0      # 겹치는 동안에는 주인공과 보스의 뒤에 그린다
	_shown = move_toward(_shown, minf(over, lerpf(0.7, 1.0, thin)), delta * 6.0)
	_curl.rotation += delta * 9.0
	queue_redraw()


func _steer(delta: float) -> void:
	var gap := goal - global_position
	var want := gap.normalized() * FAST * clampf(gap.length() / 40.0, 0.0, 1.0)
	var from_hero := global_position - player.global_position
	var near := SHY - from_hero.length()
	if near > 0.0:
		want += from_hero.normalized() * near * 4.0
	_velocity = _velocity.lerp(want, 1.0 - exp(-4.0 * delta))
	global_position += _velocity * delta


## 귀신을 끌어다 돌린다. 무거운 것은 조금만 끌린다.
func _suck() -> void:
	_until_find -= 1
	if _until_find <= 0:
		_until_find = FIND_EVERY
		_near = ghosts.around(global_position, PULL * _size)
	for ghost in _near:
		var gap := ghost.global_position - global_position
		var flat := Vector2(gap.x, gap.y / FLOOR)
		var far := flat.length()
		if far < 1.0 or ghost.data.boss or not ghost.can_be_hit():
			continue
		var out := flat / far
		var inward := clampf((far - ORBIT * _size) * 5.0, -140.0, SUCK)
		var around := SPIN * clampf(1.35 - far / (PULL * _size), 0.0, 1.0)
		var pulled := out.orthogonal() * -around - out * inward
		ghost.grip.slow(0.15, 0.1)
		ghost.grip.drag((Vector2(pulled.x, pulled.y * FLOOR) + _velocity * 0.8) * (0.35 if ghost.data.weight >= Ghost.HEAVY else 1.0))


## 주인공이나 붉은 자국이나 보스를 가리면 얼마나 옅어져야 하는가. 아무것도 가리지 않으면 1
func _covers() -> float:
	var body := Rect2(global_position - Vector2(80, 195) * _size, Vector2(160, 195) * _size)
	if body.intersects(Rect2(player.global_position - Vector2(24, 92), Vector2(48, 96))):
		return OVER
	for omen in ghosts.omens.live:
		if body.has_point(omen.at):
			return OVER
	for boss in ghosts.watch.bosses:
		if body.intersects(Rect2(boss.global_position - Vector2(boss.data.radius, BOSS_TALL), Vector2(boss.data.radius * 2.0, BOSS_TALL))):
			return OVER_BOSS
	return 1.0


func live() -> bool:
	return visible and _ticks > 0


## 회오리가 도는 쪽으로 감긴다.
func way_at(at: Vector2) -> Vector2:
	var gap := at - CHEST - global_position
	return (gap.normalized().orthogonal() * -1.0) if gap else Vector2.UP


func touches(at: Vector2, radius: float) -> bool:
	return radius < HEAVY_BODY and holds(at, radius)


## 회오리 밑동에 몸이 닿았는가
func holds(at: Vector2, radius: float) -> bool:
	var gap := at - CHEST - global_position
	return Vector2(gap.x, gap.y / FLOOR).length() < RADIUS * _size + radius


func _draw() -> void:
	var up := ease(clampf(_age / GROW, 0.0, 1.0), 0.4)
	var gone := clampf((_age - SECONDS) / SCATTER, 0.0, 1.0)
	var there := up * (1.0 - gone) * _shown
	_floor.scale = Vector2(1.0, FLOOR) * _size * lerpf(0.4, 1.0, up) * (0.62 + 0.25 * gone + 0.03 * sin(_age * 13.0))
	_curl.modulate.a = there * thin * 0.9
	var frame := FRAMES[int(_age * FLIP) % FRAMES.size()]
	var shown := frame.get_size() * SHOWN * _size * Vector2(lerpf(0.5, 1.0, up) * (1.0 + 0.5 * gone), up)
	# 윗자락이 뒤로 처지며 흔들린다.
	var sway := 0.13 * sin(_age * 5.2) - clampf(_velocity.x / FAST, -1.0, 1.0) * 0.12
	draw_set_transform_matrix(Transform2D(Vector2.RIGHT, Vector2(-sway, 1.0), Vector2.ZERO))
	draw_texture_rect(frame, Rect2(-shown.x * 0.5, 8.0 - shown.y, shown.x, shown.y), false, Color(1, 1, 1, there))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	for i in FLECKS:      # 휩쓸려 도는 먹 방울
		var high := fposmod(i * 0.37 + _age * 0.5, 1.0)
		var turn := i * 2.4 + _age * (11.0 - 4.0 * high)
		var far := lerpf(34.0, 112.0, high) * _size * (1.0 + 0.6 * gone)
		var spot := Vector2(cos(turn) * far, sin(turn) * far * 0.3 - high * 185.0 * _size)
		var way := Vector2(-sin(turn), cos(turn) * 0.3) * lerpf(9.0, 15.0, high)
		draw_line(spot - way, spot + way, Color(0.09, 0.08, 0.095, there * (0.9 if sin(turn) > 0.0 else 0.45)), lerpf(2.0, 4.0, fposmod(i * 0.61, 1.0)), true)
