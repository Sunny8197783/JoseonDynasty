class_name Tears
extends Node2D
## 처녀귀신이 날리는 핏빛 눈물. 소매 끝에 맺혔다가 날아가고, 주인공에게 닿으면 목숨 하나를 앗는다.

const PICTURE := preload("res://enemy/tear.png")
const SHADOW := preload("res://player/shadow.png")
const RADIUS := 9.0
const SIZE := 40.0
const SECONDS := 3.6
const HEIGHT := 38.0
const SLEEVE := 30.0


class Tear:
	var owner: Ghost
	var at: Vector2
	var velocity := Vector2.ZERO
	var grow: float
	var age := 0.0


@export var player: Player

var live: Array[Tear] = []


func _ready() -> void:
	z_index = 2


## 맺히기 시작한다. seconds 뒤에 다 맺힌다.
func gather(ghost: Ghost, seconds: float) -> void:
	var tear := Tear.new()
	tear.owner = ghost
	tear.grow = seconds
	live.append(tear)


## 다 맺힌 눈물을 날린다.
func let_go(ghost: Ghost, velocity: Vector2) -> void:
	for tear in live:
		if tear.owner == ghost:
			tear.owner = null
			tear.velocity = velocity
			tear.age = 0.0


## 맺히던 것이 흩어진다. 이미 날아간 것은 그대로 간다.
func spill(ghost: Ghost) -> void:
	for i in range(live.size() - 1, -1, -1):
		if live[i].owner == ghost:
			live.remove_at(i)
	queue_redraw()


func dry_up() -> void:
	live.clear()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if live.is_empty():
		return
	for i in range(live.size() - 1, -1, -1):
		var tear := live[i]
		tear.age += delta
		if tear.owner:
			tear.at = tear.owner.global_position + tear.owner.act_way * SLEEVE
			continue
		tear.at += tear.velocity * delta
		if tear.at.distance_to(player.global_position) < RADIUS + Player.RADIUS and not player.safe() and not player.fallen():
			player.touched(tear.at - tear.velocity.normalized() * 20.0)
			live.remove_at(i)
		elif tear.age > SECONDS:
			live.remove_at(i)
	queue_redraw()


func _draw() -> void:
	for tear in live:
		var grown := ease(minf(tear.age / tear.grow, 1.0), 0.6) if tear.owner else 1.0
		var faint := 1.0 if tear.owner else clampf((SECONDS - tear.age) / 0.3, 0.0, 1.0)
		draw_set_transform(tear.at)
		draw_texture_rect(SHADOW, Rect2(-13, -4, 26, 9), false, Color(1, 1, 1, 0.5 * faint * grown))
		var size := SIZE * grown * (1.0 + 0.07 * sin(tear.age * 16.0))
		draw_set_transform(tear.at + Vector2(0, -HEIGHT), tear.velocity.angle() if not tear.owner else tear.owner.act_way.angle())
		draw_texture_rect(PICTURE, Rect2(-size * 0.68, -size * 0.5, size, size), false, Color(1, 1, 1, faint))
	draw_set_transform(Vector2.ZERO)
