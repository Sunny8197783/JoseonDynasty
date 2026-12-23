class_name DemoPilot
## 한 판을 통째로 시험할 때 어디로 달리고 무엇을 고를지 정한다.

## 노리는 깨달음의 갈래와 그 무기의 길("way=whirl"처럼 부른다). 없으면 아무 길도 노리지 않는다.
static var way := ""
static var path: WeaponPath


## 둘레의 귀신을 모두 피하면서 빈 쪽의 넋불을 줍는다. 한 판을 통째로 해 볼 때 쓴다.
static func dodge(player: Player, ghosts: GhostPack, souls: Souls) -> Vector2:
	var here := player.global_position
	var run := (player.arena.ground().get_center() - here) / 2600.0
	for at in ghosts.nearest_many(here, 16, 240.0):
		run += at.direction_to(here) * pow(110.0 / maxf(at.distance_to(here), 30.0), 2.0)
	for omen in ghosts.omens.live:      # 붉은 자국 밖으로 나간다
		if omen.way == Vector2.ZERO:
			if Omens.within(here, omen.at, omen.size.x + 40.0):
				run += omen.at.direction_to(here) * 5.0
		else:
			var gap := (here - omen.at).rotated(-omen.way.angle())
			if gap.x > -30.0 and gap.x < omen.size.x + 40.0 and absf(gap.y) < omen.size.y * 0.5 + 30.0:
				run += omen.way.orthogonal() * (4.0 if gap.y > 0.0 else -4.0)
	for tear in ghosts.tears.live:
		var gap := here - tear.at
		if not tear.owner and gap.length() < 170.0 and gap.dot(tear.velocity) > 0.0:
			run += tear.velocity.normalized().orthogonal() * (2.5 if gap.dot(tear.velocity.orthogonal()) > 0.0 else -2.5)
	var kit := ghosts.watch.bosses[-1].kit as FoxKit if ghosts.watch.here() else null
	for bead in kit.beads.live if kit else []:      # 여우구슬이 날아올 길에서 비켜난다
		var gap: Vector2 = (here - bead.at).rotated(-bead.way.angle())
		if gap.x > -30.0 and gap.x < 200.0 and absf(gap.y) < 48.0:
			run += bead.way.orthogonal() * (3.0 if gap.y > 0.0 else -3.0)
	var soul := souls.nearest(here) - here
	if soul != Vector2.ZERO:
		run += soul.normalized() * 0.55
	return run.normalized()


## 카드를 그만큼 익힌다. "wise"면 골라서, 아니면 아무거나. "seed=3"이면 판마다 다른 카드로.
static func study(run: Run, player: Player, cards: int, asked: PackedStringArray) -> void:
	seed(5)
	for word in asked:
		if word.begins_with("seed="):
			seed(int(word.trim_prefix("seed=")))
	for i in cards:
		var offer := run.growth.offer(3)
		run.growth.learn(offer[favor(offer, run.growth, player)] if asked.has("wise") else offer.pick_random())


## 그 보스가 오기 3초 전으로 건너뛰고, 그때쯤 익혔을 만큼 카드를 익힌다.
## "frail"이면 보스가 금세 쓰러진다(쓰러지는 모습 보기).
static func before_boss(run: Run, player: Player, id: StringName, cards: int, asked: PackedStringArray) -> void:
	for event in run.night.plan.events:
		if event.kind.id == id:
			run.night.skip_to(event.at - 3.0)
	if asked.has("frail"):
		run.ghosts.boss_came.connect(func(boss: Ghost) -> void: boss._health = 60.0)
	study(run, player, cards, asked)
	tell_hits(run, player)


## 목숨이 줄지 않는 시험에서, 언제 무엇에 맞았고 그때 보스가 얼마나 남았는지 적는다.
static func tell_hits(run: Run, player: Player) -> void:
	player.hurt.connect(func(_push: Vector2) -> void: print("보스에게 맞음 %.1f초, 곁에 %s, 보스 체력 %.2f" % [run.night.seconds, blame(player, run.ghosts), run.ghosts.watch.bosses[-1].vigor() if run.ghosts.watch.here() else 0.0]))


## 보스가 나타나고, 포효하고, 쓰러지고, 물러가는 때를 적는다.
static func tell_boss(run: Run) -> void:
	run.ghosts.boss_came.connect(func(boss: Ghost) -> void:
		print("보스 나타남 %s %.1f초, 레벨 %d" % [boss.data.id, run.night.seconds, run.growth.level])
		var habit := boss.data.habit as BossHabit
		if habit:
			habit.roared.connect(func(at: Ghost) -> void: print("보스 포효 %.1f초, 남은 체력 %.2f" % [run.night.seconds, at.vigor()])))
	run.ghosts.boss_fell.connect(func(kind: GhostData, _at: Vector2) -> void: print("보스 쓰러짐 %s %.1f초" % [kind.id, run.night.seconds]))
	run.ghosts.boss_left.connect(func(kind: GhostData) -> void: print("보스 물러감 %s %.1f초" % [kind.id, run.night.seconds]))


## 노리는 깨달음에 맞는 카드인가. 맞을수록 크다.
static func _fits(card: Upgrade, player: Player) -> float:
	if card.is_rite():
		return 60.0 if card.id == way else 40.0
	if not path:
		return 0.0
	return 20.0 if card.id == path.weapon or (path.weapon == player.job.weapon_id() and card.job == player.job.id and not card.is_relic()) else 0.0


## 막 맞은 주인공 곁에 있는 것. 무엇에 맞는지 셀 때 쓴다.
static func blame(player: Player, ghosts: GhostPack) -> String:
	for tear in ghosts.tears.live:
		if not tear.owner and tear.at.distance_to(player.global_position) < 40.0:
			return "눈물"
	var ghost := ghosts.nearest_ghost(player.global_position)
	return "없음" if not ghost else ghost.data.title + (" 돌진" if ghost.state == Ghost.State.ACT else "")


## 사람처럼 고른다. 목숨이 모자라면 숨을 고르고, 아니면 가장 많이 익힌 공격을 이어서 익힌다.
static func favor(offer: Array[Upgrade], growth: Growth, player: Player) -> int:
	var best := 0
	var most := -1.0
	for i in offer.size():
		var want: float = 1.0 + growth.taken.get(offer[i], 0)
		if offer[i].kind == Upgrade.Kind.MEND:
			want = 99.0 if player.health.left <= 3 else 0.0
		elif offer[i].is_stat():
			want = 0.5 if offer[i].stat in [Stats.Kind.FEET, Stats.Kind.PULL, Stats.Kind.WISDOM] else 1.5
		elif offer[i].is_relic() and growth.mastery(offer[i].id) < WeaponPath.STEPS:      # 사람처럼 새 무기를 집고, 깨달을 때까지 익힌다
			want += 1.5
		want += _fits(offer[i], player)
		if want > most:
			most = want
			best = i
	return best


## 시험에서는 엽전으로 여는 무기도 모두 열어 둔다("new"를 더하면 처음 하는 사람처럼 잠근 채로). "trained"면 수련도 끝까지 올린다.
static func unlock(asked: PackedStringArray, book: TrainingBook) -> void:
	for training in book.trainings if asked.has("trained") else [] as Array[Training]:
		while training.level() < training.prices.size():
			Save.raise(&"stat", training.id)
	for id: StringName in [&"heaven", &"tiger"]:
		if Save.level_of(&"relic", id) == 0:
			Save.raise(&"relic", id)


## "job=shaman"처럼 부르면 그 직업으로 갈아입힌다.
static func dress(player: Player, book: JobBook, asked: PackedStringArray) -> void:
	for job in book.jobs:
		if asked.has("job=%s" % job.id):
			player.suit(job)


## "arms"면 주인공에게서 나가지 않는 네 공격을, "arms=tiger"면 그 카드 하나만 두 단계씩 익힌다("many"면 끝까지).
static func arm(growth: Growth, asked: PackedStringArray) -> bool:
	var any := false
	for card in growth.choices:
		if card.job not in [&"", growth.player.job.id]:
			continue
		if asked.has("arms=%s" % card.id) or (asked.has("arms") and card.id in [&"heaven", &"more_bolts", &"knives", &"totem", &"tiger"]):
			any = true
			for i in card.steps.size() if asked.has("many") else 2:
				growth.learn(card)
	if asked.has("old"):      # 새 공격 네 가지가 없던 때와 난이도를 견준다
		growth.choices = growth.choices.filter(func(card: Upgrade) -> bool: return card.id not in [&"heaven", &"more_bolts", &"knives", &"totem", &"tiger"])
	return any


## 단계마다 수, 세기, 간격, 크기 가운데 하나는 나아져야 한다. 나빠지는 것은 없어야 한다.
static func every_step_counts(card: Upgrade) -> bool:
	for i in range(1, card.steps.size()):
		var was := card.steps[i - 1]
		var now := card.steps[i]
		if now.count < was.count or now.force < was.force or now.every > was.every or now.size < was.size:
			return false
		if now.count == was.count and now.force == was.force and now.every == was.every and now.size == was.size:
			return false
	return true
