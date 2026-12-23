extends Art
## 부적, 부적 울타리: 주인공이 선 자리에 부적 여덟 장이 둘러서고 먹 줄이 그 사이를 잇는다. 울타리에 닿은 귀신은 부적이 붙어 한동안 멈춘다.
## 울타리는 그 자리에 남고, 주인공은 자유로이 드나든다.

const EVERY := 6.0
const STAY := 4.0
const POSTS := 8
const RADIUS := 150.0
## 비스듬히 내려다본 바닥이라 위아래로 눌린다.
const FLOOR := 0.62
## 귀신이 이만큼 다가오면 부적이 날아가 붙는다.
const GRAB := 88.0
const PART := 3.8
## 보스는 멈추지 않는 대신 이 세기로, 이만큼마다 거듭 붙는다.
const BOSS_PART := 1.05
const BOSS_EVERY := 0.35
const INK := Color(0.09, 0.08, 0.095, 0.9)
const SAG := 11.0
## 귀신이 이 안에 있을 때 세운다. 아무도 없는 데 세우지 않는다.
const NEAR := 380.0

var _until := 0.4
var _left := 0.0
var _until_look := 0.0
var _until_boss := 0.0
var _center := Vector2.ZERO
var _posts: Array[FencePost] = []
var _rise := AudioStreamPlayer.new()
var _slap := AudioStreamPlayer.new()


func wake() -> void:
	var taper := Curve.new()
	for point: Vector2 in [Vector2(0.0, 0.7), Vector2(0.3, 1.0), Vector2(0.7, 0.55), Vector2(1.0, 0.8)]:
		taper.add_point(point)
	var edge := Gradient.new()      # 가는 줄이 깔쭉거리지 않게 가장자리를 풀어 준다
	edge.offsets = PackedFloat32Array([0.0, 0.32, 0.68, 1.0])
	edge.colors = PackedColorArray([Color(1, 1, 1, 0), Color.WHITE, Color.WHITE, Color(1, 1, 1, 0)])
	var thread := GradientTexture2D.new()
	thread.width = 4
	thread.height = 16
	thread.gradient = edge
	thread.fill_to = Vector2(0, 1)
	for i in POSTS:
		var post := FencePost.new()
		add_strike(post)
		_posts.append(post)
		post.rope.width = 5.6
		post.rope.texture = thread
		post.rope.texture_mode = Line2D.LINE_TEXTURE_STRETCH
		post.rope.width_curve = taper
		post.rope.default_color = INK
	_rise.stream = preload("res://awaken/sound/thump.wav")      # 부적이 땅에 박히는 소리
	_rise.volume_db = -19.0
	add_child(_rise)
	_slap.stream = preload("res://enemy/sound/hit_2.wav")
	_slap.volume_db = -20.0
	add_child(_slap)


func _physics_process(delta: float) -> void:
	_until -= delta
	if _until <= 0.0 and fighting() and not ghosts.nearest_many(player.global_position, 1, NEAR).is_empty():
		_until = EVERY / pace()
		_stand()
	if _left <= 0.0:
		return
	_left -= delta
	if _left <= 0.0 or not fighting():
		_left = 0.0
		for post in _posts:
			post.sink()
		return
	_until_boss -= delta
	_until_look -= delta
	if _until_look <= 0.0:
		_until_look = 0.05
		_guard()


## 주인공이 선 자리에 둘러세운다.
func _stand() -> void:
	_center = player.global_position
	_left = STAY
	_rise.pitch_scale = randf_range(1.45, 1.6)
	_rise.play()
	var far := RADIUS * wide()
	for i in POSTS:
		_posts[i].rise(_center + _spot(i, far), i * 0.035)
		_posts[i].rope.points = _hang(_spot(i + 1, far) - _spot(i, far))


func _spot(i: int, far: float) -> Vector2:
	var turn := TAU * i / POSTS      # 한 장은 바로 앞에 서서, 옆에서 두 장이 겹쳐 보이지 않는다
	return Vector2(cos(turn), sin(turn) * FLOOR) * far


## 부적 사이에 늘어진 줄
func _hang(to: Vector2) -> PackedVector2Array:
	var points := PackedVector2Array()
	for k in 9:
		var part := k / 8.0
		points.append(to * part + Vector2(0, -FencePost.HIGH - FencePost.TOP + SAG * 4.0 * part * (1.0 - part)))
	return points


## 울타리에 닿은 귀신마다 가장 가까운 부적이 날아가 붙는다.
func _guard() -> void:
	for ghost in ghosts.around(_center, RADIUS * wide() + GRAB * 2.0):
		if ghost.grip.held() or (ghost.data.boss and _until_boss > 0.0):
			continue
		var best: FencePost = null
		var near := GRAB + (ghost.data.radius if ghost.data.boss else 0.0)
		for post in _posts:
			if not post.ready_to_go():
				continue
			var gap := ghost.global_position - post.global_position
			var far := Vector2(gap.x, gap.y / FLOOR).length()
			if far < near:
				near = far
				best = post
		if best:
			_catch(best, ghost)


func _catch(post: FencePost, ghost: Ghost) -> void:
	if ghost.data.boss:
		_until_boss = BOSS_EVERY
	else:
		ghost.grip.hold(FencePost.HOLD)
	post.catch(ghost, hit(BOSS_PART if ghost.data.boss else PART))
	_slap.pitch_scale = randf_range(1.5, 1.8)
	_slap.play()
