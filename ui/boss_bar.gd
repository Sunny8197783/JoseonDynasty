class_name BossBar
extends Control
## 보스의 이름과 남은 체력. 보스가 나타나면 화면 아래에 붉은 붓줄로 그어지고, 쓰러지거나 새벽이 오면 사라진다.
## 마지막 보스의 것은 더 크고, 고비마다 눈금이 있다. 위에 두면 큰 몸의 얼굴을 가려서 아래에 둔다.

const LINE := preload("res://ui/growth_line.png")
const EMPTY := Color(0.11, 0.098, 0.115, 0.28)
const LOST := Color(0.11, 0.098, 0.115, 0.75)
const FULL := Color(0.66, 0.14, 0.19)
const LINE_HIGH := 30.0
## 마지막 보스의 막대: 너비와 높이, 화면 아래에서의 거리, 붓줄의 굵기, 이름의 크기
const GRAND := Vector2(520, 92)
const GRAND_LOW := 8.0
const GRAND_LINE := 42.0
const GRAND_NAME := 56
## 어두운 싸움터에서도 보이게 막대 밑에 까는 종이색
const PAPER := Color(0.945, 0.918, 0.86, 0.92)
const INK := Color(0.11, 0.098, 0.115)
## 고비 눈금이 지나가면 번쩍이는 시간
const FLASH := 0.6

var _boss: Ghost
var _shown := 0.0
var _high := LINE_HIGH
## 고비가 끝나는 체력들과, 저마다 지난 뒤로 흐른 시간
var _marks: Array[float] = []
var _passed: Array[float] = []

@onready var _name: Label = $Name
@onready var _hud: CanvasItem = get_parent()


func _ready() -> void:
	modulate.a = 0.0


func watch(boss: Ghost) -> void:
	_boss = boss
	_shown = 0.0
	_name.text = boss.data.title
	_marks.clear()
	_passed.clear()
	if boss.data.rank == GhostData.Rank.LAST:
		_grow(boss.data.habit as BossHabit)
	create_tween().tween_property(self, "modulate:a", 1.0, 0.5)


## 아래쪽 한가운데에 크게 놓는다.
func _grow(habit: BossHabit) -> void:
	set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	offset_left = -GRAND.x * 0.5
	offset_right = GRAND.x * 0.5
	offset_top = -GRAND_LOW - GRAND.y
	offset_bottom = -GRAND_LOW
	_high = GRAND_LINE
	_name.add_theme_font_size_override(&"font_size", GRAND_NAME)
	_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT      # 가운데에 두면 아래쪽에 선 주인공과 겹친다
	_name.offset_top = -4.0
	_name.offset_bottom = 56.0
	for phase in habit.phases:
		if phase.until > 0.0:
			_marks.append(phase.until)
			_passed.append(-1.0)


func _process(delta: float) -> void:
	if not _boss:
		return
	_shown = lerpf(_shown, _boss.vigor(), 1.0 - exp(-5.0 * delta))
	if not _marks.is_empty() and _hud.modulate.a < 0.8:      # 표시가 다시 나타날 때 왼쪽부터 그어진다
		_shown = 0.0
	for i in _marks.size():
		if _passed[i] >= 0.0:
			_passed[i] += delta
		elif _boss.vigor() <= _marks[i] + 0.001:
			_passed[i] = 0.0
	queue_redraw()
	if _boss.leaving():
		_boss = null
		_shown = 0.0
		create_tween().tween_property(self, "modulate:a", 0.0, 0.8)


func _draw() -> void:
	var left := _boss.vigor() if _boss else 0.0
	if not _marks.is_empty():
		_stroke(1.0, PAPER)
	_stroke(1.0, EMPTY)
	_stroke(maxf(_shown, left), LOST)
	_stroke(minf(left, _shown), FULL)
	for i in _marks.size():
		_notch(_marks[i], _passed[i])


func _stroke(part: float, color: Color) -> void:
	var span := LINE.get_size()
	draw_texture_rect_region(LINE, Rect2(0, size.y - _high, size.x * part, _high), Rect2(0, 0, span.x * part, span.y), color)


## 고비 눈금. 위아래로 삐져나온 붓 한 획이고, 넘기는 순간 커졌다 가라앉는다.
func _notch(part: float, since: float) -> void:
	var swell := 0.0 if since < 0.0 else maxf(1.0 - since / FLASH, 0.0)
	var at := Vector2(size.x * part, size.y - _high * 0.5)
	var tall := _high * (0.46 + 0.5 * swell)
	for side: Array in [[PAPER, 9.0], [INK, 4.5]]:
		var wide: float = side[1] * (1.0 + swell)
		var more := (side[1] as float) * 0.35
		draw_colored_polygon(PackedVector2Array([at + Vector2(wide * 0.6, -tall - more), at + Vector2(wide * 0.35, tall * 0.5), at + Vector2(-wide * 0.15, tall + more),
			at + Vector2(-wide * 0.55, tall * 0.4), at + Vector2(-wide * 0.3, -tall)]), side[0])
