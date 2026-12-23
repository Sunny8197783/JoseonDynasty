extends Art
## 천벌, 옮겨붙는 번개: 벼락이 떨어진 자리에서 번개가 옆 귀신으로, 거기서 또 옆 귀신으로 네 마리까지 옮겨붙는다.
## 귀신이 하나뿐이면 그 귀신에게 약하게 세 번 더 번쩍인다.

const PART := 0.49
const PART_AGAIN := 0.42
## 무당은 벼락을 훨씬 자주 부르므로, 방울을 두 번 흔들 때 한 번, 두 줄기만 옮겨붙고 대신 더 세다.
const PART_BY_HAND := 1.25
const LINKS := 4
## 한 번에 옮겨 가는 거리. 너무 가까운 귀신은 건너뛰어야 줄기가 보인다.
const NEAR := 88.0
const FAR := 270.0
## 주인공 곁 이만큼 안을 가로지르는 길로는 옮겨 가지 않는다.
const CLEAR := 66.0
const CHEST := Vector2(0, -34)
const KEPT := 6
## 한꺼번에 떨어진 벼락 가운데 이만큼만 옮겨붙고, 그 뒤로 이만큼(초) 쉰다.
const MOST := 3
const MOST_BY_HAND := 2
const REST := 0.5
const REST_BY_HAND := 1.4

var _chains: Array[SparkChain] = []
var _next := 0
var _cast := -1
var _count := 0
var _since := INF
## 이번에 부른 벼락들이 이미 옮겨붙은 자리
var _burnt := PackedVector2Array()
var _crackle := AudioStreamPlayer.new()


func wake() -> void:
	for i in KEPT:
		var chain := SparkChain.new()
		chain.hero = player
		add_strike(chain)
		_chains.append(chain)
	_crackle.stream = preload("res://player/sound/thunder.wav")
	_crackle.volume_db = -17.0
	add_child(_crackle)
	player.arsenal.thundered.connect(_on_thundered)


func _physics_process(delta: float) -> void:
	_since += delta
	for chain in _chains:
		if chain.visible:
			chain.faint = lerpf(0.55, 1.0, inverse_lerp(YIELD, 1.0, yields()))


func _on_thundered(at: Vector2, cast: int) -> void:
	if not fighting():
		return
	var by_hand := player.arsenal.heaven.by_hand
	if cast != _cast:
		if _since < (REST_BY_HAND if by_hand else REST) / pace():
			return
		_cast = cast
		_count = 0
		_since = 0.0
		_burnt.clear()
	if _count >= (MOST_BY_HAND if by_hand else MOST):
		return
	var from := at + Bolt.CHEST
	var marks := _path(from)
	var chain := _chains[_next]
	if marks.size() > 1:
		chain.damage = hit(PART_BY_HAND if by_hand else PART)
		chain.reach = 54.0 * wide()
		chain.leap(marks)
	else:
		var prey := ghosts.nearest_ghost(at)
		if _count > 0 or not prey or prey.global_position.distance_to(at) > FAR:
			return
		chain.damage = hit(PART_AGAIN)
		chain.again(prey)
	_count += 1
	_next = (_next + 1) % KEPT
	chain.swing = cast
	_crackle.pitch_scale = randf_range(1.55, 1.8)
	_crackle.play()


## 가까운 귀신으로 거듭 옮겨 간 길. 이미 번개가 지나간 자리 곁은 고르지 않는다.
func _path(from: Vector2) -> PackedVector2Array:
	var marks := PackedVector2Array([from])
	var near := ghosts.around(from, FAR * 2.5)
	var hero := player.global_position + CHEST
	while marks.size() <= LINKS:
		var best := FAR * wide()
		var found := Vector2.INF
		for ghost in near:
			var at := ghost.chest()
			var far := at.distance_to(marks[-1])
			if far < best and far > NEAR and _untouched(at, marks) and _untouched(at, _burnt) and Geometry2D.get_closest_point_to_segment(hero, marks[-1], at).distance_to(hero) > CLEAR:
				best = far
				found = at
		if found == Vector2.INF:
			break
		marks.append(found)
	_burnt.append_array(marks)
	return marks


func _untouched(at: Vector2, marks: PackedVector2Array) -> bool:
	for mark in marks:
		if at.distance_squared_to(mark) < NEAR * NEAR:
			return false
	return true
