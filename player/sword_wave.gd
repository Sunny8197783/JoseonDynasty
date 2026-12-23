class_name SwordWave
extends Strike
## 벨 때 날아가는 먹 검기 하나. 달리던 속도(push)만큼 더 빨리 나간다. 그림은 공방에서 만든 먹 검기(4×4칸, 왼쪽으로 나아감)이고, 날아가며 마른다.

const SPEED := 640.0
const SECONDS := 0.6
const LAST_FRAME := 15
## 이만큼 날아갈 때마다 먹이 떨어진다.
const SHED_EVERY := 24.0

## 먹을 떨어뜨릴 종이
var ink: InkMarks

var _flight: Tween
var _last := Vector2.ZERO


func _init() -> void:
	texture = preload("res://player/sword_wave.png")
	hframes = 4
	vframes = 4
	offset = Vector2(34.0, -10.0)      # 초승달이 칸의 왼쪽에 있어 가운데로 옮긴다
	top_level = true
	z_index = 1
	hide()


## far는 보통보다 몇 배 멀리 가는가
func fly(from: Vector2, toward: Vector2, push := 0.0, size := 1.0, far := 1.0) -> void:
	if _flight:
		_flight.kill()
	global_position = from
	aim = toward
	volley += 1
	_last = from
	rotation = aim.angle() - PI
	frame = 0
	scale = Vector2(0.42, 0.40) * size
	show()
	_flight = create_tween().set_parallel()
	_flight.tween_property(self, ^"global_position", from + aim * (SPEED * far + push) * SECONDS, SECONDS)
	_flight.tween_property(self, ^"frame", LAST_FRAME, SECONDS).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	_flight.tween_property(self, ^"scale", Vector2(0.80, 0.80) * size, SECONDS * 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	_flight.chain().tween_callback(hide)
	ink.crescent(from, aim, 0.62 * size)


## 날아가는 초승달에서 먹이 떨어져, 지나간 길이 초승달 폭만큼 남는다. 마를수록 드물어진다.
func _process(_delta: float) -> void:
	if not visible or global_position.distance_to(_last) < SHED_EVERY:
		return
	_last = global_position
	ink.shed(global_position, aim, scale.y, 1.0 - float(frame) / LAST_FRAME)


## 초승달이 지나는 폭 안에 들었는가. 다 마른 끝무렵의 검기는 베지 못한다.
func touches(at: Vector2, radius: float) -> bool:
	var near := (at - global_position).rotated(-aim.angle())
	return frame < LAST_FRAME - 2 and near.x > -62.0 * scale.x - radius and near.x < 30.0 * scale.x + radius and absf(near.y) < 98.0 * scale.y + radius
