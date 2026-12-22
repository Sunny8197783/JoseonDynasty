class_name NightGuest
extends Resource
## 보통 귀신 사이에 섞여 나오는 귀신 한 종류.

@export var kind: GhostData
## 이 시각(초)부터 나온다.
@export var at := 60.0
## 나오는 귀신 가운데 이 종류의 몫(0~1)
@export var share := 0.1
## 한꺼번에 나와 있을 수 있는 수
@export var most := 10
