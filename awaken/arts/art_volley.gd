extends Art
## 천벌, 벼락 몰아치기: 먹구름 다섯이 한 자리 위로 모여들어 벼락을 거듭 내리꽂는다. 마지막 벼락은 굵고 세며 바닥이 갈라진다.
## 보스가 있으면 보스에게, 없으면 귀신이 가장 몰린 곳에 떨어진다.

const EVERY := 3.0
const REACH := 440.0
const PART := 0.30
const LAST := 3.0
## 마지막 벼락이 닿는 넓이의 배수
const LAST_WIDE := 1.55
## 무당은 본래 벼락을 여럿 부르므로 구름이 더 크고 더 넓게 닿으며, 보스가 아닌 떼에게는 이만큼 더 세다.
const BIG_BY_HAND := 1.2
const REACH_BY_HAND := 1.45
const CROWD_BY_HAND := 1.4
## 보스에게 몰아칠 때는 이만큼 더 아프다.
const BOSS := 1.6
## 몰린 곳을 찾을 때 살피는 귀신의 수와, 한데 몰렸다고 보는 거리
const LOOK := 14
const CLOSE := 120.0
## 갈라진 금이 남아 있는 동안에도 다음 벼락을 부르도록 둘을 번갈아 쓴다.
const KEPT := 2
## 그 자리의 귀신이 다 쓰러지면 남은 벼락은 이 안의 다음 떼로 옮겨 간다.
const NEXT := 320.0
## 보스는 키가 커서 구름을 더 높이 띄운다.
const BOSS_LIFT := 75.0

var _until := 0.4
var _volleys: Array[BoltVolley] = []
var _next := 0
var _now: BoltVolley
var _prey: Ghost
var _voice := AudioStreamPlayer.new()


func wake() -> void:
	for i in KEPT:
		var volley := BoltVolley.new()
		volley.hero = player
		volley.struck_down.connect(_on_struck_down)
		add_strike(volley)
		_volleys.append(volley)
	_now = _volleys[0]
	_voice.stream = preload("res://player/sound/thunder.wav")
	_voice.max_polyphony = 3
	add_child(_voice)


func _physics_process(delta: float) -> void:
	for volley in _volleys:
		volley.faint = yields()
	if _now.falling():
		_follow(delta)
	_until -= delta
	if _until > 0.0 or not fighting():
		return
	_prey = _pick(player.global_position, REACH)
	if not _prey:
		return
	_until = EVERY / pace()
	_now = _volleys[_next]
	_next = (_next + 1) % KEPT
	var by_hand := player.arsenal.heaven.by_hand
	_now.size = wide() * (BIG_BY_HAND if by_hand else 1.0)
	_now.reach = REACH_BY_HAND if by_hand else 1.0
	_now.part = hit(PART) * (BOSS if _prey.data.boss else CROWD_BY_HAND if by_hand else 1.0)
	_now.last_part = _now.part * LAST
	_now.last_wide = LAST_WIDE
	_now.swing = Strike.next_swing()
	_now.lift = BOSS_LIFT if _prey.data.boss else 0.0
	_now.call_down(_prey.global_position)


## 떨어지기 전에는 노린 귀신을 따라가고, 떨어지는 사이에 그 자리가 비면 다음 떼를 찾는다.
func _follow(delta: float) -> void:
	var there := _prey.can_be_hit() and _prey.global_position.distance_to(_now.global_position) < NEXT      # 쓰러졌다가 딴 데서 다시 나온 귀신은 아니다
	if _now.waiting():
		if there:
			_now.global_position = _now.global_position.move_toward(_prey.global_position, 420.0 * delta)
	elif not there and ghosts.around(_now.global_position, _now.width()).is_empty():
		var next := _pick(_now.global_position, NEXT)
		if next:
			_prey = next
			_now.global_position = next.global_position


## 보스, 없으면 둘레에 귀신이 가장 많은 귀신
func _pick(from: Vector2, reach: float) -> Ghost:
	for boss in ghosts.watch.bosses:
		if boss.can_be_hit() and boss.global_position.distance_to(from) < reach * 1.4:
			return boss
	var near := ghosts.around(from, reach)
	var best: Ghost = null
	var most := -1
	for i in mini(near.size(), LOOK):
		var ghost: Ghost = near.pick_random()
		var count := 0
		for other in near:
			if other.global_position.distance_squared_to(ghost.global_position) < CLOSE * CLOSE:
				count += 1
		if count > most:
			most = count
			best = ghost
	return best


func _on_struck_down(_at: Vector2, last: bool) -> void:
	_voice.volume_db = -8.0 if last else -15.0
	_voice.pitch_scale = randf_range(0.62, 0.68) if last else randf_range(1.15, 1.35)
	_voice.play()
	if last:
		player.arsenal.pounded.emit(0.45)
