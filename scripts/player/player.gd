extends CharacterBody3D
## 第一人称玩家：移动/跳跃、全自由俯仰视角（指针锁定）、暂停切换。
## 武器逻辑全部在 WeaponRig 子节点；这里只做输入转发与视角。

const WALK_SPEED := 5.5
const JUMP_VELOCITY := 4.6
const PITCH_LIMIT := 89.0

@onready var camera: Camera3D = $Camera
@onready var rig: WeaponRig = $Camera/WeaponRig
@onready var hud: CanvasLayer = $HUD

var _pitch: float = 0.0


func _ready() -> void:
	_capture_mouse()
	Settings.fov_changed.connect(func(v: float) -> void: camera.fov = v)
	camera.fov = Settings.fov
	rig.recoil.connect(_apply_recoil)
	rig.ammo_changed.connect(hud.set_ammo)
	rig.weapon_switched.connect(hud.set_weapon)
	rig.reload_started.connect(func(_t: float) -> void: hud.set_reload(true))
	rig.reload_finished.connect(func() -> void: hud.set_reload(false))
	hud.set_weapon(rig.current(), 0)
	hud.set_ammo(rig.mag(), rig.reserve())
	hud.set_reload(false)


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed("pause"):
		_toggle_pause()
	elif event is InputEventMouseButton and event.pressed:
		# 暂停中点击 = 继续；未锁定时点击 = 重新锁定鼠标
		if get_tree().paused or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			if get_tree().paused:
				get_tree().paused = false
				hud.set_paused(false)
			_capture_mouse()
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var sens: float = Settings.mouse_sensitivity
		rotate_y(-event.relative.x * sens)
		_pitch = clampf(_pitch - event.relative.y * sens, -deg_to_rad(PITCH_LIMIT), deg_to_rad(PITCH_LIMIT))
		camera.rotation.x = _pitch
	elif event.is_action_pressed("weapon_next"):
		rig.cycle(1)
	elif event.is_action_pressed("weapon_prev"):
		rig.cycle(-1)
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.physical_keycode:
			KEY_1: rig.switch_to(0)
			KEY_2: rig.switch_to(1)
			KEY_3: rig.switch_to(2)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity += get_gravity() * delta
	if Input.is_action_just_pressed("jump") and is_on_floor():
		velocity.y = JUMP_VELOCITY
	var dir2 := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(dir2.x, 0.0, dir2.y)).normalized() * WALK_SPEED
	if dir2 != Vector2.ZERO:
		velocity.x = dir.x
		velocity.z = dir.z
	else:
		velocity.x = move_toward(velocity.x, 0.0, WALK_SPEED)
		velocity.z = move_toward(velocity.z, 0.0, WALK_SPEED)
	move_and_slide()


func _apply_recoil(kick_deg: float) -> void:
	_pitch = clampf(_pitch + deg_to_rad(kick_deg), -deg_to_rad(PITCH_LIMIT), deg_to_rad(PITCH_LIMIT))
	camera.rotation.x = _pitch


func _toggle_pause() -> void:
	var paused := not get_tree().paused
	get_tree().paused = paused
	hud.set_paused(paused)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if paused else Input.MOUSE_MODE_CAPTURED


func _capture_mouse() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
