extends Art
## 장승, 뿌리내린 장승: 장승이 박히면 발밑에서 뿌리가 바닥을 타고 뻗어 가, 둘레의 귀신마다 발밑에서 솟아 손아귀처럼 움켜쥔다.

## 한꺼번에 뻗어 있는 뿌리 뭉치의 수
const KEPT := 6
const PART := 0.95
const REACH := 340.0
const HOLD := 1.0
## 이 박자마다 다시 뻗는다(구르는 것은 0.8초마다).
const EVERY_BEATS := 2

var _roots: Array[Rooting] = []
var _next := 0
var _creak := AudioStreamPlayer.new()


func wake() -> void:
	for post in player.arsenal.totems.posts:
		post.pounded.connect(_on_pounded.bind(post))
	for i in KEPT:
		var rooting := Rooting.new()
		rooting.player = player
		rooting.ghosts = ghosts
		add_strike(rooting)
		_roots.append(rooting)
	ghosts.hit.connect(_on_hit)
	_creak.stream = preload("res://enemy/sound/swing_2.wav")
	_creak.volume_db = -15.0
	add_child(_creak)


func _on_pounded(_strength: float, post: Totem) -> void:
	if not fighting() or (post.beats - 1) % EVERY_BEATS != 0:
		return
	var rooting := _roots[_next]
	_next = (_next + 1) % KEPT
	rooting.damage = hit(PART)
	rooting.spread(post.global_position, _prey(post.global_position), ghosts.watch.spot(), step().size)
	for other in _roots:
		if other != rooting:
			other.give_way(rooting)
	_creak.pitch_scale = randf_range(0.60, 0.70)
	_creak.play()


## 장승에서 가까운 차례로, 서로 붙지 않은 귀신들
func _prey(from: Vector2) -> Array[Ghost]:
	var near := ghosts.around(from, REACH * wide())
	near.sort_custom(func(a: Ghost, b: Ghost) -> bool: return from.distance_squared_to(a.global_position) < from.distance_squared_to(b.global_position))
	var picked: Array[Ghost] = []
	for ghost in near:
		if picked.size() >= Rooting.HANDS:
			break
		if not ghost.data.boss and picked.all(func(other: Ghost) -> bool: return other.global_position.distance_to(ghost.global_position) > Rooting.APART):
			picked.append(ghost)
	return picked


func _on_hit(ghost: Ghost, strike: Strike) -> void:
	if strike is Rooting:
		ghost.grip.hold(HOLD)


func _physics_process(_delta: float) -> void:
	for rooting in _roots:
		rooting.thin = yields()
