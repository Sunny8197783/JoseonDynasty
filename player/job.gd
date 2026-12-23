class_name Job
extends Resource
## 직업 하나. 겉모습, 손에 쥔 것, 기본 공격이 다르다. 새 직업은 이 자원을 하나 만들어 jobs.tres의 목록에 넣으면 된다.

## 검기를 날린다 / 방울을 흔들어 벼락을 부른다
enum Weapon { SWORD, HEAVEN }

## 저장 파일에 적히는 이름. 한 번 정하면 바꾸지 않는다.
@export var id: StringName
@export var title := ""
@export var line := ""
## 직업을 고를 때 보일 그림
@export var portrait: Texture2D
## 싸우는 동안 왼쪽 위에 보일 얼굴
@export var face: Texture2D
@export var weapon := Weapon.SWORD
## 자세마다의 그림. 비우면 검객의 그림을 쓴다.
@export var pictures: Dictionary[StringName, Texture2D] = {}
## 달릴 때 게임이 그리는 두 다리의 색
@export var legs := Color.WHITE
## 손에 쥔 물건과 그 그림에서 손이 쥐는 곳, 크기. 비우면 검집에 든 검
@export var held: Texture2D
@export var held_at := Vector2.ZERO
@export var held_scale := 1.0
## 자세마다 손의 자리(발 기준)와 물건이 기우는 각도를 (x, y, 각도)로
@export var hands: Dictionary[StringName, Vector3] = {}
## 여는 값(엽전). 0이면 처음부터 열려 있고, 아니면 살 때까지(Purse.buy(&"job", id, price)) 잠겨 있다.
@export var price := 0


## 처음 쥔 무기의 이름. 깨달음의 길을 찾을 때 쓴다.
func weapon_id() -> StringName:
	return &"sword" if weapon == Weapon.SWORD else &"heaven"


func opened() -> bool:
	return price == 0 or Save.level_of(&"job", id) > 0
