class_name FoxKit
extends Node2D
## 구미호가 지니고 다니는 것: 등 뒤의 아홉 꼬리, 바닥을 치는 긴 꼬리, 여우구슬. 구미호가 사라지면 함께 치워진다.

## 바닥을 치고 온 꼬리가 등 뒤에 다시 돋는 빠르기(초당)
const REGROW := 2.6

var tails: FoxTails
var lash := FoxLash.new()
var beads: FoxBeads

var _ghost: Ghost


func _init(ghost: Ghost) -> void:
	_ghost = ghost
	show_behind_parent = true      # 구슬 길이 다른 붉은 자국을 덮지 않게 그 밑에 깔린다
	tails = FoxTails.new(ghost.data.foot)
	ghost.body.wear(tails)
	beads = FoxBeads.new(ghost.pack.player)
	add_child(lash)
	add_child(beads)


## 꼬리 i가 바닥을 치러 나갔다.
func send(i: int) -> void:
	tails.away[i] = 1.0


func _physics_process(delta: float) -> void:
	if not lash.busy():
		for i in FoxTails.COUNT:
			tails.away[i] = maxf(tails.away[i] - REGROW * delta, 0.0)
	if _ghost.leaving() and (lash.busy() or not beads.live.is_empty()):
		lash.clear()
		beads.clear()
	if not _ghost.visible:
		tails.queue_free()
		queue_free()
