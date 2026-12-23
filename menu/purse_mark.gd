class_name PurseMark
extends Control
## 맨 위에 보이는 엽전 주머니. 쓰거나 받으면 수가 주르르 바뀌고, 지난 밤에 받은 것은 아래에 잠깐 적힌다.

const COUNT_SECONDS := 0.5
const NEWS_SECONDS := 4.0
const TALL := 48

var _shown := 0.0
var _news := 0
var _news_left := 0.0
var _tween: Tween


## 지금 가진 만큼을 보인다. news는 방금 받아 온 엽전
func show_now(news := 0) -> void:
	_shown = Purse.have() - news
	_news = news
	_news_left = NEWS_SECONDS if news > 0 else 0.0
	_count(0.6 if news > 0 else 0.0)


## 쓴 만큼 줄어든다.
func change() -> void:
	_count(0.0)


func _count(after: float) -> void:
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_method(_set_shown, _shown, float(Purse.have()), COUNT_SECONDS).set_delay(after)


func _set_shown(to: float) -> void:
	_shown = to
	queue_redraw()


func _process(delta: float) -> void:
	if _news_left > 0.0:
		_news_left -= delta
		queue_redraw()


func _draw() -> void:
	Brush.coins(self, roundi(_shown), size.x * 0.5, 44.0, TALL, Brush.INK, 0.5)
	if _news_left > 0.0:
		var there := clampf(_news_left, 0.0, 1.0)
		var words := "지난 밤에 받은 엽전  +%d" % _news
		var wide := Brush.wide(words, 34) + 44.0
		draw_texture_rect(BrushButton.STROKE, Rect2((size.x - wide) * 0.5, 56.0, wide, 46.0), false, Color(Brush.INK, 0.86 * there))
		Brush.write(self, words, size.x * 0.5, 89.0, 34, Color(0.93, 0.76, 0.38, there), 0.5)
