class_name Daybreak
extends Control
## 두억시니를 이긴 새벽. 아래에서부터 종이빛이 번져 싸움터를 덮고, 겹겹의 산줄기 너머로 해가 반쯤 떠오르고, 주인공이 그 앞에 선다.
## 먹 장막(Veil)보다 아래에 놓여서, 판을 떠날 때는 장막이 이것까지 덮는다.

const SUN := preload("res://ui/sun.png")
const SHADOW := preload("res://player/shadow.png")
const FAR := preload("res://menu/dawn_far.png")
const MID := preload("res://menu/dawn_mid.png")
const NEAR := preload("res://menu/dawn_near.png")

## 모든 자리는 화면 한가운데에서 잰다.
const SUN_AT := Vector2(170, -74)
const SUN_SIDE := 214.0
## 해가 이만큼 아래에서 떠오른다.
const SUN_DEEP := 160.0
const FAR_TOP := -210.0
const MID_TOP := -110.0
const NEAR_TOP := 14.0
## 주인공의 발과, 그림이 들어가는 칸
const FOOT := 176.0
const HERO := Vector2(320, 236)
## 종이가 다 번지는 시간, 해와 산이 자리를 잡는 시간
const SPREAD_SECONDS := 1.9
const RISE_SECONDS := 2.6

var _job: Job
## 산과 해가 드러난 정도(0~1)
var _shown := 0.0

@onready var _paper: ColorRect = $Paper


func _ready() -> void:
	resized.connect(_fit)


## 날이 밝는다.
func rise(job: Job) -> void:
	_job = job
	var noise := FastNoiseLite.new()
	noise.frequency = 0.012
	noise.seed = 9
	var blot := NoiseTexture2D.new()
	blot.width = 256
	blot.height = 256
	blot.seamless = true
	blot.noise = noise
	_put(&"blot", blot)
	_fit()
	show()
	var spread := create_tween().set_ignore_time_scale().set_parallel()
	spread.tween_method(func(to: float) -> void: _put(&"rise", to), 0.0, 1.0, SPREAD_SECONDS).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	spread.tween_method(_reveal, 0.0, 1.0, RISE_SECONDS).set_delay(SPREAD_SECONDS * 0.5).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)


func _fit() -> void:
	_put(&"size", size)
	_put(&"sun", size * 0.5 + SUN_AT)
	queue_redraw()


func _put(what: StringName, to: Variant) -> void:
	(_paper.material as ShaderMaterial).set_shader_parameter(what, to)


func _reveal(to: float) -> void:
	_shown = to
	_put(&"glow", to)
	queue_redraw()


func _draw() -> void:
	if not _job:
		return
	var there := smoothstep(0.0, 0.4, _shown)
	var low := 1.0 - _shown
	var sun := size * 0.5 + SUN_AT + Vector2(0.0, SUN_DEEP * low)
	var out := smoothstep(0.4, 0.5, _shown)      # 산이 다 짙어진 뒤에 나와야 산에 비쳐 동그랗게 보이지 않는다
	draw_texture_rect(SUN, Rect2(sun - Vector2.ONE * SUN_SIDE * 0.5, Vector2.ONE * SUN_SIDE), false, Color(1, 1, 1, out))
	_ridge(FAR, FAR_TOP + 14.0 * low, there)
	_ridge(MID, MID_TOP + 26.0 * low, there)
	_ridge(NEAR, NEAR_TOP + 40.0 * low, there)
	var foot := size * 0.5 + Vector2(0.0, FOOT)
	draw_texture_rect(SHADOW, Rect2(foot - Vector2(150.0, 34.0), Vector2(300, 62)), false, Color(1, 1, 1, 0.7 * there))
	Brush.fit(self, _job.portrait, Rect2(foot - Vector2(HERO.x * 0.5, HERO.y), HERO), Color(1, 1, 1, there), true)


## 산줄기 한 겹. 화면 가운데에 맞추고, 그림보다 넓은 창에서는 옆으로 늘인다.
func _ridge(picture: Texture2D, top: float, there: float) -> void:
	var wide := maxf(picture.get_width(), size.x)
	draw_texture_rect(picture, Rect2((size.x - wide) * 0.5, size.y * 0.5 + top, wide, picture.get_height()), false, Color(1, 1, 1, there))
