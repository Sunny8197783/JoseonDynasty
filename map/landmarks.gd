class_name Landmarks
extends Node2D
## 맵에 옅게 그려진 폭포와 고목과 바위. 싸움에는 끼지 않는 풍경이다.

const PICTURES: Array[Texture2D] = [preload("res://map/fall.png"), preload("res://map/tree.png"), preload("res://map/rock.png")]
## 맵 안의 자리(맵 크기에 대한 비율). 고목은 처음 서는 곳에서 한 화면 안에 보인다.
const PLACES: Array[Vector2] = [Vector2(0.27, 0.30), Vector2(0.605, 0.44), Vector2(0.72, 0.77)]
const SIZES: Array[float] = [0.86, 0.80, 0.78]
const PALE := 0.34

@export var arena: Arena


func _ready() -> void:
	y_sort_enabled = true
	arena.changed.connect(hide)      # 다른 싸움터에는 그 싸움터의 풍경이 따로 있다
	for i in PICTURES.size():
		var picture := Sprite2D.new()
		picture.texture = PICTURES[i]
		picture.centered = false
		picture.offset = Vector2(-PICTURES[i].get_width() * 0.5, -PICTURES[i].get_height() * 0.97)
		picture.scale = Vector2.ONE * SIZES[i]
		picture.position = arena.size * PLACES[i]
		picture.modulate.a = PALE
		add_child(picture)
