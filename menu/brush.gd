class_name Brush
## 메뉴의 칸들이 함께 쓰는 붓: 색, 글씨, 밑줄, 테두리, 엽전 값, 단계 점, 칸에 맞춰 줄인 그림.

const FONT := preload("res://ui/font/NanumBrushScript-Regular.ttf")
const LINE := preload("res://menu/button.png")
const FRAME := preload("res://menu/frame.png")
const COIN := preload("res://menu/coin.png")
const BLOTS := preload("res://menu/blots.png")
const INK := Color(0.11, 0.098, 0.115)
const RED := Color(0.66, 0.14, 0.19)
const GOLD := Color(0.62, 0.43, 0.08)
const SUN := Color(0.81, 0.62, 0.24)
const PAPER := Color(0.945, 0.918, 0.86)
## 아직 만나지 못한 귀신을 덮는 빛깔
const SHADOW := Color(0.075, 0.066, 0.078)
const BLOT := 256.0
## 테두리 그림에서 늘이지 않을 귀퉁이
const CORNER := 40.0
## 작게 그릴 그림은 이 배수만큼만 크게 줄여 둔다. 큰 창에서도 흐리지 않고, 가는 선이 끊기지도 않는다.
const FINE := 1.7

static var _small := {}


## x에 글씨를 쓴다. part는 글씨의 어디가 x에 오는가(0 왼쪽 끝, 0.5 가운데, 1 오른쪽 끝)
static func write(on: CanvasItem, words: String, x: float, base: float, tall: int, color := INK, part := 0.0) -> void:
	on.draw_string(FONT, Vector2(x - wide(words, tall) * part, base), words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall, color)


static func wide(words: String, tall: int) -> float:
	return FONT.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, tall).x


## 왼쪽에서 오른쪽으로 그어지는 붓 밑줄. lit만큼 그어져 있다.
static func underline(on: CanvasItem, x: float, y: float, long: float, thick: float, color := RED, lit := 1.0) -> void:
	if lit > 0.01:
		on.draw_texture_rect_region(LINE, Rect2(x, y, long * lit, thick), Rect2(Vector2.ZERO, LINE.get_size() * Vector2(lit, 1.0)), color)


## 네 모서리가 살짝 엇갈리는 붓 테두리. 귀퉁이는 늘이지 않는다.
static func frame(on: CanvasItem, box: Rect2, color: Color) -> void:
	var whole := FRAME.get_size()
	var from_x := [0.0, CORNER, whole.x - CORNER, whole.x]
	var from_y := [0.0, CORNER, whole.y - CORNER, whole.y]
	var corner := minf(CORNER * 0.8, minf(box.size.x, box.size.y) * 0.4)
	var to_x := [0.0, corner, box.size.x - corner, box.size.x]
	var to_y := [0.0, corner, box.size.y - corner, box.size.y]
	for i in 3:
		for k in 3:
			if i == 1 and k == 1:
				continue
			var to := Rect2(box.position + Vector2(to_x[i], to_y[k]), Vector2(to_x[i + 1] - to_x[i], to_y[k + 1] - to_y[k]))
			on.draw_texture_rect_region(FRAME, to, Rect2(from_x[i], from_y[k], from_x[i + 1] - from_x[i], from_y[k + 1] - from_y[k]), color)


## 엽전 하나와 수. 그린 너비를 돌려준다.
static func coins(on: CanvasItem, much: int, x: float, base: float, tall: int, color := INK, part := 0.0, faint := 1.0) -> float:
	var side := tall * 0.86
	var whole := side + tall * 0.16 + wide(str(much), tall)
	x -= whole * part
	on.draw_texture_rect(COIN, Rect2(x, base - tall * 0.32 - side * 0.5, side, side), false, Color(1, 1, 1, faint))
	write(on, str(much), x + side + tall * 0.16, base, tall, color)
	return whole


## 익힌 만큼 찬 점
static func dots(on: CanvasItem, x: float, y: float, have: int, most: int, big := 5.5) -> void:
	for i in most:
		var at := Vector2(x + big + i * big * 3.2, y)
		on.draw_circle(at, big, INK if i < have else Color(INK, 0.45), i < have, -1.0 if i < have else 1.6, true)


## 먹 얼룩. 아직 모르는 것을 덮는다.
static func blot(on: CanvasItem, box: Rect2, number: int, color := Color(1, 1, 1, 0.8)) -> void:
	on.draw_texture_rect_region(BLOTS, box, Rect2(BLOT * (number % 3), 0.0, BLOT, BLOT), color)


## 글이 room보다 길면 그 안에 들어가게 글자를 줄인 크기
static func snug(words: String, tall: int, room: float) -> int:
	return mini(tall, floori(tall * room / maxf(wide(words, tall), 1.0)))


## 그림 둘레의 빈 곳을 잘라 내고 칸 한가운데에 꽉 차게 그린다. sit을 켜면 바닥에 앉힌다. grow는 살짝 키울 때의 배수
static func fit(on: CanvasItem, picture: Texture2D, box: Rect2, color := Color.WHITE, sit := false, grow := 1.0) -> void:
	var small := close_up(picture, box.size)
	var to := small.get_size() * minf(box.size.x / small.get_width(), box.size.y / small.get_height()) * grow
	on.draw_texture_rect(small, Rect2(box.position + (box.size - to) * Vector2(0.5, 1.0 if sit else 0.5), to), false, color)


## 빈 둘레를 자르고 그릴 크기에 맞춰 줄인 그림. 한 번 만든 것은 다시 쓴다(만드는 데 한 장에 0.01초쯤 걸린다).
static func close_up(picture: Texture2D, box: Vector2) -> Texture2D:
	var key := "%s %d %d" % [picture.resource_path if picture.resource_path else str(picture.get_instance_id()), roundi(box.x), roundi(box.y)]
	if _small.has(key):
		return _small[key]
	var made := picture
	var whole := picture.get_image()
	if whole and whole.is_compressed():
		whole.decompress()
	if whole and not whole.is_empty():
		whole = whole.get_region(whole.get_used_rect())
		var much := minf(box.x / whole.get_width(), box.y / whole.get_height()) * FINE
		if much < 1.0:
			whole.resize(maxi(roundi(whole.get_width() * much), 1), maxi(roundi(whole.get_height() * much), 1), Image.INTERPOLATE_LANCZOS)
		elif whole.has_mipmaps():      # 잘라 낸 그림의 작은 벌은 비어 있다. 채우지 않으면 작은 창에서 비쳐 보인다
			whole.generate_mipmaps()
		made = ImageTexture.create_from_image(whole)
	_small[key] = made
	return made
