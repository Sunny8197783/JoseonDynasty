extends Art
## 큰 방울, 일곱 방울: 큰 방울에 맺힌 방울 일곱 알이 튀어 나가 주인공 둘레에 뜬다. 하나씩 차례로 울리고, 일곱째는 머리 위에서 화면 끝까지 울린다.
## 다 울리면 다시 큰 방울로 맺힌다. 흩어져 있는 동안 큰 방울은 쉰다.

const EVERY := 5.0
const AROUND := 6
## 주인공에게서 떨어진 거리와, 비스듬히 내려다본 바닥이라 위아래로 눌리는 몫
const FAR := 240.0
const FLOOR := 0.74
const CHEST := Vector2(0, -36)
const OVERHEAD := Vector2(0, -144)
const FIRST := 0.42
const BEAT := 0.18
const RADIUS := 130.0
const PART := 0.76
## 일곱째가 주인공 둘레를 치는 세기와 반지름, 화면 끝까지 퍼지는 옅은 고리의 세기
const LAST_PART := 1.0
const LAST_RADIUS := 175.0
const FAR_PART := 0.3
## 보스에게 닿는 울림은 이만큼 더 세다. 혼자 있는 보스에게는 일곱 가운데 셋만 닿기 때문이다.
const BOSS := 2.75
const STAY := 0.42
## 방울이 떠 있는 동안 주인공을 느슨하게 따라온다.
const FOLLOW := 2.2
## 하나씩 높아지는 소리
const PITCHES: Array[float] = [1.0, 1.125, 1.25, 1.5, 1.6875, 1.875, 2.25]

var _until := 0.8
var _age := INF
var _rung := 0
var _center := Vector2.ZERO
var _spots: Array[Vector2] = []
var _orbs: Array[BellOrb] = []
var _rings: Array[BellRing] = []
var _wave := FarRing.new()
var _voice := AudioStreamPlayer.new()


func wake() -> void:
	for i in AROUND + 1:
		var orb := BellOrb.new()
		add_child(orb)
		_orbs.append(orb)
		var ring := BellRing.new()
		add_strike(ring)
		_rings.append(ring)
	_rings[AROUND].quiet = true
	add_strike(_wave)
	_voice.stream = preload("res://player/sound/bell.wav")
	_voice.volume_db = -17.0
	_voice.max_polyphony = 4
	add_child(_voice)


func _physics_process(delta: float) -> void:
	_until -= delta
	var bell := player.arsenal.bell
	if _until <= 0.0 and _age == INF and fighting() and not bell.ringing() and ghosts.nearest(player.global_position) != player.global_position:
		_until = EVERY / pace()
		_scatter(bell)
	if _age < INF:
		_play(delta)
	var out := false
	for orb in _orbs:
		orb.tick(bell.global_position + Bell.ORBS, delta)
		out = out or orb.visible
	if bell.apart and not out:
		bell.apart = false


## 가까운 귀신이 두 방울 사이에 들게 둘러 띄운다. 그 귀신은 두 번 울림을 맞는다.
func _scatter(bell: Bell) -> void:
	_age = 0.0
	_rung = 0
	_center = player.global_position
	_spots.clear()
	var toward := (ghosts.nearest(_center) - _center).angle()
	for i in AROUND:
		_spots.append(Vector2(1.0, FLOOR) * Vector2.from_angle(toward + TAU * (i - 0.5) / AROUND) * FAR * wide() + CHEST)
	_spots.append(OVERHEAD)
	for i in _orbs.size():
		_orbs[i].leap(bell.global_position + Bell.ORBS, _center + _spots[i])
	bell.apart = true


func _play(delta: float) -> void:
	_age += delta
	_center = _center.lerp(player.global_position, 1.0 - exp(-FOLLOW * delta))
	for i in _orbs.size():
		_orbs[i].spot = (_center if i < AROUND else player.global_position) + _spots[i]
	if not fighting():
		_gather()
	elif _rung <= AROUND and _age >= FIRST + BEAT * _rung:
		_ring(_rung)
		_rung += 1
	elif _rung > AROUND and _age >= FIRST + BEAT * AROUND + STAY:
		_gather()


func _ring(i: int) -> void:
	_orbs[i].shake()
	_voice.pitch_scale = PITCHES[i]
	_voice.play()
	if i < AROUND:
		_sound(_rings[i], _orbs[i].spot, RADIUS * wide(), PART)
		return
	_sound(_rings[i], player.global_position + CHEST, LAST_RADIUS * wide(), LAST_PART)
	_wave.damage = hit(FAR_PART)
	_wave.spread(player.global_position + CHEST, yields())


func _sound(ring: BellRing, at: Vector2, radius: float, part: float) -> void:
	var near := false
	for boss in ghosts.watch.bosses:
		near = near or at.distance_to(boss.chest()) < radius + boss.data.radius
	ring.damage = hit(part * (BOSS if near else 1.0))
	ring.spread(at, radius)


## 방울 알들이 큰 방울로 돌아가 맺힌다.
func _gather() -> void:
	_age = INF
	for orb in _orbs:
		if orb.visible:
			orb.come_home()
