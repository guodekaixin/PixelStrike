extends CanvasLayer
## HUD：准星 + 弹药 + 武器名 + 换弹/暂停提示。只做显示，不持游戏状态。
## process_mode = ALWAYS：暂停时仍响应"点击继续"。

@onready var ammo_label: Label = $AmmoLabel
@onready var weapon_label: Label = $WeaponLabel
@onready var tag_label: Label = $TagLabel
@onready var pause_panel: ColorRect = $PausePanel


func set_ammo(mag: int, reserve: int) -> void:
	ammo_label.text = "%d / %d" % [mag, reserve]


func set_weapon(weapon: WeaponData, index: int) -> void:
	weapon_label.text = "%d · %s" % [index + 1, weapon.weapon_name]


func set_reload(active: bool) -> void:
	tag_label.text = "换弹中..." if active else ""


func set_paused(paused: bool) -> void:
	pause_panel.visible = paused
