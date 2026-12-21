class_name NightEvent
extends Resource
## 정해진 시각에 한꺼번에 나오는 귀신들.

@export var at := 60.0
@export var kind: GhostData
@export var count := 20
## 몇 쪽에서 오는가. 1이면 한쪽, 2면 양쪽, 4면 사방
@export var sides := 1
## 오기 조금 전에 화면에 띄우는 말
@export var warning := ""
