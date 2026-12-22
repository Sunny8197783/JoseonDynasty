class_name GhostWalk
extends RefCounted
## 걸음 그림을 간 거리에 맞춰 넘긴다. 그래서 발이 바닥에서 미끄러지지 않는다.

## 떠다니는 귀신은 서 있어도 옷자락이 이 빠르기로 걷는 만큼 흔들린다.
const SWAY := 70.0

var _gone := 0.0
var _last := 0


func start() -> void:
	_gone = randf() * 1000.0


## 지금 보일 그림. 걸음 그림이 없으면 서 있는 그림
func picture(data: GhostData, moved: float, delta: float) -> Texture2D:
	if data.walk.is_empty():
		return data.drift
	_gone += maxf(moved, SWAY * delta if data.floats else 0.0)
	_last = int(_gone / data.stride)
	return data.walk[_last % data.walk.size()]


## 방금 발을 디뎠는가. 한 바퀴에 두 번(왼발, 오른발)
func landed(data: GhostData, moved: float) -> bool:
	@warning_ignore("integer_division")
	var half := maxi(data.walk.size() / 2, 1)
	return not data.walk.is_empty() and int(_gone / data.stride) != int((_gone - moved) / data.stride) and _last % half == 0
