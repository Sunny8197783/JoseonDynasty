extends Node
## 깨달음을 시험하는 자동 조작. "way=whirl"이면 그 무기를 이어서 익히고 비급에서 그 갈래를 고른다(demo.gd의 night와 함께).
## "awake=whirl"이면 그 무기를 익히고 바로 깨닫는다(여럿을 쉼표로 이을 수 있다). "ripe=fan"이면 그 무기의 비급 두 장을 펼친다.
## "cards"면 능력치와 무기를 조금 익힌 채로 카드를 펼친다. "fall"이면 6초 뒤 쓰러진다(결과 화면 보기).

@export var awakenings: Awakenings
@export var growth: Growth

var _told := {}


func _ready() -> void:
	var asked := OS.get_cmdline_user_args()
	if asked.is_empty():
		return
	awakenings.woke.connect(_on_woke)
	awakenings.stirred.connect(_on_stirred)
	if asked.has("cards"):
		_show_cards()
	if asked.has("fall"):
		_fall_soon()
	for word in asked:
		if word.begins_with("way="):
			DemoPilot.way = word.trim_prefix("way=")
			DemoPilot.path = _path_with(DemoPilot.way)
		elif word.begins_with("awake="):
			for id in word.trim_prefix("awake=").split(","):
				_wake_soon(_path_with(id), id)
		elif word.begins_with("ripe="):
			_ripen_soon(word.trim_prefix("ripe="))


## 그 갈래가 있는 길. 직업에 맞는 것을 먼저 고른다.
func _path_with(id: StringName) -> WeaponPath:
	for path in awakenings.paths:
		if path.way(id) and path == awakenings.path_of(path.weapon):
			return path
	push_error("그런 길은 없다: %s" % id)
	return null


## 그 무기를 셋째 단계까지 익힌다. "deep"을 더하면 끝까지
func _arm(weapon: StringName) -> void:
	var deep := OS.get_cmdline_user_args().has("deep")
	for card in growth.choices:
		var own: bool = card.job == growth.player.job.id and not card.is_relic() and weapon == growth.player.job.weapon_id()
		if own or card.id == weapon:
			for i in card.steps.size() if deep else 1 if own else 3:
				if growth.taken.get(card, 0) < card.steps.size():
					growth.learn(card)


func _wake_soon(path: WeaponPath, id: StringName) -> void:
	_arm(path.weapon)
	await get_tree().create_timer(1.2, false).timeout
	awakenings.wake(path, path.way(id))


func _ripen_soon(weapon: StringName) -> void:
	_arm(weapon)
	await get_tree().create_timer(1.0, false).timeout
	awakenings._fill(awakenings.path_of(weapon), 1.0)
	await get_tree().create_timer(2.0, false).timeout
	growth.gain(growth.need())


func _show_cards() -> void:
	for card in growth.choices:
		if card.id in [&"power", &"crit", &"bell"] or (card.job == growth.player.job.id and not card.is_relic()):
			for i in 2:
				growth.learn(card)
	await get_tree().create_timer(1.0, false).timeout
	growth.gain(growth.need())


func _fall_soon() -> void:
	await get_tree().create_timer(6.0, false).timeout
	while growth.player.health.left > 0:
		growth.player.touched(growth.player.global_position + Vector2(10, 0))
		await get_tree().create_timer(1.6, false).timeout


func _on_woke(way: Awakening) -> void:
	print("깨달음 %s %.1f초, 레벨 %d, 무기 %s" % [way.id, awakenings.night.seconds, growth.level, " ".join(growth.relics().map(func(card: Upgrade) -> String: return card.id))])


## 처음 차오를 때와 다 찼을 때 한 번씩 적는다.
func _on_stirred(path: WeaponPath, part: float) -> void:
	if not _told.has(path):
		_told[path] = awakenings.night.seconds
	elif part >= 1.0:
		print("깨달음 참 %s %.1f초 (%.0f초 걸림)" % [path.weapon, awakenings.night.seconds, awakenings.night.seconds - _told[path]])
