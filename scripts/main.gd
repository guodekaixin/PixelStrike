extends Node3D
## M0 验证用主场景：空关卡 + 相机 + 地面。
## M1 会替换成真正的第一人称测试关卡。


func _ready() -> void:
	print("[PIXEL STRIKE] main scene ready · Godot %s" % Engine.get_version_info()["string"])
	print("[PIXEL STRIKE] best_score=%d best_wave=%d fov=%.0f sens=%.4f"
		% [GameState.data["best_score"], GameState.data["best_wave"], Settings.fov, Settings.mouse_sensitivity])
