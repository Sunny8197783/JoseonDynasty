class_name Purse
## 엽전. 밤이 끝날 때마다 조금씩 모이고, 메인 화면에서 수련과 무구와 직업에 쓴다. 저장 파일의 "purse" 칸에 담는다.


static func have() -> int:
	var coins: Variant = Save.part("purse").get("coins")
	return maxi(int(coins), 0) if coins is float or coins is int else 0


static func earn(coins: int) -> void:
	Save.part("purse")["coins"] = have() + coins
	Save.write()


## 값을 치르고 하나를 열거나 한 단계 올린다. 모자라면 아무 일도 없다. kind와 id는 Save.level_of와 같다.
static func buy(kind: StringName, id: StringName, price: int) -> bool:
	if price <= 0 or have() < price:
		return false
	Save.part("purse")["coins"] = have() - price
	Save.raise(kind, id)      # 여기서 엽전까지 한꺼번에 적힌다
	return true
