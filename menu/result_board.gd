class_name ResultBoard
extends Control
## 판이 끝난 뒤에 적는 것들. 왼쪽에 이 밤의 기록, 오른쪽에 다음에 할 일 세 줄, 아래에 받은 엽전과 깨달음.

## 몇째 줄을 골랐는가: 0 한 판 더, 1 엽전 쓰러 가기, 2 메인 화면
signal picked(index: int)

const ROWS: PackedStringArray = ["한 판 더", "엽전 쓰러 가기", "메인 화면"]
const LETTER := 42
const ROW := 56.0
## 기록이 한가운데에서 왼쪽으로 떨어진 거리와 너비. 주인공이 휘두르는 검에 가리지 않는 자리다.
const FAR := 588.0
const WIDE := 292.0
## 값이 없는 한 줄(무엇을 해냈는가)은 조금 크게, 이 너비까지 쓴다.
const DEED := 350.0
const COUNT_SECONDS := 0.8
const GOLD_ON_DARK := Color(0.90, 0.72, 0.34)
const RED_ON_DARK := Color(0.86, 0.34, 0.36)

## 먹이 덮인 어두운 바탕에 적는가
@export var on_dark := true

## [이름, 값, 붉은가]. 값이 비었으면 이름만 한 줄로 적는다.
var _facts: Array[Array] = []
var _coins := 0
var _gift := 0
var _word := ""
var _counted := 0.0

@onready var list: MenuList = $List


func _ready() -> void:
	list.on_dark = on_dark
	list.awake = false
	list.fill(ROWS)
	list.picked.connect(picked.emit)


## facts는 [이름, 값, 붉은가]의 목록. word는 맨 아래에 적을 깨달음 한 줄
func write(facts: Array[Array], coins: int, gift: int, word: String) -> void:
	_facts = facts
	_coins = coins
	_gift = gift
	_word = word
	create_tween().set_ignore_time_scale().tween_method(_count, 0.0, 1.0, COUNT_SECONDS).set_delay(0.35).set_ease(Tween.EASE_OUT)


func _count(part: float) -> void:
	_counted = part
	queue_redraw()


func _draw() -> void:
	var ink := Brush.PAPER if on_dark else Brush.INK
	var middle := size * 0.5
	var top := middle.y - ROW * (_facts.size() - 1) * 0.5 + 6.0
	for i in _facts.size():
		var color: Color = ink if not _facts[i][2] else (RED_ON_DARK if on_dark else Brush.RED)
		if not _facts[i][1]:
			_put(_facts[i][0], middle.x - FAR, top + ROW * i - 8.0, Brush.snug(_facts[i][0], LETTER + 10, DEED), color, 0.0)
			continue
		var tall := Brush.snug(_facts[i][0], LETTER, WIDE - Brush.wide(_facts[i][1], LETTER + 8) - 24.0)
		_put(_facts[i][0], middle.x - FAR, top + ROW * i, tall, Color(color, 0.82 if on_dark else 0.95), 0.0)
		_put(_facts[i][1], middle.x - FAR + WIDE, top + ROW * i, LETTER + 8, color, 1.0)
	_draw_coins(Vector2(middle.x, size.y - 112.0))
	if _word:
		_put(_word, middle.x, size.y - 26.0, 38, ink, 0.5)


func _draw_coins(at: Vector2) -> void:
	var gold := GOLD_ON_DARK if on_dark else Brush.GOLD
	var words := "엽전  +%d" % roundi(_coins * _counted)
	var tall := 74
	var wide := Brush.wide("엽전  +%d" % _coins, tall)
	var side := 62.0
	draw_texture_rect(Brush.COIN, Rect2(at.x - (wide + side + 16.0) * 0.5, at.y - side + 8.0, side, side), false)
	_put(words, at.x - (wide + side + 16.0) * 0.5 + side + 16.0, at.y, tall, gold, 0.0)
	if _gift > 0:
		_put("첫 밤 선물  %d 포함" % _gift, at.x, at.y + 42.0, 34, Color(gold, 0.95), 0.5)


func _put(words: String, x: float, base: float, tall: int, color: Color, part: float) -> void:
	if not on_dark:      # 산줄기 위에서도 읽히게 종이색을 두른다
		draw_string_outline(Brush.FONT, Vector2(x - Brush.wide(words, tall) * part, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, 12, Brush.PAPER)
	Brush.write(self, words, x, base, tall, color, part)
