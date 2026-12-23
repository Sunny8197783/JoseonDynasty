class_name TrainingBook
extends Resource
## 수련 목록

@export var trainings: Array[Training] = []


## 밤을 시작하기 전에 지금까지 수련한 만큼을 주인공에게 준다.
func give(player: Player) -> void:
	for training in trainings:
		var much := training.each * training.level()
		if training.stat == Stats.Kind.VIGOR:
			player.health.start_with(roundi(much))
		else:
			player.arsenal.stats.train(training.stat, much)
