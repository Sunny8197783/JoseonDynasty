class_name Rocks
extends Node2D
## 하늘에서 떨어져 깨지는 먹바위들. 맞았는지는 붉은 자국(Hazards)이 보고, 여기서는 그리기만 한다.

const PICTURE := preload("res://map/lair_rock.png")
const SHADOW := preload("res://player/shadow.png")
## 땅에 닿기 전에 떨어지는 모습이 보이는 시간과 높이, 깨진 조각이 튀는 시간
const FALL := 0.42
const HIGH := 760.0
const BREAK := 0.42
const SHARDS := 6


class Rock:
	var at: Vector2
	var radius: float
	## 땅에 닿기까지 남은 시간
	var left: float
	var turn: float


var _live: Array[Rock] = []


## seconds 뒤 at에 떨어진다.
func drop(at: Vector2, radius: float, seconds: float) -> void:
	var rock := Rock.new()
	rock.at = at
	rock.radius = radius
	rock.left = seconds
	rock.turn = randf() * TAU
	_live.append(rock)


func clear() -> void:
	_live.clear()
	queue_redraw()


func _physics_process(delta: float) -> void:
	if _live.is_empty():
		return
	for i in range(_live.size() - 1, -1, -1):
		_live[i].left -= delta
		if _live[i].left < -BREAK:
			_live.remove_at(i)
	queue_redraw()


func _draw() -> void:
	var whole := PICTURE.get_size()
	for rock in _live:
		if rock.left > FALL:
			continue
		var big := rock.radius * 1.7 / whole.x
		if rock.left > 0.0:
			var fallen := 1.0 - rock.left / FALL
			var wide := rock.radius * 1.5 * (0.4 + 0.6 * fallen)
			draw_set_transform(rock.at)
			draw_texture_rect(SHADOW, Rect2(-wide * 0.5, -wide * 0.16, wide, wide * 0.32), false, Color(1, 1, 1, fallen))
			draw_set_transform(rock.at + Vector2(0, -rock.radius * 0.45 - HIGH * (1.0 - fallen * fallen)), rock.turn + fallen * 1.4, Vector2.ONE * big)
			draw_texture(PICTURE, -whole * 0.5)
			continue
		var t := -rock.left / BREAK
		for i in SHARDS:      # 깨진 조각이 바깥으로 튀었다 떨어진다
			var way := Vector2.from_angle(TAU * (i + 0.5) / SHARDS + rock.turn)
			var spot := rock.at + Vector2(way.x, way.y * Omens.FLOOR) * rock.radius * (0.25 + 1.0 * ease(t, 0.5))
			draw_set_transform(spot + Vector2(0, -rock.radius * (0.35 + 1.9 * t * (1.0 - t))), rock.turn * 2.0 + i + t * 5.0, Vector2.ONE * big * (0.40 - 0.05 * (i % 3)))
			draw_texture(PICTURE, -whole * 0.5, Color(1, 1, 1, 1.0 - smoothstep(0.6, 1.0, t)))
	draw_set_transform(Vector2.ZERO)
