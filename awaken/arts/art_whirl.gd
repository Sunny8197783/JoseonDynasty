extends Art
## 부채, 돌개바람: 부채를 부친 자리에서 먹 회오리가 일어나 귀신이 많은 쪽으로 돌아다니며, 둘레의 귀신을 빨아들여 감아 돌린다.

## 한꺼번에 떠 있는 회오리의 수
const KEPT := 2
## 반 초마다 깎는 세기. 끌려오지 않는 무거운 것은 달라붙어 더 세게 깎는다.
const PART := 0.16
const BITE := 1.25
## 바람이 나가는 곳에서 회오리가 일어나는 곳까지
const AHEAD := 118.0
const CHEST := Vector2(0, -40)
## 회오리를 일으키는 동안 부채가 이만큼 더 머문다.
const LINGER := 0.34
const BIG := 1.2
## 갈 곳을 다시 고르는 간격과, 귀신을 찾는 거리
const LOOK_EVERY := 0.2
const SEEK := 460.0
## 살펴볼 자리의 수와, 그 둘레를 세어 볼 귀신의 수
const SPOTS := 8
const COUNTED := 40
const HUDDLE := 150.0
## 보스는 혼자서도 귀신 이만큼의 몫이다.
const BOSS_WORTH := 7
## 보스에게는 이만큼 비켜 붙어 보스의 몸짓을 가리지 않는다.
const BESIDE := 126.0

var _whirls: Array[Whirlwind] = []
var _until_look := 0.0
var _turn := 0
var _howl := AudioStreamPlayer.new()


func wake() -> void:
	var fan := player.arsenal.fan
	fan.linger = LINGER
	fan.big = BIG
	fan.gust.z_index = -2      # 보통 바람은 바닥에 깔려 회오리를 가리지 않는다
	fan.blew.connect(_raise)
	for i in KEPT:
		var whirl := Whirlwind.new()
		whirl.player = player
		whirl.ghosts = ghosts
		add_strike(whirl)
		add_strike(whirl.bite)
		_whirls.append(whirl)
	_howl.stream = preload("res://player/sound/fan.wav")
	_howl.volume_db = -11.0
	add_child(_howl)


func _raise(from: Vector2, aim: Vector2) -> void:
	if not fighting():
		return
	var oldest := _whirls[0]
	for whirl in _whirls:
		if whirl.left() < oldest.left():
			oldest = whirl
	oldest.bite.damage = hit(BITE)
	oldest.rise(from - CHEST + aim * AHEAD, aim, step().size, hit(PART))
	_howl.pitch_scale = randf_range(0.55, 0.62)
	_howl.play()


func _physics_process(delta: float) -> void:
	_until_look -= delta
	if _until_look <= 0.0:      # 둘이 번갈아 살핀다
		_until_look = LOOK_EVERY
		_turn = (_turn + 1) % KEPT
		if _whirls[_turn].visible:
			_whirls[_turn].goal = _huddle(_whirls[_turn])
	for whirl in _whirls:
		whirl.thin = yields()


## 회오리 둘레에서 귀신이 가장 많이 모인 자리. 다른 회오리가 가는 곳은 비켜 간다.
func _huddle(whirl: Whirlwind) -> Vector2:
	var near := ghosts.around(whirl.global_position, SEEK)
	var best := whirl.goal
	var most := 0.0
	var skip := maxi(near.size() / COUNTED, 1)
	for i in range(0, near.size(), maxi(near.size() / SPOTS, 1)):
		var at := near[i].global_position
		var worth := 0.0
		for k in range(0, near.size(), skip):
			if at.distance_squared_to(near[k].global_position) < HUDDLE * HUDDLE:
				worth += BOSS_WORTH if near[k].data.boss else skip
		worth -= at.distance_to(whirl.global_position) / 120.0
		for other in _whirls:
			if other != whirl and other.visible and at.distance_to(other.global_position) < HUDDLE:
				worth *= 0.4
		if worth > most:
			most = worth
			best = at + Vector2(BESIDE if whirl.global_position.x > at.x else -BESIDE, 0.0) if near[i].data.boss else at
	return best
