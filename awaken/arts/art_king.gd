extends Art
## 호랑이, 산의 임금: 호랑이가 세 번 달려올 때마다 이마에 王을 쓴 임금 호랑이가 함께 온다. 귀신이 가장 많은 곳에 멈춰 서서 포효하면, 둘레의 귀신이 주저앉는다.

## 몇 번에 한 번 오는가. 여느 호랑이도 임금을 따라 조금 더 자주 온다.
const TURN := 3
const HASTE := 1.2
const RUN_PART := 1.5
## 포효의 힘은 둘레의 귀신들이 나눠 받는다. 하나뿐이면 혼자 다 받는다(MOST까지).
const POWER := 30.0
const LEAST := 0.85
const MOST := 6.0
const COWER := 2.0
## 포효가 닿는 거리: 앞쪽 부채꼴과 몸 둘레
const FAR := 440.0
const NEAR := 200.0
const SPREAD := 1.05
const FLOOR := 0.72
## 귀신이 얼마나 모였는지 볼 때의 거리와, 멈춰 서는 곳이 주인공에게서 떨어지는 거리
const FLOCK := 230.0
const APART := 230.0
const BEHIND := 120.0
## 먹 물결 세 줄
const WAVE := preload("res://awaken/roar_wave.png")
const WAVES := 3
const WAVE_GAP := 0.15
const WAVE_SECONDS := 0.56
## 물결 그림의 반지름
const WAVE_RADIUS := 372.0


## 포효가 닿는 부채꼴
class Roar:
	extends Strike
	const CHEST := Vector2(0, -36)
	var side := -1.0
	var size := 1.0
	var ticks := 0

	func live() -> bool:
		return ticks > 0

	func way_at(at: Vector2) -> Vector2:
		return global_position.direction_to(at)

	func touches(at: Vector2, radius: float) -> bool:
		var gap := at - CHEST - global_position
		gap.y /= FLOOR
		var far := gap.length() - radius
		return far < NEAR * size or (far < FAR * size and absf(Vector2(gap.x * side, gap.y).angle()) < SPREAD)


var _calls := TURN - 1      # 깨닫자마자 한 번 온다
var _age := INF
var _roar := Roar.new()
var _king := KingTiger.new()
var _waves := Node2D.new()
var _drying := ShaderMaterial.new()
var _voice := AudioStreamPlayer.new()


func wake() -> void:
	_waves.z_index = -2
	_drying.shader = preload("res://awaken/roar.gdshader")
	_waves.material = _drying
	_waves.draw.connect(_draw_waves)
	add_child(_waves)
	_roar.force = 0.0
	add_strike(_roar)
	_king.ink = player.ink
	_king.roared.connect(_on_roared)
	add_strike(_king)
	_voice.stream = preload("res://player/sound/tiger.wav")
	add_child(_voice)
	ghosts.hit.connect(_on_hit)
	var tigers := player.arsenal.tigers
	tigers.haste = HASTE
	tigers.rushed.connect(_on_rushed)
	tigers.hurry(0.6)


func _physics_process(delta: float) -> void:
	_roar.ticks -= 1
	if not _king.away():
		_king.clear = Veil.over(self, _king.box())
	if _age < 2.0:
		_age += delta
		_drying.set_shader_parameter(&"keep", player.global_position + Vector2(0, -36))
		_waves.queue_redraw()


func _on_rushed() -> void:
	_calls += 1
	if _calls < TURN or not _king.away() or not fighting():
		return
	_calls = 0
	var view := ghosts.camera.seen()
	var middle := _thickest(view)
	var side := 1.0 if randf() < 0.5 else -1.0      # 달려오는 쪽
	var gap := player.global_position - middle
	if gap.x * side > 0.0 and absf(gap.y) < 110.0:      # 주인공을 밟고 지나오지 않는다
		side = -side
	var stop := middle + Vector2(side * BEHIND, 0.0)
	var room := stop - player.global_position
	if room.length() < APART:
		stop = player.global_position + (room.normalized() if room != Vector2.ZERO else Vector2(side, 0.0)) * APART
	var inside := view.grow_individual(-190.0, -230.0, -190.0, -50.0)
	stop = stop.clamp(inside.position, inside.end)
	var half := view.size.x * 0.5 + 260.0
	var from := Vector2(view.get_center().x + side * half, stop.y + randf_range(-40.0, 40.0))
	_king.damage = hit(RUN_PART)
	_king.come(from, stop, view.size.x + 520.0, step().size)


## 화면 안에서 귀신이 가장 많이 모인 곳. 보스는 여럿 몫이고, 주인공 바로 곁은 덜 고른다.
func _thickest(view: Rect2) -> Vector2:
	var here := player.global_position
	var crowd: Array[Ghost] = ghosts.around(here, view.size.x * 0.5).filter(func(ghost: Ghost) -> bool: return view.has_point(ghost.global_position))
	var best := here + Vector2(APART, 0.0)
	var most := -INF
	@warning_ignore("integer_division")
	for i in range(0, crowd.size(), maxi(crowd.size() / 14, 1)):
		var at := crowd[i].global_position
		var worth := 9.0 if crowd[i].data.boss else 0.0
		var sum := Vector2.ZERO
		var count := 0
		for other in crowd:
			if other.global_position.distance_to(at) < FLOCK:
				sum += other.global_position
				count += 1
		worth += count - (4.0 if at.distance_to(here) < APART else 0.0)
		if worth > most:
			most = worth
			best = at if crowd[i].data.boss else sum / count
	return best


func _on_roared() -> void:
	_age = 0.0
	_roar.global_position = _king.global_position
	_roar.side = signf(_king.aim.x)
	_roar.size = wide()
	var count := 0
	for ghost in ghosts.around(_king.global_position, FAR * wide() + 60.0):
		count += int(_roar.touches(ghost.chest(), ghost.data.radius))
	_roar.damage = hit(clampf(POWER / maxi(count, 1), LEAST, MOST))
	_roar.volley += 1
	_roar.swing = Strike.next_swing()
	_roar.ticks = 4
	_voice.pitch_scale = randf_range(0.66, 0.72)
	_voice.volume_db = -5.0
	_voice.play()
	player.ink.thud(_king.global_position, Vector2(110.0, 22.0))
	player.arsenal.pounded.emit(0.6)


func _on_hit(ghost: Ghost, strike: Strike) -> void:
	if strike == _roar:
		ghost.grip.hold(COWER, true)


## 입에서 부채꼴로 퍼져 나가는 붓획 세 줄. 바닥에 그린다.
func _draw_waves() -> void:
	var from := _roar.global_position + Vector2(40.0 * _roar.side, -30.0)
	var floor_shape := Transform2D(0.0, Vector2(_roar.side, FLOOR), 0.0, from)
	for i in WAVES:
		var t := (_age - i * WAVE_GAP) / WAVE_SECONDS
		if t < 0.0 or t > 1.0:
			continue
		var far := lerpf(0.22, 1.0 - 0.10 * i, ease(t, 0.42)) * FAR * wide() / WAVE_RADIUS
		_waves.draw_set_transform_matrix(floor_shape * Transform2D(0.0, Vector2.ONE * far, 0.0, Vector2.ZERO))
		_waves.draw_texture(WAVE, Vector2(0.0, -WAVE.get_height() * 0.5), Color(1, 1, 1, (1.0 - smoothstep(0.35, 1.0, t)) * yields()))
	_waves.draw_set_transform_matrix(Transform2D.IDENTITY)
