class_name HeroGlow
extends Sprite2D
## 보스의 큰 몸 앞에 선 주인공 둘레에 어리는 옅은 종이빛. 검은 털과 검은 옷 위에서도 주인공이 또렷하다.

const PAPER := Color(0.925, 0.894, 0.824)
const SIZE := Vector2(176, 188)
## 발에서 빛의 가운데까지의 높이
const HIGH := 40.0
## 보스 앞에 섰을 때와, 어두운 싸움터에 그냥 서 있을 때의 짙기
const COVERED := 0.62
const DARK := 0.20
const SPEED := 3.0


func _init() -> void:
	var fade := Gradient.new()
	fade.offsets = PackedFloat32Array([0.0, 0.35, 1.0])
	fade.colors = PackedColorArray([Color(PAPER, 1.0), Color(PAPER, 0.62), Color(PAPER, 0.0)])
	var light := GradientTexture2D.new()
	light.gradient = fade
	light.fill = GradientTexture2D.FILL_RADIAL
	light.fill_from = Vector2(0.5, 0.5)
	light.fill_to = Vector2(1.0, 0.5)
	light.width = 96
	light.height = 96
	texture = light
	scale = SIZE / 96.0
	offset = Vector2(0.0, -HIGH / scale.y)
	z_index = 1      # 귀신들 위, 주인공의 몸 아래
	modulate.a = 0.0


## 주인공의 발밑을 따라다닌다. much는 되어야 할 짙기
func follow(feet: Vector2, much: float, delta: float) -> void:
	modulate.a = move_toward(modulate.a, much, SPEED * delta)
	visible = modulate.a > 0.0
	position = feet + Vector2(0.0, -1.0)      # 휘날리는 목도리보다 뒤에 그려진다
