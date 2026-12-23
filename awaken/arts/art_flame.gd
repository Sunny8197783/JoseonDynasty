extends Art
## 부적, 타오르는 부적: 날아간 부적이 귀신 가슴에 붙어 타들어 가다가 먹 불꽃으로 터져 둘레를 친다. 귀신이 많으면 저마다 한 장씩 붙는다.

## 한꺼번에 붙어 있는 수. 터진 불꽃이 스러지는 동안 쓸 것을 조금 더 만들어 둔다.
const MOST := 8
const KEPT := 12
## 귀신이 많을 때 한 번에 더 던지는 수
const SPARE := 4
const PART := 0.45
## 보스에게 붙은 것이 터질 때
const BOSS_PART := 0.58
## 날아가는 부적도 알아보기 쉽게 조금 크게 그린다.
const SHOWN := 1.5
const APART := 0.05

var _sheets: Array[BurningTalisman] = []
var _bang := AudioStreamPlayer.new()
var _since_bang := 0.0


func wake() -> void:
	var talismans := player.arsenal.talismans
	talismans.spare = SPARE
	for talisman in talismans.pack:
		talisman.shown = SHOWN
	for i in KEPT:
		var sheet := BurningTalisman.new()
		add_strike(sheet)
		_sheets.append(sheet)
	_bang.stream = preload("res://awaken/sound/thump.wav")
	_bang.volume_db = -17.0
	_bang.max_polyphony = 3
	add_child(_bang)
	ghosts.hit.connect(_on_hit)


func _physics_process(delta: float) -> void:
	_since_bang += delta
	var brief := yields() < 1.0
	for sheet in _sheets:
		sheet.brief = brief
		if sheet.live() and _since_bang > APART:
			_since_bang = 0.0
			_bang.pitch_scale = randf_range(1.5, 1.8)
			_bang.play()


## 던진 부적이 귀신에게 닿았다. 벌써 한 장 붙은 귀신은 지나쳐 다음 귀신에게 간다. 보스에게는 여러 장 붙는다.
func _on_hit(ghost: Ghost, strike: Strike) -> void:
	if strike is not Talisman or not strike.visible:
		return
	var free: BurningTalisman = null
	var stuck := 0
	for sheet in _sheets:
		if sheet.stuck():
			stuck += 1
			if sheet.host == ghost and not ghost.data.boss:
				return
		elif sheet.idle():
			free = sheet
	if not free or stuck >= MOST:
		return
	(strike as Talisman).land()
	free.damage = hit(BOSS_PART if ghost.data.boss else PART)
	free.stick(ghost, wide())
