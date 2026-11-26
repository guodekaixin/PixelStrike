class_name GameSettings
extends Node
## 设置总线（单例 Settings）。
## 所有设置项集中在这里，信号驱动生效；UI 与游戏逻辑都不直接改局部变量。
## 新增设置项的步骤：加字段 -> 加信号 -> 在 setter 里 emit -> save_settings()。

signal mouse_sensitivity_changed(value: float)
signal fov_changed(value: float)
signal master_volume_changed(value: float)
signal resolution_scale_changed(value: float)

const SAVE_PATH := "user://settings.json"

## 鼠标灵敏度（弧度/像素，M1 里乘在 relative.x/y 上）
var mouse_sensitivity: float = 0.0022:
	set(v):
		mouse_sensitivity = clampf(v, 0.0002, 0.02)
		mouse_sensitivity_changed.emit(mouse_sensitivity)

## 垂直视场角（度）
var fov: float = 75.0:
	set(v):
		fov = clampf(v, 60.0, 110.0)
		fov_changed.emit(fov)

## 主音量（线性 0..1）
var master_volume: float = 1.0:
	set(v):
		master_volume = clampf(v, 0.0, 1.0)
		master_volume_changed.emit(master_volume)

## 3D 渲染分辨率缩放（0.5 = 半分辨率渲染，保帧率用）
var resolution_scale: float = 1.0:
	set(v):
		resolution_scale = clampf(v, 0.5, 2.0)
		resolution_scale_changed.emit(resolution_scale)


func _ready() -> void:
	load_settings()
	_apply_volume()
	_apply_resolution_scale()
	master_volume_changed.connect(func(_v: float) -> void: _apply_volume())
	resolution_scale_changed.connect(func(_v: float) -> void: _apply_resolution_scale())


## 音量：作用于主总线（dB 换算）
func _apply_volume() -> void:
	AudioServer.set_bus_volume_db(0, linear_to_db(maxf(0.0001, master_volume)))


## 3D 渲染分辨率缩放（低配机器保帧率）
func _apply_resolution_scale() -> void:
	var vp := get_viewport()
	if vp == null:
		return
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = resolution_scale


func load_settings() -> void:
	if not FileAccess.file_exists(SAVE_PATH):
		return
	var f := FileAccess.open(SAVE_PATH, FileAccess.READ)
	if f == null:
		return
	var raw: Variant = JSON.parse_string(f.get_as_text())
	if raw is Dictionary:
		if raw.has("mouse_sensitivity"):
			mouse_sensitivity = raw["mouse_sensitivity"]
		if raw.has("fov"):
			fov = raw["fov"]
		if raw.has("master_volume"):
			master_volume = raw["master_volume"]
		if raw.has("resolution_scale"):
			resolution_scale = raw["resolution_scale"]


func save_settings() -> void:
	var f := FileAccess.open(SAVE_PATH, FileAccess.WRITE)
	if f == null:
		push_warning("Settings.save_settings: 无法写入 %s" % SAVE_PATH)
		return
	f.store_string(JSON.stringify({
		"mouse_sensitivity": mouse_sensitivity,
		"fov": fov,
		"master_volume": master_volume,
		"resolution_scale": resolution_scale,
	}))
