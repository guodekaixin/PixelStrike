class_name WeaponRig
extends Node3D
## 武器控制器。挂在 Camera3D 下：射击射线以相机位置/朝向为准。
## 职责：弹匣/备弹管理、开火（含霰弹多弹丸）、自动换弹、武器切换。
## 输入在本节点 _process 里读 Input 动作；fire_once() 是纯逻辑入口，测试可直接调用。

signal ammo_changed(mag: int, reserve: int)
signal weapon_switched(weapon: WeaponData, index: int)
signal reload_started(seconds: float)
signal reload_finished
signal fired(hit_count: int, damage_total: float)
signal recoil(kick_deg: float)

## v1 默认出装（武器 = .tres 数据表；后续出装/解锁在此数组上扩展）
const DEFAULT_LOADOUT := [
	"res://data/weapons/pistol.tres",
	"res://data/weapons/smg.tres",
	"res://data/weapons/shotgun.tres",
]

@export var weapons: Array[WeaponData] = []

var _index: int = 0
var _cooldown: float = 0.0
var _reload_left: float = 0.0        ## >0 表示换弹中（剩余秒数）
var _ammo: Array[int] = []           ## 各武器当前弹匣
var _reserve: Array[int] = []        ## 各武器当前备弹


func _ready() -> void:
	if weapons.is_empty():
		for path: String in DEFAULT_LOADOUT:
			weapons.append(load(path) as WeaponData)
	for w: WeaponData in weapons:
		_ammo.append(w.mag_size)
		_reserve.append(w.reserve_start)
	weapon_switched.emit(current(), _index)
	ammo_changed.emit(_ammo[_index], _reserve[_index])


func _process(delta: float) -> void:
	_cooldown = maxf(0.0, _cooldown - delta)
	if _reload_left > 0.0:
		_reload_left -= delta
		if _reload_left <= 0.0:
			_finish_reload()
		return
	if Input.is_action_just_pressed("reload"):
		_start_reload()
	if _wants_trigger():
		fire_once()


func current() -> WeaponData:
	return weapons[_index]


func mag() -> int:
	return _ammo[_index]


func reserve() -> int:
	return _reserve[_index]


func is_reloading() -> bool:
	return _reload_left > 0.0


## 纯逻辑开火入口：受冷却/换弹状态门控，测试与真实输入共用。
func fire_once() -> void:
	if weapons.is_empty() or _cooldown > 0.0 or is_reloading():
		return
	var w := current()
	if _ammo[_index] <= 0:
		_start_reload()   # 打空自动换弹
		return
	_ammo[_index] -= 1
	_cooldown = 1.0 / w.fire_rate

	var cam := get_parent() as Camera3D
	var hits := 0
	var dmg_total := 0.0
	if cam != null:
		var space := get_world_3d().direct_space_state
		var from := cam.global_position
		var base_dir := -cam.global_basis.z
		var exclude: Array[RID] = []
		var body := _owner_body()
		if body != null:
			exclude.append(body.get_rid())
		for _p: int in w.pellets:
			var dir := _sample_spread_dir(cam, base_dir, w.spread_deg)
			var q := PhysicsRayQueryParameters3D.create(from, from + dir * w.bullet_range)
			q.exclude = exclude
			var hit := space.intersect_ray(q)
			if hit.is_empty():
				continue
			hits += 1
			var d: float = from.distance_to(hit["position"])
			var dmg := w.damage * _falloff_factor(w, d)
			dmg_total += dmg
			var collider: Object = hit["collider"]
			if collider != null and collider.has_method("take_damage"):
				collider.take_damage(dmg, hit["position"])
	fired.emit(hits, dmg_total)
	recoil.emit(w.recoil_kick)
	ammo_changed.emit(_ammo[_index], _reserve[_index])
	if _ammo[_index] <= 0:
		_start_reload()   # 最后一发打空 -> 立即自动换弹


func switch_to(index: int) -> void:
	if weapons.is_empty() or index == _index or index < 0 or index >= weapons.size():
		return
	_index = index
	_reload_left = 0.0   # 切枪打断换弹
	_cooldown = 0.0
	weapon_switched.emit(current(), _index)
	ammo_changed.emit(_ammo[_index], _reserve[_index])


func cycle(offset: int) -> void:
	if weapons.is_empty():
		return
	switch_to(wrapi(_index + offset, 0, weapons.size()))


func _start_reload() -> void:
	var w := current()
	if is_reloading() or _ammo[_index] >= w.mag_size or _reserve[_index] <= 0:
		return
	_reload_left = w.reload_time
	reload_started.emit(w.reload_time)


func _finish_reload() -> void:
	_reload_left = 0.0
	var w := current()
	var take: int = mini(w.mag_size - _ammo[_index], _reserve[_index])
	_ammo[_index] += take
	_reserve[_index] -= take
	reload_finished.emit()
	ammo_changed.emit(_ammo[_index], _reserve[_index])


## 按武器类型读取开火输入：全自动=按住，半自动=刚按下
func _wants_trigger() -> bool:
	var w := current()
	return Input.is_action_pressed("shoot") if w.auto_fire else Input.is_action_just_pressed("shoot")


## 在锥角内随机采样一个方向（均摊到圆盘，避免中心聚集）
func _sample_spread_dir(cam: Camera3D, base_dir: Vector3, spread_deg: float) -> Vector3:
	if spread_deg <= 0.0:
		return base_dir
	var spread := deg_to_rad(spread_deg)
	var r: float = tan(spread) * sqrt(randf())   # 圆盘均匀采样
	var ang: float = randf() * TAU
	var offset := cam.global_basis * Vector3(cos(ang) * r, sin(ang) * r, 0.0)
	return (base_dir + offset).normalized()


## 超过 falloff_start 后线性衰减到 40%
func _falloff_factor(w: WeaponData, dist: float) -> float:
	if dist <= w.falloff_start:
		return 1.0
	var t := clampf((dist - w.falloff_start) / maxf(1.0, w.bullet_range - w.falloff_start), 0.0, 1.0)
	return lerpf(1.0, 0.4, t)


func _owner_body() -> PhysicsBody3D:
	var n: Node = self
	while n != null:
		if n is PhysicsBody3D:
			return n as PhysicsBody3D
		n = n.get_parent()
	return null
