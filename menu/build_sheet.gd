class_name BuildSheet
extends Control
## 멈춤 화면 오른쪽에 걸리는 족자. 지금까지 익힌 무기와 능력치를 모두 보인다. 아무것도 익히지 않았으면 걸리지 않는다.

const FONT := preload("res://ui/font/NanumBrushScript-Regular.ttf")
const ICONS := preload("res://ui/icons.png")
const INK := Color(0.11, 0.098, 0.115)
const RED := Color(0.66, 0.14, 0.19)
const GOLD := Color(0.62, 0.43, 0.08)
const TOP := 150.0
const LEFT := 92.0
const RIGHT := 410.0
## 두 칸의 너비
const WEAPONS := 284.0
const STATS := 224.0
const ROW := 42.0
const HEAD := 34
const LETTER := 32
const DOT := 4.6

var growth: Growth


## 지금 가진 것을 펼친다.
func spread(from: Growth) -> void:
	growth = from
	visible = not growth.taken.is_empty()
	queue_redraw()


func _draw() -> void:
	if not growth:
		return
	var held := growth.taken.keys().filter(func(card: Upgrade) -> bool: return growth.taken[card] > 0)
	var weapons := held.filter(func(card: Upgrade) -> bool: return not card.is_stat() and not card.is_rite())
	var stats := held.filter(func(card: Upgrade) -> bool: return card.kind == Upgrade.Kind.STAT)
	var most := maxi(maxi(weapons.size(), stats.size()), 1)
	var row := minf(ROW, (size.y - TOP - 150.0) / most)
	_write("무기", LEFT, TOP, HEAD, Color(INK, 0.6))
	_write("능력치", RIGHT, TOP, HEAD, Color(INK, 0.6))
	var before := -1
	for i in weapons.size():
		before = _weapon(weapons[i], TOP + 14.0 + row * (i + 1), before)
	for i in stats.size():
		var card: Upgrade = stats[i]
		var base := TOP + 14.0 + row * (i + 1)
		_write(card.title, RIGHT, base, LETTER, INK)
		var much := card.now(growth.taken[card])
		_write(much, RIGHT + STATS - _wide(much, LETTER), base, LETTER, GOLD)
	if weapons.is_empty():
		_write("처음 쥔 것뿐", LEFT, TOP + 14.0 + row, LETTER, INK)
	if stats.is_empty():
		_write("아직 없음", RIGHT, TOP + 14.0 + row, LETTER, INK)


## 그림, 이름, 익힌 단계만큼 찬 점. 윗줄과 같은 무기면 그림을 되풀이하지 않는다. 그린 무기의 번호를 돌려준다.
func _weapon(card: Upgrade, base: float, before: int) -> int:
	var icon := card.id if card.is_relic() else &"sword" if growth.player.job.weapon == Job.Weapon.SWORD else &"rite"
	var cell := RelicMarks.ORDER.find(icon)      # 처음 쥔 것을 키우는 카드에는 처음 쥔 것의 그림
	if cell >= 0 and cell != before:
		draw_texture_rect_region(ICONS, Rect2(LEFT - 6.0, base - 27.0, 34.0, 34.0), Rect2(RelicMarks.CELL * cell, 0, RelicMarks.CELL, RelicMarks.CELL))
	_write(card.title, LEFT + 36.0, base, LETTER, INK)
	for i in card.steps.size():
		var at := Vector2(LEFT + WEAPONS - 13.0 * (card.steps.size() - i), base - 9.0)
		draw_circle(at, DOT, INK, i < growth.taken[card], -1.0 if i < growth.taken[card] else 1.4, true)
	return cell


func _write(words: String, x: float, base: float, tall: int, color: Color) -> void:
	draw_string(FONT, Vector2(x, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, color)


func _wide(words: String, tall: int) -> float:
	return FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x
