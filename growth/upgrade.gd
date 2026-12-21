class_name Upgrade
extends Resource
## 레벨업 때 고르는 강화 하나. 카드에 보이는 그림과 글, 그리고 얼마나 강해지는지를 담는다.

enum Kind { MORE_WAVES, BIG_WAVE, FAST_BLADE, BEHIND, TALISMANS, FAST_FEET, MEND }

@export var kind := Kind.MORE_WAVES
@export var title := ""
@export var line := ""
@export var picture: Texture2D
## 몇 번까지 고를 수 있는가. 0이면 끝이 없다.
@export var most := 4
## 한 번 고를 때 더하거나(개수) 곱하는(크기, 간격, 빠르기) 값
@export var amount := 1.0
## 함께 늘어나는 피해. 검기와 부적에 모두 더해진다(커다란 검기 카드만 쓴다)
@export var damage := 0.0
