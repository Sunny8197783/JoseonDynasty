extends Art
## 신칼, 장군 내림: 돌던 신칼이 등 뒤에 선 장군의 손에 모여 큰 신칼이 되고, 앞을 크게 쓸어 벤 뒤 다시 흩어진다.
## 장군은 평소에 옅게 서 있고, 벨 때만 짙어진다.

const EVERY := 2.6
const REACH := 470.0
const SWEEP := 0.20
const PART := 3.4
## 보스가 닿는 데 있으면 그쪽을 베고, 이만큼 세다.
const BOSS_PART := 5.4
const RADIUS := 340.0
const FLOOR := 0.70
const CHEST := Vector2(0, -36)
const TALL := 0.60
## 장군 그림에서 칼을 쥔 손, 큰 신칼 그림에서 손이 쥐는 곳
const HAND := Vector2(37, 346)
const GRIP := Vector2(96, 488)
## 칼자루 위에 얹는 주먹 그림이 몸 그림에서 놓이는 자리
const FIST := Vector2(0, 300)
## 평소에 칼이 선 각도
const REST := 1.36
const PALE := 0.30
const DEEP := 0.74


## 앞쪽 반 바퀴를 쓸어 베는 한 번
class Sweep:
	extends Strike
	var side := -1.0
	var size := 1.0
	var ticks := 0

	func live() -> bool:
		return ticks > 0

	func way_at(at: Vector2) -> Vector2:
		return global_position.direction_to(at)

	func touches(at: Vector2, radius: float) -> bool:
		var gap := at - CHEST - global_position
		return gap.x * side > -70.0 and Vector2(gap.x, gap.y / FLOOR).length() < RADIUS * size + radius


var _until := 0.7
var _age := INF
var _side := -1.0
var _sweep := Sweep.new()
var _body := Node2D.new()
var _picture := Sprite2D.new()
var _blade := Sprite2D.new()
var _fist := Sprite2D.new()
var _trail := Line2D.new()
var _gong := AudioStreamPlayer.new()


func wake() -> void:
	_picture.texture = preload("res://awaken/general.png")
	_picture.centered = false
	_picture.offset = Vector2(-_picture.texture.get_width() * 0.49, -_picture.texture.get_height())
	_blade.texture = preload("res://awaken/general_blade.png")
	_blade.centered = false
	_blade.offset = -GRIP
	_blade.position = _picture.offset + HAND
	_fist.texture = preload("res://awaken/general_fist.png")      # 칼자루를 감싸 쥔 손가락이 자루 앞에 보인다
	_fist.centered = false
	_fist.offset = _picture.offset + FIST
	_body.z_index = -2
	_body.scale = Vector2.ONE * TALL
	_body.add_child(_picture)
	_body.add_child(_blade)
	_body.add_child(_fist)
	add_child(_body)
	_body.global_position = player.global_position
	_trail.texture = preload("res://ui/big_stroke.png")
	_trail.texture_mode = Line2D.LINE_TEXTURE_STRETCH
	_trail.default_color = Color(0.07, 0.06, 0.075)
	_trail.width = 120.0
	_trail.z_index = -3      # 칼이 획의 맨 앞에 보이게
	_trail.material = ScreenCut.DRY
	add_child(_trail)
	_sweep.force = 1.5
	add_strike(_sweep)
	_gong.stream = preload("res://awaken/sound/gong.wav")
	add_child(_gong)


func _physics_process(delta: float) -> void:
	_age += delta
	_sweep.ticks -= 1
	_until -= delta
	if _until <= 0.0 and fighting():
		var at := player.global_position
		var boss := ghosts.watch.here() and ghosts.watch.spot().distance_to(at) < REACH
		var near := PackedVector2Array([ghosts.watch.spot()]) if boss else PackedVector2Array(ghosts.nearest_many(at, 1, REACH))
		if not near.is_empty():
			_until = EVERY / pace()
			_swing(1.0 if near[0].x > at.x else -1.0, BOSS_PART if boss else PART)
	_show(delta)


func _swing(side: float, part: float) -> void:
	_side = side
	_age = 0.0
	_sweep.side = side
	_sweep.size = wide()
	_sweep.damage = hit(part)
	_sweep.volley += 1
	_sweep.swing = Strike.next_swing()
	_sweep.global_position = player.global_position
	_sweep.ticks = 6
	_gong.pitch_scale = randf_range(1.25, 1.35)
	_gong.volume_db = -17.0
	_gong.play()
	player.arsenal.pounded.emit(0.35)


func _show(delta: float) -> void:
	_body.global_position = _body.global_position.lerp(player.global_position + Vector2(0, 26), 1.0 - exp(-9.0 * delta))
	_body.scale.x = move_toward(_body.scale.x, -_side * TALL, delta * 6.0)
	var part := ease(clampf(_age / SWEEP, 0.0, 1.0), 0.5)
	var back := smoothstep(0.34, 0.66, _age)
	var awake := 1.0 - back
	var there := float(not player.fallen())
	_picture.modulate.a = lerpf(PALE, DEEP, awake) * there
	_blade.modulate.a = awake * there      # 평소에는 신칼로 흩어져 돌고 있다
	_fist.modulate.a = _blade.modulate.a
	_blade.rotation = lerpf(lerpf(REST + 0.5, -0.16, part), REST, back) - PI * 0.5
	var knives := player.arsenal.knives
	knives.thick = lerpf(1.0, 0.0, awake)
	knives.far = lerpf(0.45, 1.0, smoothstep(0.34, 0.9, _age))      # 장군의 손에서 다시 퍼져 나온다
	_draw_trail(part)


func _draw_trail(part: float) -> void:
	var points := PackedVector2Array()
	if _age < 0.6:
		var size := _sweep.size
		for i in 25:
			var turn := lerpf(-1.75, lerpf(-1.75, 1.35, part), i / 24.0)
			points.append(_sweep.global_position + Vector2(cos(turn) * _side, sin(turn) * FLOOR) * (RADIUS - 70.0) * size)
		_trail.width = 120.0 * size * smoothstep(0.0, 0.7, part)      # 짧을 때 굵으면 네모난 덩어리로 보인다
	_trail.points = points
	_trail.default_color.a = (1.0 - smoothstep(0.18, 0.58, _age)) * yields()
