extends Art
## 장승, 장승 부부: 대장군과 여장군이 마주 서서 번갈아 땅을 구르고, 둘 사이 바닥에 간 먹 금이 그 위를 지나는 귀신을 친다.

const PAIRS := 2
const APART := 260.0
const STAY := 4.0
## 한 사람이 구르는 세기와, 금이 한 번 치는 세기
const PART := 0.84
const RIFT_PART := 0.39
## 둘이 나눠 구르므로 하나하나의 울림은 조금 좁다.
const NARROW := 0.85
const TALL := 246.0
## 여장군은 조금 작다.
const SMALLER := 0.85
const LEAN := 0.10
## 둘째가 이만큼 늦게 서서 번갈아 구른다.
const LATE := 0.4
## 보스를 노릴 때는 이만큼 뒤에 서서 보스의 몸짓을 가리지 않는다.
const BEHIND_BOSS := 44.0

var _posts: Array[Totem] = []
var _rifts: Array[Rift] = []
var _next := 0
var _stomp := AudioStreamPlayer.new()


func wake() -> void:
	player.arsenal.totems.stand = _stand
	for i in PAIRS:
		var rift := Rift.new()
		add_strike(rift)
		_rifts.append(rift)
		for k in 2:
			var post := Totem.new()
			post.ink = player.ink
			post.picture = preload("res://awaken/husband.png") if k == 0 else preload("res://awaken/wife.png")
			post.tall = TALL * (1.0 if k == 0 else SMALLER)
			post.pounded.connect(_on_pounded.bind(rift, k == 0))
			add_strike(post)
			_posts.append(post)
	_stomp.stream = preload("res://player/sound/totem.wav")
	_stomp.max_polyphony = 3
	add_child(_stomp)


## 귀신 떼(또는 보스)를 가운데 두고 양쪽에 마주 세운다. 앞서 선 두 쌍이 다 서 있으면 그만둔다.
func _stand(mark: Vector2, size: float, much: float, after: float) -> void:
	var rift := _rifts[_next]
	if rift.visible or not fighting():
		return
	if mark == ghosts.watch.spot():
		mark.y -= BEHIND_BOSS
	var side := 1.0 if randf() < 0.5 else -1.0      # 대장군이 서는 쪽
	var half := Vector2(APART * 0.5, 0.0)
	for k in 2:
		var post := _posts[_next * 2 + k]
		var out := side if k == 0 else -side
		post.lean = LEAN * -out
		post.plant(mark + half * out, size * NARROW, STAY - LATE * k, much * PART * force, after + LATE * k)
	rift.damage = much * RIFT_PART * force
	rift.lie(mark, half.x, size, after + LATE + Totem.FALL, STAY - LATE)
	_next = (_next + 1) % PAIRS


func _on_pounded(strength: float, rift: Rift, heavy: bool) -> void:
	rift.jolt()
	_stomp.volume_db = -8.0 if strength > 0.0 else -18.0
	_stomp.pitch_scale = randf_range(0.92, 1.0) * (1.0 if heavy else 1.22)
	_stomp.play()
	if strength > 0.0:
		player.arsenal.pounded.emit(strength)


func _physics_process(delta: float) -> void:
	for post in _posts:
		post.clear_view(player.global_position, delta)
	for rift in _rifts:
		rift.thin = yields()
