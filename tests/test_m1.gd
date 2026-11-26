extends SceneTree
## M1 自检：玩家/武器/弹药/自动换弹/命中/切换 全流程断言。
## 运行：godot_console --headless --path . --script res://tests/test_m1.gd
## 退出码 0 = 全部通过。
## 注意：headless 帧率不锁 60，计时断言一律用真实时钟（ticks_msec）。

const RELOAD_WAIT_MS := 1400   # 换弹 1.1s + 余量

var _frame: int = 0
var _level: Node3D
var _player: CharacterBody3D
var _rig: WeaponRig
var _fails: Array[String] = []
var _fired_seen: bool = false
var _hit_count: int = -1
var _reload_start_ms: int = 0
var _reload_checked: bool = false


func _initialize() -> void:
	var scene := load("res://scenes/level/test_range.tscn") as PackedScene
	_level = scene.instantiate()
	root.add_child(_level)


func _process(_delta: float) -> bool:
	_frame += 1
	match _frame:
		10: _check_ready()
		20: _check_fire_hit()
		30: _check_ammo_and_switch()
		40: _check_auto_reload_trigger()
	if _frame > 40 and not _reload_checked and Time.get_ticks_msec() - _reload_start_ms >= RELOAD_WAIT_MS:
		_check_reload_done()
		_finish()
	return false


func _ok(cond: bool, what: String) -> void:
	if not cond:
		_fails.append(what)


func _check_ready() -> void:
	_player = _level.get_node_or_null("Player") as CharacterBody3D
	_ok(_player != null, "玩家节点存在")
	if _player == null:
		_finish()
		return
	_rig = _player.get_node("Camera/WeaponRig") as WeaponRig
	_ok(_rig != null, "WeaponRig 存在")
	_ok(_rig != null and _rig.weapons.size() == 3, "默认出装 3 把武器")
	_ok(_rig != null and _rig.mag() == 12, "手枪初始弹匣 = 12")
	_ok(_rig != null and _rig.current().weapon_name == "手枪", "初始武器 = 手枪")
	# 对准 Target1（玩家在 z=8, 目标在 z=0，默认朝向 -Z 正好对准）
	_player.global_position = Vector3(0, 1, 8)
	_player.rotation.y = 0.0
	_player._pitch = 0.0
	_player.camera.rotation.x = 0.0
	_rig.fired.connect(func(hits: int, _dmg: float) -> void:
		_fired_seen = true
		_hit_count = hits)


func _check_fire_hit() -> void:
	if _rig == null:
		return
	var target := _level.get_node("Target1")
	var hp_before: float = target._hp
	_rig.fire_once()
	_ok(_fired_seen, "fired 信号发出")
	_ok(_hit_count == 1, "命中 1 弹丸（实际 %d）" % _hit_count)
	_ok(target._hp < hp_before, "靶子掉血：%0.1f -> %0.1f" % [hp_before, target._hp])
	_ok(_rig.mag() == 11, "开火后弹匣 12 -> 11（实际 %d）" % _rig.mag())


func _check_ammo_and_switch() -> void:
	if _rig == null:
		return
	_rig.switch_to(1)
	_ok(_rig.current().weapon_name == "冲锋枪", "切换到冲锋枪")
	_ok(_rig.mag() == 30, "冲锋枪弹匣 = 30")
	_rig.cycle(1)
	_ok(_rig.current().weapon_name == "霰弹枪", "滚轮循环到霰弹枪")
	_ok(_rig.current().pellets == 8, "霰弹枪 8 弹丸")
	_rig.switch_to(0)
	_ok(_rig.current().weapon_name == "手枪", "切回手枪")


func _check_auto_reload_trigger() -> void:
	if _rig == null:
		return
	_rig._ammo[0] = 0          # 模拟打空
	_rig.fire_once()
	_ok(_rig.is_reloading(), "打空后自动进入换弹")
	_ok(_rig.mag() == 0, "换弹未完成前弹匣仍为 0")
	_reload_start_ms = Time.get_ticks_msec()


func _check_reload_done() -> void:
	if _rig == null:
		return
	_reload_checked = true
	_ok(not _rig.is_reloading(), "换弹已完成")
	_ok(_rig.mag() == 12, "换弹后弹匣补满（实际 %d）" % _rig.mag())
	_ok(_rig.reserve() == 36, "备弹 48 -> 36（弹匣空了补满 12 发，实际 %d）" % _rig.reserve())


func _finish() -> void:
	if _fails.is_empty():
		print("SELFTEST M1 PASS")
		quit(0)
	else:
		for f: String in _fails:
			print("SELFTEST FAIL: " + f)
		quit(1)
