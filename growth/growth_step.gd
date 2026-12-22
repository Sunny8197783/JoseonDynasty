class_name GrowthStep
extends Resource
## 강화 한 단계. 그 단계까지 익혔을 때의 세기를 통째로 담는다. 수치는 art_source/growth_plan.py의 표에서 고친다.

## 이번 단계에 무엇이 나아지는지. 카드에 보인다.
@export var line := ""
## 한꺼번에 나오는 수(곁 검기, 부적, 벼락, 신칼, 장승, 호랑이)
@export var count := 1
## 기본 피해에 곱하는 값. 날랜 발은 빠르기에 곱한다.
@export var force := 1.0
## 간격(초). 재빠른 칼과 잰 손놀림은 기본 간격에 곱한다.
@export var every := 1.0
## 크기에 곱하는 값
@export var size := 1.0
