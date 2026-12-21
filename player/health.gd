class_name Health
extends Node
## 몇 번 더 맞을 수 있는가. 한 번 맞을 때마다 하나씩 줄어든다.

## 하나 줄었다. left는 남은 수
signal lost(left: int)
## 하나 되찾았다.
signal mended(left: int)
## 다 떨어졌다.
signal emptied

@export var most := 5
## 시험할 때만 켠다. 맞아도 줄지 않는다.
@export var endless := false

@onready var left := most


func mend() -> void:
	if left <= 0 or left >= most:
		return
	left += 1
	mended.emit(left)


func lose() -> void:
	if endless or left <= 0:
		return
	left -= 1
	lost.emit(left)
	if left == 0:
		emptied.emit()
