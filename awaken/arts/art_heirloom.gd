extends Art
## 검, 칠성검: 겨눈 귀신에게 가는 첫 검기가 더 세지고, 노란 별 일곱이 북두칠성 모양으로 그 뒤를 따라 날다가 하나씩 귀신에게 떨어져 박힌다.
## 보스가 있거나 귀신이 하나뿐이면 일곱이 모두 그 하나에게 박힌다.

const PART := 0.085
## 별을 거느린 검기의 세기
const KEEN := 1.61
const REACH := 430.0
const KEPT := 4
## 별이 박힐 때마다 조금씩 높아지는 소리
const LOW := 1.7
const STEP := 0.07

var _packs: Array[SevenStars] = []
var _next := 0
## 이번 일곱이 이미 노린 귀신
var _taken: Array[Ghost] = []
var _ting := AudioStreamPlayer.new()


func wake() -> void:
	for i in KEPT:
		var stars := SevenStars.new()
		stars.quiet = true
		stars.seek = _seek
		stars.landed.connect(_on_landed)
		add_strike(stars)
		_packs.append(stars)
	_ting.stream = preload("res://enemy/sound/hit_2.wav")
	_ting.volume_db = -18.0
	_ting.max_polyphony = 3
	add_child(_ting)
	player.arsenal.waved.connect(_on_waved)


func _on_waved(wave: SwordWave) -> void:
	if not fighting():
		return
	wave.damage *= KEEN * force
	var stars := _packs[_next]
	_next = (_next + 1) % KEPT
	stars.damage = hit(PART)
	stars.swing = wave.swing
	stars.follow(wave)
	_taken.clear()


## 다음 별이 박힐 귀신. 보스가 가까우면 보스, 아니면 아직 노리지 않은 가장 가까운 귀신
func _seek(at: Vector2) -> Ghost:
	for boss in ghosts.watch.bosses:
		if boss.can_be_hit() and at.distance_to(boss.global_position) < REACH * 1.3:
			return boss
	var best: Ghost = null
	var least := INF
	for ghost in ghosts.around(at, REACH):
		var far := at.distance_to(ghost.global_position) + (1000.0 if ghost in _taken else 0.0)
		if far < least:
			least = far
			best = ghost
	if best:
		_taken.append(best)
	return best


func _on_landed(order: int) -> void:
	_ting.pitch_scale = LOW + STEP * order
	_ting.play()
