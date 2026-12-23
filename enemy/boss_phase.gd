class_name BossPhase
extends Resource
## 보스와 싸우는 고비 하나. 남은 체력이 until에 닿으면 무릎을 꿇고 다음 고비로 넘어간다.

## 이 고비가 끝나는 남은 체력(0~1)
@export var until := 0.0
## 한 짓을 하고 다음 짓까지의 사이(초)
@export var every := 1.6
## 이 고비가 시작되면 맨 먼저 하는 짓. 없으면 아무거나
@export var opening: BossTrick
## 가까울 때와 멀 때 하는 짓들
@export var near: Array[BossTrick] = []
@export var far: Array[BossTrick] = []
