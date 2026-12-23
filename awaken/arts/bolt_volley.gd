class_name BoltVolley
extends Strike
## 한 자리에 거듭 떨어지는 벼락 다섯. 먹구름 다섯이 사방에서 모여들고, 구름마다 한 줄기씩 같은 자리에 내리꽂는다.
## 마지막 벼락은 굵고 세며, 바닥에 먹으로 갈라진 금이 남는다. 바닥 자국은 이 노드가, 하늘 쪽은 _sky가 그린다.

## 벼락 하나가 떨어졌다.
signal struck_down(at: Vector2, last: bool)

const MANY := 5
const GATHER := 0.50
const EACH := 0.17
const FLICKER := 0.045
## 줄기 하나가 남아 있는 시간. 벼락 사이보다 길어서 두세 줄기가 함께 보인다.
const FLASH := 0.46
## 흰 줄기가 종이 위에서도 보이게 두르는 먹 테의 굵기
const EDGE := 3.0
const INK := Color(0.07, 0.06, 0.075)
const LIVE_TICKS := 2
const CRACK := preload("res://awaken/crack.png")
const CRACK_SECONDS := 4.0
const CRACK_WIDE := 430.0
const CLOUD := preload("res://player/cloud.png")
## 구름마다 떠 있는 자리(벼락 자리에서)와 크기. 마지막 것이 한가운데의 가장 큰 구름이다.
const PLACES: Array[Vector2] = [Vector2(-128, -286), Vector2(122, -292), Vector2(-66, -322), Vector2(62, -326), Vector2(0, -296)]
const SIZES: Array[float] = [0.42, 0.42, 0.44, 0.44, 0.66]
const CLOUD_THICK := 0.92
## 구름이나 벼락이 주인공에 걸치면 이만큼 옅어진다.
const OVER_HERO := 0.35
## 구름은 주인공의 발에서 이만큼 위나 아래로 비켜선다. 다만 땅에서 LOWEST보다 낮게는 뜨지 않는다.
const ABOVE := 190.0
const BELOW := 90.0
const LOWEST := -200.0
const RADIUS := 54.0
## 구름이 흘러가는 빠르기
const DRIFT := 900.0
## 바닥에 남는 자국의 너비. 마지막 것은 더 넓다.
const BLOT := 230.0
const BLOT_LAST := 400.0
## 마지막 벼락의 굵기
const FAT := 2.0
## 떨어지기 전 바닥 그늘의 겹
const SHADES := 6

var hero: Node2D
## 벼락 하나의 세기와, 마지막 벼락의 세기와 넓이의 배수
var part := 0.0
var last_part := 0.0
var last_wide := 1.0
var size := 1.0
## 노린 귀신이 크면 구름이 이만큼 더 높이 뜬다.
var lift := 0.0
## 닿는 넓이만의 배수
var reach := 1.0
## 넓은 바닥 자국의 짙기 배수
var faint := 1.0

var _age := INF
var _ticks := 0
var _struck := 0
## 벼락마다 떨어진 자리(화면이 아니라 땅의 자리)
var _spots := PackedVector2Array()
## 구름이 모여 있는 곳. 벼락이 옆 떼로 옮겨 가면 뒤따라 흘러간다.
var _sky_at := Vector2.ZERO
var _first := 0
## 주인공을 가리지 않게 구름이 비켜선 높이
var _aside := 0.0
var _sky := Node2D.new()


func _init() -> void:
	top_level = true
	z_index = -2
	_spots.resize(MANY)
	force = 0.3
	_sky.z_as_relative = false
	_sky.z_index = 4
	_sky.draw.connect(_draw_sky)
	add_child(_sky)
	hide()


func call_down(at: Vector2) -> void:
	global_position = at
	_sky_at = at
	_spots.fill(at)
	_age = 0.0
	_ticks = 0
	_struck = 0
	_first = randi() % Bolt.BOLTS.size()
	_aside = _room()
	show()


## 아직 떨어지기 전이면 노린 귀신을 따라 자리를 옮긴다.
func waiting() -> bool:
	return visible and _struck == 0


## 아직 떨어질 벼락이 남았는가
func falling() -> bool:
	return visible and _struck < MANY


## 지금 벼락 하나가 닿는 거리
func width() -> float:
	return RADIUS * size * reach


func _physics_process(delta: float) -> void:
	if not visible:
		return
	_age += delta
	_ticks -= 1
	_aside = move_toward(_aside, _room(), 420.0 * delta)
	_sky_at = _sky_at.move_toward(global_position, DRIFT * delta)
	if _struck < MANY and _age >= GATHER + EACH * _struck + (0.10 if _struck == MANY - 1 else 0.0):      # 마지막 앞에서 한 박자 뜸을 들인다
		_spots[_struck] = global_position
		_struck += 1
		_ticks = LIVE_TICKS
		volley += 1
		damage = last_part if _last() else part
		force = 1.1 if _last() else 0.3
		struck_down.emit(global_position, _last())
	queue_redraw()
	_sky.z_index = -1 if _behind_hero() else 4
	_sky.queue_redraw()
	if _age > _when(MANY - 1) + CRACK_SECONDS:
		hide()


func _last() -> bool:
	return _struck == MANY


func _when(i: int) -> float:
	return GATHER + EACH * i + (0.10 if i == MANY - 1 else 0.0)


func live() -> bool:
	return visible and _ticks > 0


func way_at(at: Vector2) -> Vector2:
	var foot := at - Bolt.CHEST
	return global_position.direction_to(foot) if foot.distance_to(global_position) > 6.0 else Vector2.from_angle(randf() * TAU)


func touches(at: Vector2, radius: float) -> bool:
	var gap := at - Bolt.CHEST - global_position
	return Vector2(gap.x, gap.y / Bolt.FLOOR).length() < width() * (last_wide if _last() else 1.0) + radius


## 바닥: 벼락마다 그을린 자국, 마지막에는 갈라진 금
func _draw() -> void:
	draw_set_transform(Vector2.ZERO, 0.0, Vector2(1.0, Bolt.FLOOR))
	if _age < GATHER:      # 어디에 떨어질지 옅은 먹 그늘이 모여든다
		var near := smoothstep(0.1, 1.0, _age / GATHER)
		for k in SHADES:      # 겹겹이 그려 가장자리가 번진 먹처럼 풀린다
			draw_circle(Vector2.ZERO, lerpf(150.0, 60.0, near) * size * lerpf(1.25, 0.4, float(k) / SHADES), Color(0.07, 0.06, 0.075, 0.30 / SHADES * near * faint), true, -1.0, true)
	if _struck > 0 and not _last():
		_blot(Bolt.SCORCHES[0 if _age - _when(_struck - 1) < 0.05 else 1], _spots[_struck - 1] - global_position, BLOT * size, 0.85 * faint)
	var since := _age - _when(MANY - 1)
	if since >= 0.0:
		var out := ease(clampf(since / 0.14, 0.0, 1.0), 0.35)
		_blot(CRACK, Vector2.ZERO, CRACK_WIDE * size * lerpf(0.5, 1.0, out), 0.92 * faint * _clear_of_hero() * (1.0 - smoothstep(CRACK_SECONDS * 0.45, CRACK_SECONDS, since)))
		if since < 0.5:
			_blot(Bolt.SCORCHES[0 if since < 0.06 else 1 if since < 0.2 else 2], Vector2.ZERO, BLOT_LAST * size, 0.9 * faint * (1.0 - smoothstep(0.2, 0.5, since)))


## 주인공이 금 위에 서 있는 동안에는 금이 옅어진다.
func _clear_of_hero() -> float:
	return lerpf(0.4, 1.0, smoothstep(70.0, 200.0, hero.global_position.distance_to(global_position)))


func _blot(picture: Texture2D, at: Vector2, wide: float, there: float) -> void:
	draw_set_transform(at, 0.0, Vector2(1.0, Bolt.FLOOR))
	draw_texture_rect(picture, Rect2(Vector2.ONE * wide * -0.5, Vector2.ONE * wide), false, Color(1, 1, 1, there))


## 하늘: 모여드는 구름과 거기서 내리꽂는 벼락
func _draw_sky() -> void:
	var soft := 1.0 if Settings.flash else Bolt.SOFT
	for i in MANY:
		var since := _age - _when(i)
		var at := _cloud_at(i)
		var gone := smoothstep(0.16, 0.50, since)
		if since >= 0.0 and since < FLASH:
			_flash(at, since, i, soft * (1.0 - smoothstep(FLASH * 0.55, FLASH, since)))
		if gone < 1.0:
			var there := smoothstep(0.0, 0.55, _age / GATHER) * (1.0 - gone) * CLOUD_THICK * lerpf(0.55, 1.0, inverse_lerp(Art.YIELD, 1.0, faint))
			if _covers(at):
				there *= OVER_HERO
			var wide := CLOUD.get_size() * SIZES[i] * size * (1.0 + 0.22 * gone + 0.05 * sin(_age * 9.0 + i))
			_sky.draw_set_transform(at, 0.0, Vector2(-1.0 if i % 2 else 1.0, 1.0))
			_sky.draw_texture_rect(CLOUD, Rect2(-wide * 0.5, wide), false, Color(1, 1, 1, there))
			_sky.draw_set_transform(Vector2.ZERO)


## 멀리 흩어져 있다가 제자리로 빨려 든다.
func _cloud_at(i: int) -> Vector2:
	var in_part := ease(clampf(_age / GATHER, 0.0, 1.0), 0.32)
	return PLACES[i] * Vector2(lerpf(2.6, 1.0, in_part), lerpf(1.12, 1.0, in_part)) * Vector2(size, 1.0) + Vector2(0, _aside - lift) + _sky_at - global_position


## 구름이 주인공을 가리지 않으려면 얼마나 비켜서야 하는가. 위와 아래 가운데 가까운 쪽
func _room() -> float:
	var gap := hero.global_position - global_position
	var sky := PLACES[MANY - 1].y - lift
	if absf(gap.x) > 235.0 * size or sky < gap.y - ABOVE or sky > gap.y + BELOW:
		return 0.0
	var up := gap.y - ABOVE - sky
	var down := gap.y + BELOW - sky
	return up if -up < down or sky + down > LOWEST else down


func _covers(at: Vector2) -> bool:
	var gap := hero.global_position + Vector2(0, -40) - global_position - at
	return absf(gap.x) < 110.0 and absf(gap.y) < 80.0


## 떨어지는 줄기가 주인공 몸 위를 지나면 하늘 쪽을 모두 주인공 뒤에 그린다.
func _behind_hero() -> bool:
	var over := hero.global_position + Vector2(0, -40) - global_position
	return absf(over.x) < 150.0 * size and over.y > PLACES[MANY - 1].y - lift - 60.0 and over.y < 60.0


## 구름에서 자리까지 비스듬히 내리꽂는다. 마지막 것은 세 배로 굵다.
func _flash(from: Vector2, since: float, i: int, there: float) -> void:
	var picture := Bolt.BOLTS[(_first + i + int(since / FLICKER)) % Bolt.BOLTS.size()]
	var foot := _spots[i] - global_position
	var gap := foot + Vector2(0, 4) - from
	var over := hero.global_position + Vector2(0, -40) - global_position
	if absf(over.x) < 80.0 and over.y > from.y and over.y < foot.y:
		there *= OVER_HERO if i == MANY - 1 else 0.7
	if i == MANY - 1:      # 늘이면 납작해 보이므로, 그림의 아래쪽만 크게 쓴다
		var fat := FAT * size
		var long := gap.length() - 36.0 * size      # 구름 밑에서 나온다
		var high := long / (fat * 0.78)
		var wide := float(picture.get_width())
		var place := Rect2(foot.x - SparkChain.TIP.x * fat, foot.y + 6.0 - long, wide * fat, long)
		for side: Vector2 in [Vector2(-EDGE, 0), Vector2(EDGE, 0)]:
			_sky.draw_texture_rect_region(picture, Rect2(place.position + side * 1.4, place.size), Rect2(0, SparkChain.TIP.y - high, wide, high), Color(INK, there))
		_sky.draw_texture_rect_region(picture, place, Rect2(0, SparkChain.TIP.y - high, wide, high), Color(1, 1, 1, there))
		return
	_sky.draw_set_transform(from, gap.angle() - PI * 0.5, Vector2(0.95 * size, gap.length() / (SparkChain.TIP.y - SparkChain.TOP.y)))
	for side: Vector2 in [Vector2(-EDGE, 0), Vector2(EDGE, 0)]:
		_sky.draw_texture(picture, side - SparkChain.TOP, Color(INK, there))
	_sky.draw_texture(picture, -SparkChain.TOP, Color(1, 1, 1, there))
	_sky.draw_set_transform(Vector2.ZERO)
