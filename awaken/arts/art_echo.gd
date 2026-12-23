extends Art
## 큰 방울, 메아리: 방울 소리에 맞은 귀신이 잠시 뒤 종처럼 되울려, 작은 소리 고리로 옆 귀신을 친다. 메아리는 다시 메아리치지 않는다.
## 보스에게서는 세 번 잇달아 울린다.

const MOST := 8
const AFTER := 0.25
const PART := 0.6
const BOSS_RINGS := 3
const BOSS_PART := 1.25
## 메아리치는 귀신끼리 떨어진 거리. 한데 몰린 귀신이 같은 자리에서 겹쳐 울리지 않게 한다.
const APART := 62.0
## 큰 방울의 첫 고리는 이만큼 옅게 퍼져, 귀신마다 되울리는 작은 고리가 눈에 띈다.
const FIRST_PALE := 0.55
const PITCHES: Array[float] = [1.45, 1.62, 1.82]

var _echoes: Array[EchoRing] = []
var _voice := AudioStreamPlayer.new()
var _until_voice := 0.0


func wake() -> void:
	for i in MOST:
		var echo := EchoRing.new()
		add_strike(echo)
		_echoes.append(echo)
	_voice.stream = preload("res://player/sound/bell.wav")
	_voice.volume_db = -21.0
	_voice.max_polyphony = 3
	add_child(_voice)
	player.arsenal.bell.ring.self_modulate.a = FIRST_PALE
	ghosts.hit.connect(_on_hit)


func _physics_process(delta: float) -> void:
	_until_voice -= delta
	for echo in _echoes:
		if echo.starting() and _until_voice <= 0.0:
			_until_voice = 0.09
			_voice.pitch_scale = PITCHES[randi() % PITCHES.size()] * randf_range(0.98, 1.02)
			_voice.play()


func _on_hit(ghost: Ghost, strike: Strike) -> void:
	if strike != player.arsenal.bell.ring:
		return
	if ghost.data.boss:
		for i in BOSS_RINGS:
			_send(ghost, AFTER * (i + 1), BOSS_PART)
	elif _lonely(ghost.chest()):
		_send(ghost, AFTER * randf_range(0.9, 1.15), PART)


func _lonely(at: Vector2) -> bool:
	for echo in _echoes:
		if not echo.idle() and echo.global_position.distance_to(at) < APART:
			return false
	return true


func _send(ghost: Ghost, after: float, part: float) -> void:
	for echo in _echoes:
		if echo.idle():
			echo.damage = hit(part)
			echo.answer(ghost, after, wide())
			return
