class_name Arena
extends Node2D
## 맵. 어두운 비단 위에 놓인 큰 한지 한 장이고, 종이가 끝나는 곳이 맵의 끝이다. 왼쪽 위가 (0, 0)이다.

const PAPER := preload("res://player/paper.png")
const BORDER := preload("res://map/border.png")
const SILK := Color(0.17, 0.155, 0.17)
## 뜯긴 종이 가장자리의 촘촘함과 들쭉날쭉한 정도(픽셀)
const TEAR_STEP := 9.0
const TEAR := 7.0
## 종이 끝에서 테두리 붓선까지, 붓선에서 발이 닿을 수 있는 곳까지의 거리
const FRAME := 34.0
const FRAME_WIDTH := 19.0
const WALL := 38.0
## 서 있는 몸이 위쪽 테두리를 덮지 않게 더 두는 거리
const HEAD_ROOM := 58.0

@export var size := Vector2(3840, 2400)
## 맵 끝에 섰을 때 종이 바깥이 보이는 폭
@export var outside := 90.0


func _ready() -> void:
	z_index = -10
	texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	RenderingServer.set_default_clear_color(SILK)
	var sides: Array[PackedVector2Array] = [
		[Vector2(8, FRAME), Vector2(size.x - 22, FRAME + 3)], [Vector2(size.x - FRAME, 12), Vector2(size.x - FRAME - 3, size.y - 16)],
		[Vector2(size.x - 14, size.y - FRAME), Vector2(20, size.y - FRAME - 2)], [Vector2(FRAME, size.y - 10), Vector2(FRAME + 2, 18)],
	]
	var press := Curve.new()      # 눌렀다 떼는 붓: 시작이 굵고 끝이 가늘다
	for point: Vector2 in [Vector2(0, 0.25), Vector2(0.006, 1.0), Vector2(0.45, 0.72), Vector2(0.75, 0.95), Vector2(0.97, 0.6), Vector2(1, 0.0)]:
		press.add_point(point)
	press.bake_resolution = 400
	for side in sides:      # 네 획이 모서리에서 살짝 엇갈린다
		var stroke := Line2D.new()
		for i in 201:      # 살짝 흔들리는 손
			var at := side[0].lerp(side[1], i / 200.0)
			stroke.add_point(at + side[0].direction_to(side[1]).orthogonal() * (2.4 * sin(i * 0.11 + side[0].x) + 1.3 * sin(i * 0.29)))
		stroke.width_curve = press
		stroke.width = FRAME_WIDTH
		stroke.texture = BORDER
		stroke.texture_mode = Line2D.LINE_TEXTURE_TILE
		stroke.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
		add_child(stroke)


## 발이 닿을 수 있는 곳
func ground() -> Rect2:
	var edge := FRAME + FRAME_WIDTH * 0.5 + WALL
	return Rect2(edge, edge + HEAD_ROOM, size.x - edge * 2.0, size.y - edge * 2.0 - HEAD_ROOM)


## 화면에 보일 수 있는 곳
func view_limit() -> Rect2:
	return Rect2(Vector2.ZERO, size).grow(outside)


func _draw() -> void:
	var sheet := _torn_edge()
	for i in 5:      # 종이 두께만큼 드리운 그림자
		draw_colored_polygon(Transform2D(0.0, Vector2(5.0, 6.0) * (i + 1) * 0.6) * sheet, Color(0, 0, 0, 0.10))
	var uvs := Transform2D.IDENTITY.scaled(Vector2.ONE / PAPER.get_size()) * sheet
	draw_colored_polygon(sheet, Color.WHITE, uvs, PAPER)
	sheet.append(sheet[0])
	draw_polyline(sheet, Color(0.98, 0.96, 0.90, 0.9), 3.0, true)      # 뜯긴 자리에 드러난 흰 섬유


func _torn_edge() -> PackedVector2Array:
	var noise := FastNoiseLite.new()
	noise.seed = 5
	noise.frequency = 0.02
	var sheet := PackedVector2Array()
	var corners := [Vector2.ZERO, Vector2(size.x, 0), size, Vector2(0, size.y)]
	for k in 4:
		var from: Vector2 = corners[k]
		var to: Vector2 = corners[(k + 1) % 4]
		var out := from.direction_to(to).orthogonal()
		var steps := int(from.distance_to(to) / TEAR_STEP)
		for i in range(1, steps):
			var at := from.lerp(to, float(i) / steps)
			sheet.append(at + out * noise.get_noise_2dv(at) * TEAR * 1.6)
	return sheet
