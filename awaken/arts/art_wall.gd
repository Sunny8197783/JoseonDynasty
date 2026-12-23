extends Art
## 부채, 바람벽: 부채가 커지고, 크게 부칠 때마다 바람이 벽이 되어 화면 끝까지 귀신을 밀어붙인 뒤 한꺼번에 내리친다.

const BIG := 1.5
## 부채를 부치는 간격이 이만큼 길어진다(3.2초가 4초로).
const REST := 1.25
const LINGER := 0.42
## 끝에서 내리치는 세기. 밀리지 않는 무거운 것은 앞머리와 꼬리가 지나갈 때 이것의 두 배로 두 번 맞는다.
const PART := 2.05
const HEAVY_TIMES := 2.0
const KEPT := 2
const CHEST := Vector2(0, -40)

var _walls: Array[WindWall] = []
var _next := 0
var _gale := AudioStreamPlayer.new()
var _crash := AudioStreamPlayer.new()


func wake() -> void:
	var fan := player.arsenal.fan
	fan.big = BIG
	fan.rest = REST
	fan.linger = LINGER
	fan.plain = false
	fan.blew.connect(_blow)
	for i in KEPT:
		var wall := WindWall.new()
		wall.ghosts = ghosts
		wall.crashed.connect(_on_crashed)
		add_strike(wall)
		add_strike(wall.slam)
		add_strike(wall.tail)
		_walls.append(wall)
	_gale.stream = preload("res://player/sound/fan.wav")
	_gale.volume_db = -8.0
	add_child(_gale)
	_crash.stream = preload("res://player/sound/totem.wav")
	_crash.volume_db = -13.0
	add_child(_crash)


func _blow(from: Vector2, aim: Vector2) -> void:
	if not fighting():
		return
	var wall := _walls[_next]
	_next = (_next + 1) % KEPT
	wall.slam.damage = hit(PART)
	wall.damage = hit(PART * HEAVY_TIMES)
	wall.tail.damage = wall.damage
	wall.blow(from - CHEST * 0.4, aim, step().size, player.arena.ground().intersection(ghosts.camera.seen()))
	_gale.pitch_scale = randf_range(0.66, 0.72)
	_gale.play()
	player.arsenal.pounded.emit(0.22)


func _physics_process(_delta: float) -> void:
	for wall in _walls:
		wall.thin = yields()


func _on_crashed(at: Vector2, aim: Vector2) -> void:
	_crash.pitch_scale = randf_range(0.8, 0.88)
	_crash.play()
	player.arsenal.pounded.emit(0.5)
	for i in 5:
		player.ink.spray(at + aim.orthogonal() * (i - 2) * WindWall.HIGH * 0.2, -aim, 0.8)
