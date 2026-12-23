class_name Veil
## 깨달음으로 나온 큰 짐승이 주인공이나 붉은 자국을 가리면 옅어지게 한다.

## 주인공을 앞에서 가릴 때, 바로 뒤에 겹칠 때, 붉은 자국을 가릴 때의 짙기
const OVER_PLAYER := 0.28
const BEHIND_PLAYER := 0.62
const OVER_OMEN := 0.45
## 주인공의 머리부터 허리까지. 발치는 가려도 어디 있는지 보인다.
const BODY := Rect2(-22, -88, 44, 70)
const STEP := 70.0


## box에 그려지는 것이 지금 얼마나 짙어도 되는가. feet는 발의 높이로, 주인공보다 뒤에 서 있으면 주인공이 앞에 그려지므로 behind만큼 짙다.
static func over(art: Art, box: Rect2, feet := INF, behind := BEHIND_PLAYER) -> float:
	if box.intersects(Rect2(art.player.global_position + BODY.position, BODY.size)):
		return OVER_PLAYER if feet > art.player.global_position.y else behind
	for omen in art.ghosts.omens.live:
		if omen.way == Vector2.ZERO:
			if box.intersects(Rect2(omen.at - omen.size, omen.size * 2.0)):
				return OVER_OMEN
			continue
		var wide := box.grow(omen.size.y * 0.4)
		for k in int(omen.size.x / STEP) + 1:
			if wide.has_point(omen.at + omen.way * STEP * k):
				return OVER_OMEN
	return 1.0
