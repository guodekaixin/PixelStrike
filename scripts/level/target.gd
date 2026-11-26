extends StaticBody3D
## 可击打靶子：吃伤害、受击闪红、归零后消失。M2 的敌人 AI 会另起脚本。

@export var max_hp: float = 100.0

var _hp: float = 0.0
var _mesh: MeshInstance3D
var _mat: StandardMaterial3D
var _base_color: Color


func _ready() -> void:
	_hp = max_hp
	_mesh = $Mesh as MeshInstance3D
	_mat = _mesh.material_override as StandardMaterial3D
	_base_color = _mat.albedo_color


func take_damage(dmg: float, _hit_pos: Vector3) -> void:
	_hp -= dmg
	_mat.albedo_color = Color(1.0, 0.25, 0.2)
	var tw := create_tween()
	tw.tween_property(_mat, "albedo_color", _base_color, 0.15)
	if _hp <= 0.0:
		queue_free()
