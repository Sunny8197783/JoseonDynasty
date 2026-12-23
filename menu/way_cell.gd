class_name WayCell
extends MenuCell
## 도감의 깨달음 한 칸. 깨달은 것은 그림과 이름이, 아직인 것은 먹 얼룩이 보인다.

const NAME_HIGH := 34.0
## 아직 제 그림이 없는 깨달음들이 빌려 쓰는 그림. 임자는 stroke 하나다.
const BORROWED := preload("res://awaken/pages/stroke.png")

var way: Awakening
var number := 0
## 제 그림이 없을 때 대신 보일 무기 그림
var stand_in: Texture2D
## 지금 고른 직업
var job: StringName


## 이 깨달음의 그림. 아직 없으면 stand_in
static func picture_of(which: Awakening, instead: Texture2D, who: StringName) -> Texture2D:
	return instead if which.page == BORROWED and which.id != &"stroke" else which.pages.get(who, which.page) as Texture2D


func known() -> bool:
	return Save.level_of(&"awakening", way.id) > 0


func _draw() -> void:
	var side := size.y - NAME_HIGH
	var grow := 0.96 + 0.08 * maxf(lit, warm * 0.5)
	var page := Rect2((size.x - side) * 0.5, (size.y - NAME_HIGH - side) * 0.5, side, side)
	var open := known()
	if open:
		Brush.fit(self, picture_of(way, stand_in, job), page, Color.WHITE, false, grow)
	else:
		Brush.blot(self, page.grow(side * (grow - 1.0) * 0.5), number, Color(1, 1, 1, 0.55 + 0.25 * maxf(lit, warm)))
	var words := way.title if open else "?"
	var tall := Brush.snug(words, 30, size.x - 22.0)
	var wide := Brush.wide(words, tall)
	Brush.underline(self, (size.x - wide) * 0.5 - 8.0, size.y - 12.0, wide + 16.0, 6.0, Brush.RED, lit)
	Brush.write(self, words, size.x * 0.5, size.y - 14.0, tall, Brush.INK.lerp(Brush.RED, lit), 0.5)
