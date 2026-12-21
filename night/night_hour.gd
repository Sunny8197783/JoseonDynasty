class_name NightHour
extends Resource
## 밤의 한때. 이 시각에 귀신이 얼마나 자주, 얼마나 튼튼하게 나오는지. 사이 시각은 앞뒤를 이어서 쓴다.

## 시작한 지 몇 초인가
@export var at := 0.0
## 귀신이 나오는 간격(초)
@export var every := 1.0
## 한꺼번에 나와 있을 수 있는 귀신 수
@export var crowd := 60
## 귀신의 체력과 빠르기에 곱하는 값
@export var toughness := 1.0
@export var haste := 1.0
