class_name Halt
## 싸움을 멈추는 까닭들. 카드, 깨달음, 멈춤 화면이 저마다 이름을 대고 멈추고, 모두 놓아야 다시 흐른다.

static var _held: Dictionary[StringName, bool] = {}


static func hold(tree: SceneTree, who: StringName) -> void:
	_held[who] = true
	tree.paused = true


static func release(tree: SceneTree, who: StringName) -> void:
	_held.erase(who)
	tree.paused = not _held.is_empty()


## 판을 새로 불러올 때 남은 것을 모두 놓는다.
static func clear(tree: SceneTree) -> void:
	_held.clear()
	tree.paused = false
