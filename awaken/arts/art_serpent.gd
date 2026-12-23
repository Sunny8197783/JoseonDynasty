extends Art
## 먹물, 먹 이무기: 고인 먹물 속에서 이무기가 머리부터 솟구쳐 가까운 귀신을 한 번 크게 후려치고 다시 잠긴다. 보스가 있으면 보스 가까운 먹물에서 나온다.

const EVERY := 2.7
## 휘두르는 몸에 맞은 귀신과, 노린 귀신 하나가 물려 더 아픈 만큼
const PART := 9.5
const BITE_PART := 22.0
## 먹물에서 이 안의 귀신을 후려친다.
const REACH := 270.0
## 귀신이 먹물 한가운데 있으면 이만큼 옆에서 솟아 몸을 휘두를 틈을 둔다(웅덩이 반지름의 몫).
const ASIDE := 0.42
## 귀신이 먹물보다 아래에 있으면 먹물의 아래쪽 끝에서 솟는다.
const DOWN := 34.0
const WIDE := 62.0


## 노린 귀신 하나만 문다.
class Bite:
	extends Strike
	var prey: Ghost
	var ticks := 0

	func live() -> bool:
		return ticks > 0

	func touches(at: Vector2, _radius: float) -> bool:
		return prey.can_be_hit() and at.distance_to(prey.chest()) < 12.0


var _until := 0.4
var _prey: Ghost
var _pool: InkPool
var _imugi := Imugi.new()
var _bite := Bite.new()
var _voice := AudioStreamPlayer.new()
var _slap := AudioStreamPlayer.new()


func wake() -> void:
	_imugi.ink = player.ink
	_imugi.slammed.connect(_on_slammed)
	add_strike(_imugi)
	_bite.force = 0.0
	_bite.quiet = true
	add_strike(_bite)
	_voice.stream = preload("res://enemy/sound/swing_3.wav")
	_voice.volume_db = -12.0
	add_child(_voice)
	_slap.stream = preload("res://enemy/sound/slam.wav")
	_slap.volume_db = -13.0
	add_child(_slap)


func _physics_process(delta: float) -> void:
	_bite.ticks -= 1
	_until -= delta
	if _imugi.busy():
		_imugi.clear = Veil.over(self, _imugi.box(), _imugi.global_position.y)
		if _imugi.aiming() and _prey.can_be_hit():
			_imugi.aim_at(_prey.global_position)
	elif _until <= 0.0 and fighting():
		_look()


## 귀신이 가까이 있는 먹물을 고른다. 보스가 있으면 보스에게 가장 가까운 먹물부터 본다.
func _look() -> void:
	var goal := ghosts.watch.spot() if ghosts.watch.here() else player.global_position
	var best: InkPool = null
	for pool in player.arsenal.pools.pools:
		if pool.left() <= 0.0 or not ghosts.nearest_ghost(pool.global_position):
			continue
		if best and pool.global_position.distance_to(goal) > best.global_position.distance_to(goal):
			continue
		if _prey_near(pool.global_position):
			best = pool
	if not best:
		return
	_pool = best
	_prey = _prey_near(best.global_position)
	_until = EVERY / pace()
	var from := best.global_position
	var gap := _prey.global_position.x - from.x
	if absf(gap) < 130.0:
		from.x -= (signf(gap) if gap != 0.0 else 1.0) * InkPool.RADIUS * step().size * ASIDE
	from.y += clampf(_prey.global_position.y - from.y - Imugi.LOWEST, 0.0, DOWN)
	best.keep(Imugi.seconds())
	_imugi.reach = WIDE * wide()
	_imugi.rise(from, _prey.global_position)
	_voice.pitch_scale = randf_range(0.62, 0.70)
	_voice.play()


## 그 먹물에서 후려칠 귀신. 보스가 닿으면 보스, 아니면 몸을 휘두르기 좋은 거리에 있는 귀신
func _prey_near(at: Vector2) -> Ghost:
	var best: Ghost = null
	var least := INF
	for ghost in ghosts.around(at, REACH):
		var off := absf(ghost.global_position.distance_to(at) - 175.0) - (1000.0 if ghost.data.boss else 0.0) + maxf(ghost.global_position.y - at.y - DOWN, 0.0) * 2.0
		if off < least:
			least = off
			best = ghost
	return best


func _on_slammed(at: Vector2) -> void:
	_imugi.damage = hit(PART)
	_imugi.volley += 1
	_imugi.swing = Strike.next_swing()
	_bite.prey = _prey
	_bite.damage = hit(BITE_PART)
	_bite.volley += 1
	_bite.swing = _imugi.swing
	_bite.ticks = Imugi.LIVE_TICKS if _imugi.touches(_prey.chest(), _prey.data.radius + 40.0) else 0
	_slap.pitch_scale = randf_range(1.25, 1.4)
	_slap.play()
	player.ink.thud(at, Vector2(62.0, 22.0))
	for turn: float in [-1.1, -0.45, 0.45, 1.1]:
		player.ink.spray(at + Vector2(turn * 30.0, -6.0), Vector2.UP.rotated(turn), 0.5)
	player.arsenal.pounded.emit(0.4)
