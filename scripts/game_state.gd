extends Node
## 游戏进度存档（单例 GameState）：最佳成绩与解锁进度。
## v1 只存 best；扩展接口：新进度字段加进 DEFAULTS 即自动持久化。

const SAVE_PATH := "user://save.json"

## 各字段默认值——新进度项只需在此加一行
const DEFAULTS := {
	"best_score": 0,
	"best_wave": 0,
}

var data: Dictionary = DEFAULTS.duplicate()


func _ready() -> void:
	load_save()


func record_run(score: int, wave: int) -> bool:
	## 记录一局结果。刷新最佳成绩返回 true（UI 可据此提示"新纪录"）。
	var is_new_best := score > int(data["best_score"])
	data["best_score"] = maxi(int(data["best_score"]), score)
	data["best_wave"] = maxi(int(data["best_wave"]), wave)
	save()
	return is_new_best


func load_save() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var raw: Variant = JSON.parse_string(f.get_as_text())
	if raw is Dictionary:
		for key: String in DEFAULTS.keys():
			if raw.has(key):
				data[key] = raw[key]


func save() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("GameState.save: 无法写入 %s" % SAVE_PATH)
		return
	f.store_string(JSON.stringify(data))
