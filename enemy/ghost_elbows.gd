class_name GhostElbows
extends RefCounted
## 귀신끼리 겹치지 않게 벌려 준다. 바둑판 칸에 나눠 담아 수백 마리라도 이웃 칸만 본다.

## 옆 귀신과 이보다 가까우면 서로 밀어낸다.
const ELBOW := 66.0

var _cells: Dictionary[Vector2i, Array] = {}


func sort(ghosts: Array[Ghost]) -> void:
	_cells.clear()
	for ghost in ghosts:
		var cell := Vector2i((ghost.position / ELBOW).floor())
		if not _cells.has(cell):
			_cells[cell] = []
		_cells[cell].append(ghost)


## 옆 귀신과 겹치지 않게 벌어지는 방향
func room(ghost: Ghost) -> Vector2:
	var push := Vector2.ZERO
	var here := Vector2i((ghost.position / ELBOW).floor())
	for x in range(here.x - 1, here.x + 2):
		for y in range(here.y - 1, here.y + 2):
			for other: Ghost in _cells.get(Vector2i(x, y), []):
				var gap := ghost.position - other.position
				var far := gap.length()
				if other != ghost and far < ELBOW:
					push += (gap / far if far > 0.1 else Vector2.from_angle(randf() * TAU)) * (1.0 - far / ELBOW)
	return push
