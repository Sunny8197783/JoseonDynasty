class_name GhostGate
extends RefCounted
## 귀신이 들어올 자리. 늘 화면 바로 바깥이고, 종이가 남은 쪽이다.

## 화면 밖 이만큼 떨어진 곳에서 나온다.
const BEYOND := 60.0
## 떼로 올 때 한 줄에 서는 수와 줄 사이 거리
const RANK := 12
const RANK_GAP := 70.0

var _arena: Arena
var _camera: FollowCamera


func _init(arena: Arena, camera: FollowCamera) -> void:
	_arena = arena
	_camera = camera


## 화면 바로 바깥의 한 점. 맵 끝에 몰려 있으면 종이가 남은 쪽에서만 나온다.
func one(hero: Vector2) -> Vector2:
	var ring := _camera.seen().grow(BEYOND)
	var ground := _arena.ground()
	var around := (ring.size.x + ring.size.y) * 2.0
	for i in 24:
		var along := randf() * around
		var at := ring.position
		if along < ring.size.x * 2.0:
			at += Vector2(fmod(along, ring.size.x), 0.0 if along < ring.size.x else ring.size.y)
		else:
			along -= ring.size.x * 2.0
			at += Vector2(0.0 if along < ring.size.y else ring.size.x, fmod(along, ring.size.y))
		if ground.has_point(at):
			return at
	return Vector2(ground.position.x if hero.x > ground.get_center().x else ground.end.x, randf_range(ground.position.y, ground.end.y))      # 화면만큼 작은 맵


## 떼가 설 자리들. sides가 1이면 한쪽, 2면 마주 보는 양쪽, 4면 사방에서 줄지어 온다.
func many(count: int, sides: int, hero: Vector2) -> Array[Vector2]:
	var spots: Array[Vector2] = []
	var first := randi() % 4
	var step := 2 if sides == 2 else 1
	var ring := _camera.seen().grow(BEYOND)
	if sides == 1:      # 종이가 끝난 쪽에서는 떼로 올 수 없다
		for turn in 4:
			if _arena.ground().has_point(ring.get_center() + Vector2.RIGHT.rotated(PI * 0.5 * first).round() * ring.size * 0.5):
				break
			first = (first + 1) % 4
	var per_side := ceili(float(count) / sides)
	for i in count:
		var out := Vector2.RIGHT.rotated(PI * 0.5 * (first + (i % sides) * step)).round()
		@warning_ignore("integer_division")
		var place := i / sides
		@warning_ignore("integer_division")
		var rank := place / RANK
		var in_rank := mini(RANK, per_side - rank * RANK)
		var along := ((place % RANK) + (0.75 if rank % 2 else 0.25)) / in_rank - 0.5 if count > sides else randf_range(-0.35, 0.35)
		var at := ring.get_center() + out * (ring.size * 0.5 + Vector2.ONE * rank * RANK_GAP) + out.orthogonal() * ring.size * along
		spots.append(at if _arena.ground().has_point(at) else one(hero))
	return spots
