class_name Lair
extends Node2D
## 두억시니 싸움터의 풍경. 위쪽 너머에는 검은 봉우리 다섯과 붉은 달, 둘레에는 죽은 숲이 있고, 바닥은 타고 갈라졌다.
## 싸우는 자리에는 바닥에 깔린 것(자국, 쓰러진 장승, 뼈)만 있고 아무 데도 부딪히지 않는다. 맵(Arena)의 아이로 들어간다.

const SKY := preload("res://map/lair_sky.png")
const MOON := preload("res://map/lair_moon.png")
const PEAK_A := preload("res://map/lair_peak1.png")
const PEAK_B := preload("res://map/lair_peak2.png")
const WOODS := preload("res://map/lair_woods.png")
const TREE := preload("res://map/lair_tree.png")
const BROKEN := preload("res://map/lair_broken.png")
const POST := preload("res://map/lair_post.png")
const BONES := preload("res://map/lair_bones.png")
const DARK := preload("res://map/lair_dark.gdshader")
const FLOOR_MARKS: Array[Texture2D] = [preload("res://map/lair_scorch.png"), preload("res://map/lair_crack1.png"), preload("res://map/lair_crack2.png")]

## 봉우리: 그림, 가운데에서 옆으로, 아래 끝의 높이, 배수(가로가 음수면 뒤집는다), 옅음, 먼 만큼 늦게 따라오는 정도.
## 일월오봉도와 거꾸로, 한가운데가 가장 낮고 그 자리에 달이 걸린다.
const PEAKS: Array[Array] = [
	[PEAK_A, 0.0, 120.0, Vector2(1.10, 0.46), 0.92, 0.26],
	[PEAK_B, -400.0, 110.0, Vector2(1.30, 1.04), 0.96, 0.20],
	[PEAK_A, 410.0, 110.0, Vector2(-1.22, 1.00), 0.96, 0.20],
	[PEAK_A, -850.0, 110.0, Vector2(1.60, 1.36), 1.0, 0.14],
	[PEAK_B, 860.0, 110.0, Vector2(-1.72, 1.32), 1.0, 0.14],
]
## 달의 자리(가운데에서 옆으로, 높이)와 배수
const MOON_AT := Vector2(0, -205)
const MOON_BIG := 0.98
const MOON_FAR := 0.34
## 숲: 가운데에서 옆으로, 아래 끝의 높이, 배수. 한가운데 숲길이 달 밑으로 열려 있다.
const TREES: Array[Array] = [
	[-1160.0, 200.0, Vector2(0.86, 0.66)], [1180.0, 200.0, Vector2(-0.90, 0.68)], [0.0, 205.0, Vector2(1.16, 0.70)],
]
## 둘레에 선 것들: 그림, 밑동의 자리, 배수, 기울기
const AROUND: Array[Array] = [
	[TREE, Vector2(-70, 420), Vector2(0.95, 0.95), 0.05], [BROKEN, Vector2(-120, 820), Vector2(-0.8, 0.8), 0.0],
	[TREE, Vector2(-90, 1230), Vector2(-0.9, 0.9), -0.04], [POST, Vector2(8, 640), Vector2(0.62, 0.62), -0.10],
	[TREE, Vector2(2290, 380), Vector2(-0.95, 0.95), -0.05], [BROKEN, Vector2(2330, 760), Vector2(0.8, 0.8), 0.0],
	[TREE, Vector2(2300, 1180), Vector2(0.9, 0.9), 0.04], [POST, Vector2(2200, 990), Vector2(-0.58, 0.58), 0.16],
	[BONES, Vector2(-10, 1010), Vector2(0.55, 0.55), 0.0], [BONES, Vector2(2215, 560), Vector2(-0.6, 0.6), 0.0],
	[BONES, Vector2(470, 84), Vector2(0.5, 0.5), 0.0],
	[POST, Vector2(1690, 92), Vector2(0.56, 0.56), 0.12],
]
## 바닥 자국: 그림 번호, 자리, 배수, 돌림, 짙기
const MARKS: Array[Array] = [
	[0, Vector2(430, 400), 1.0, 0.2, 0.75], [0, Vector2(1640, 300), 0.9, 2.9, 0.7], [0, Vector2(1760, 960), 1.15, 3.3, 0.75], [0, Vector2(620, 1040), 1.0, 0.0, 0.7],
	[0, Vector2(1130, 700), 1.3, 0.1, 0.55],
	[1, Vector2(1090, 680), 1.05, 0.0, 0.55], [2, Vector2(340, 820), 1.0, 0.0, 0.5], [1, Vector2(1800, 610), 0.85, PI, 0.5], [2, Vector2(1360, 1090), 0.95, PI, 0.5], [2, Vector2(700, 300), 0.9, 0.0, 0.5],
]

## 싸우는 자리에 쓰러져 반쯤 묻힌 것들: 그림, 가운데 자리, 배수, 돌림, 짙기. 붉은 자국과 발밑에 깔린다.
const FALLEN: Array[Array] = [
	[POST, Vector2(610, 560), Vector2(0.46, 0.46), 1.02, 0.62], [POST, Vector2(1610, 640), Vector2(-0.44, 0.44), -0.98, 0.60], [POST, Vector2(930, 1120), Vector2(0.42, 0.42), 1.16, 0.56],
	[BONES, Vector2(800, 330), Vector2(0.44, 0.40), 0.05, 0.60], [BONES, Vector2(1500, 960), Vector2(-0.48, 0.44), -0.06, 0.62], [BONES, Vector2(330, 940), Vector2(0.46, 0.42), 0.08, 0.60],
	[BONES, Vector2(1880, 420), Vector2(-0.42, 0.38), 0.0, 0.58], [BROKEN, Vector2(1290, 450), Vector2(0.34, 0.30), 0.0, 0.42], [BROKEN, Vector2(480, 1130), Vector2(-0.40, 0.34), 0.0, 0.42],
]
## 바닥 위쪽에 어린 달빛: 가운데에서 옆으로와 높이, 크기, 빛깔
const SHINE_AT := Vector2(0, 150)
const SHINE_SIZE := Vector2(1500, 620)
const SHINE := Color(0.60, 0.10, 0.14, 0.26)

var _arena: Arena
var _shine := GradientTexture2D.new()
var _dark := ColorRect.new()
var _sky: Sprite2D
var _moon: Sprite2D
## 멀리 있어 늦게 따라오는 것과, 제자리의 x와 늦는 정도
var _far: Dictionary[Node2D, Vector2] = {}


func _ready() -> void:
	_arena = get_parent()
	texture_repeat = TEXTURE_REPEAT_DISABLED      # 바닥처럼 이어 붙이면 그림 끝에 줄이 생긴다
	var middle := _arena.size.x * 0.5
	var view := _arena.view_limit()
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.45, 1.0])
	fade.colors = PackedColorArray([SHINE, Color(SHINE, SHINE.a * 0.5), Color(SHINE, 0.0)])
	_shine.gradient = fade
	_shine.fill = GradientTexture2D.FILL_RADIAL
	_shine.fill_from = Vector2(0.5, 0.5)
	_shine.fill_to = Vector2(1.0, 0.5)
	_shine.width = 128
	_shine.height = 128
	var noise := FastNoiseLite.new()
	noise.frequency = 0.02
	noise.seed = 9
	var blot := NoiseTexture2D.new()
	blot.width = 256
	blot.height = 256
	blot.seamless = true
	blot.noise = noise
	_dark.material = ShaderMaterial.new()
	(_dark.material as ShaderMaterial).shader = DARK
	(_dark.material as ShaderMaterial).set_shader_parameter(&"blot", blot)
	_dark.position = view.position
	_dark.size = view.size
	_dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dark)
	_sky = _stand(SKY, Vector2(middle, 96), Vector2.ONE)
	_sky.scale = Vector2(view.size.x * 1.1 / SKY.get_width(), (96.0 - view.position.y) / SKY.get_height())
	_moon = _stand(MOON, Vector2(middle + MOON_AT.x, MOON_AT.y), Vector2.ONE * MOON_BIG)
	_moon.offset.y = -MOON.get_height() * 0.5
	_far[_moon] = Vector2(_moon.position.x, MOON_FAR)
	for peak in PEAKS:
		var made := _stand(peak[0], Vector2(middle + peak[1], peak[2]), peak[3])
		made.modulate.a = peak[4]
		_far[made] = Vector2(made.position.x, peak[5])
	for wood in TREES:
		var made := _stand(WOODS, Vector2(middle + wood[0], wood[1]), wood[2])
		_far[made] = Vector2(made.position.x, 0.05)
	for thing in AROUND:
		_stand(thing[0], thing[1], thing[2]).rotation = thing[3]


## 밑동이 at에 오게 세운다.
func _stand(picture: Texture2D, at: Vector2, big: Vector2) -> Sprite2D:
	var made := Sprite2D.new()
	made.texture = picture
	made.centered = false
	made.offset = Vector2(-picture.get_width() * 0.5, -picture.get_height())
	made.position = at
	made.scale = big
	add_child(made)
	return made


func _process(_delta: float) -> void:
	var hall := _arena.ground()
	var look := _dark.material as ShaderMaterial
	look.set_shader_parameter(&"hall", Vector4(hall.position.x, hall.position.y, hall.end.x, hall.end.y))
	look.set_shader_parameter(&"thick", lerpf(0.70, 1.0, _arena.tightness()))
	var eye := get_viewport().get_camera_2d().get_screen_center_position().x - _arena.size.x * 0.5
	for thing in _far:
		thing.position.x = _far[thing].x + eye * _far[thing].y


## 날이 밝아 온다. part(0~1)만큼 하늘이 트고 달이 바랜다.
func lift(part: float) -> void:
	_sky.self_modulate = Color.WHITE.lerp(Color(2.1, 2.0, 1.95), part)
	_moon.modulate = Color.WHITE.lerp(Color(1.5, 1.4, 1.35, 0.25), part)


## 바닥에 어린 달빛과 타고 갈라진 자국, 쓰러진 것들
func _draw() -> void:
	draw_texture_rect(_shine, Rect2(Vector2(_arena.size.x * 0.5, 0.0) + SHINE_AT - SHINE_SIZE * 0.5, SHINE_SIZE), false)
	for mark in MARKS:
		var picture := FLOOR_MARKS[mark[0]]
		draw_set_transform(mark[1], mark[3], Vector2.ONE * mark[2])
		draw_texture(picture, -picture.get_size() * 0.5, Color(1, 1, 1, mark[4]))
	for thing in FALLEN:
		var picture: Texture2D = thing[0]
		draw_set_transform(thing[1] + Vector2(0, 14), 0.0, Vector2(0.52, 0.34))      # 밑에 고인 그을음. 바닥에서 떠 보이지 않게 한다
		draw_texture(FLOOR_MARKS[0], -FLOOR_MARKS[0].get_size() * 0.5, Color(1, 1, 1, 0.95))
		draw_set_transform(thing[1], thing[3], thing[2])
		draw_texture(picture, -picture.get_size() * 0.5, Color(1, 1, 1, thing[4]))
	draw_set_transform(Vector2.ZERO)
