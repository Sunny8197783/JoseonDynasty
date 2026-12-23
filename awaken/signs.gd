class_name Signs
extends Node2D
## 깨달음이 무르익었음을 싸움터에서 알린다. 풍경이 울고, 주인공 발밑에서 노란 붓이 동그라미를 그린다. 고를 때까지 옅게 남는다.

const INK := Color(0.09, 0.08, 0.095)
const GOLD := Color(0.81, 0.62, 0.24)
const RING := 74.0
const STROKE := 7.0
const FLOOR := 0.62
## 붓이 한 바퀴 도는 시간과, 다 돈 뒤의 짙기
const DRAW := 0.8
const REST := 0.55
const PIECES := 56

@export var awakenings: Awakenings
@export var player: Player

var _age := 0.0
var _ripe := false

@onready var _chime: AudioStreamPlayer = $Chime


func _ready() -> void:
	z_index = -3      # 바닥에 깔려 주인공과 귀신을 가리지 않는다
	awakenings.ripened.connect(_on_ripened)
	awakenings.woke.connect(func(_way: Awakening) -> void: _look())


func _on_ripened(_path: WeaponPath) -> void:
	_age = 0.0
	_chime.pitch_scale = randf_range(0.96, 1.05)
	_chime.play()
	_look()


func _look() -> void:
	_ripe = not awakenings.ripe().is_empty()
	queue_redraw()


func _process(delta: float) -> void:
	if _ripe:
		_age += delta
		queue_redraw()


func _draw() -> void:
	if not _ripe or player.fallen() or awakenings.night.over:
		return
	var part := ease(minf(_age / DRAW, 1.0), 0.6)
	var there := lerpf(1.0, REST + 0.12 * sin(_age * 5.0), smoothstep(DRAW, DRAW + 0.6, _age))
	draw_set_transform(player.global_position, 0.0, Vector2(1.0, FLOOR))
	draw_arc(Vector2.ZERO, RING, 0.0, TAU, 64, Color(INK, 0.22), 3.0, true)
	var many := maxi(3, int(PIECES * part))
	for i in many:
		var from := -PI * 0.5 + TAU * part * i / many
		var ends := minf(minf(i + 1.0, many - i) / 4.0, 1.0)      # 붓이 닿고 떨어지는 두 끝만 가늘다
		draw_arc(Vector2.ZERO, RING, from, from + TAU * part / many + 0.03, 4, Color(GOLD, there), STROKE * ends * (1.0 + 0.14 * sin(i * 1.7)), true)
