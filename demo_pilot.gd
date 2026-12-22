class_name DemoPilot
## 한 판을 통째로 시험할 때 어디로 달릴지 정한다.


## 둘레의 귀신을 모두 피하면서 빈 쪽의 넋불을 줍는다. 한 판을 통째로 해 볼 때 쓴다.
static func dodge(player: Player, ghosts: GhostPack, souls: Souls) -> Vector2:
	var here := player.global_position
	var way := (player.arena.ground().get_center() - here) / 2600.0
	for at in ghosts.nearest_many(here, 16, 240.0):
		way += at.direction_to(here) * pow(110.0 / maxf(at.distance_to(here), 30.0), 2.0)
	for omen in ghosts.omens.live:      # 붉은 자국 밖으로 나간다
		if omen.way == Vector2.ZERO:
			if Omens.within(here, omen.at, omen.size.x + 40.0):
				way += omen.at.direction_to(here) * 5.0
		else:
			var gap := (here - omen.at).rotated(-omen.way.angle())
			if gap.x > -30.0 and gap.x < omen.size.x + 40.0 and absf(gap.y) < omen.size.y * 0.5 + 30.0:
				way += omen.way.orthogonal() * (4.0 if gap.y > 0.0 else -4.0)
	for tear in ghosts.tears.live:
		var gap := here - tear.at
		if not tear.owner and gap.length() < 170.0 and gap.dot(tear.velocity) > 0.0:
			way += tear.velocity.normalized().orthogonal() * (2.5 if gap.dot(tear.velocity.orthogonal()) > 0.0 else -2.5)
	var soul := souls.nearest(here) - here
	if soul != Vector2.ZERO:
		way += soul.normalized() * 0.55
	return way.normalized()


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
		elif offer[i].kind == Upgrade.Kind.FAST_FEET:
			want = 0.5
		if want > most:
			most = want
			best = i
	return best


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
