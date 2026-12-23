class_name Field
extends Resource
## 판 도중에 바꿔 까는 싸움터 하나. 크기와 바닥 종이, 바깥 빛깔, 둘레의 풍경을 담는다. 보통 맵은 이것 없이 Arena가 그대로 그린다.

@export var size := Vector2(2200, 1300)
## 바닥에 이어 붙이는 종이
@export var paper: Texture2D
@export var silk := Color(0.045, 0.04, 0.047)
## 맵 끝에서 발이 닿을 수 있는 곳까지의 거리(왼쪽, 위, 오른쪽, 아래)
@export var wall := Vector4(90, 110, 90, 90)
## 맵 끝 너머로 더 보이는 폭(왼쪽, 위, 오른쪽, 아래)
@export var outside := Vector4(400, 560, 400, 260)
## 둘레의 풍경을 만드는 노드(Node2D). 맵(Arena)의 아이로 들어간다.
@export var scenery: GDScript
## 카메라가 보는 배수와, 주인공 발에서 화면 가운데까지
@export var zoom := 0.8
@export var gaze := Vector2(0, -100)
