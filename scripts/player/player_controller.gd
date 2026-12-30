class_name PlayerController
extends CharacterBody3D
## Controlador en 1ra/3ra persona del mecánico de la Forja del Eclipse.
## Incluye cámara toggleable (V), viewmodel animado, avatar 3D articulado,
## hotbar 1–6 (4 herramientas + 2 armas), combate real, desgaste y raycast interactivo.

signal interact_prompt_changed(text: String)
signal interacted(kind: String, target_node: Node)
signal sfx_requested(sound_name: String)
signal crosshair_kick(amount: float)
signal ammo_changed(cur_ammo: int, max_ammo: int, reloading: bool)
signal scan_reported(text: String)
signal camera_mode_changed(is_third_person: bool)

const MOVE_SPEED: float = 6.2
const JUMP_VELOCITY: float = 5.4
const GRAVITY: float = 16.0
const MOUSE_SENS: float = 0.0024
const JOY_LOOK_SENS: float = 2.4
const INTERACT_RANGE: float = 4.2

var _head: Node3D = null
var _fp_cam: Camera3D = null
var _vm_pivot: Node3D = null
var _vm_holder: Node3D = null

var _shoulder_pivot: Node3D = null
var _spring_arm: SpringArm3D = null
var _tp_cam: Camera3D = null
var _avatar: Node3D = null
var _avatar_hand: Node3D = null
var _avatar_legs: Array[Node3D] = []
var _avatar_arms: Array[Node3D] = []

var _world: WorkshopBuilder = null
var _horde_parent: Node3D = null
var _fx_parent: Node3D = null

var _pitch: float = -0.06
var _bob_t: float = 0.0
var _recoil: float = 0.0
var _swing_t: float = 0.0
var _fire_cd: float = 0.0
var _reload_timer: float = 0.0
var _aim_blend: float = 0.0

var _pointer_captured: bool = false
var _modal_open: bool = false
var _controls_enabled: bool = false

var _current_interact_target: Node = null
var _current_interact_kind: String = ""
var _ammo_by_uid: Dictionary = {}
var _active_mesh_key: String = ""
var _transient_fx: Array[Dictionary] = []

var _vm_base_pos: Vector3 = Vector3(0.34, -0.28, -0.54)
var _vm_aim_pos: Vector3 = Vector3(0.02, -0.20, -0.44)


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1

	var col: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = 0.36
	cap.height = 1.08
	col.shape = cap
	col.position = Vector3(0.0, 0.90, 0.0)
	add_child(col)

	# 1ra persona: pivote a altura de ojos (1.62m sobre los pies).
	_head = Node3D.new()
	_head.name = "Head"
	_head.position = Vector3(0.0, 1.62, 0.0)
	add_child(_head)

	_fp_cam = Camera3D.new()
	_fp_cam.name = "FirstPersonCamera"
	_fp_cam.fov = 72.0
	_fp_cam.near = 0.08
	_head.add_child(_fp_cam)

	_vm_pivot = Node3D.new()
	_vm_pivot.name = "ViewModelPivot"
	_vm_pivot.position = _vm_base_pos
	_head.add_child(_vm_pivot)

	_vm_holder = Node3D.new()
	_vm_holder.name = "ViewModelHolder"
	_vm_pivot.add_child(_vm_holder)

	# 3ra persona: brazo sobre el hombro derecho con avatar cel-shaded.
	_shoulder_pivot = Node3D.new()
	_shoulder_pivot.name = "ShoulderPivot"
	_shoulder_pivot.position = Vector3(0.65, 1.75, 0.0)
	add_child(_shoulder_pivot)

	_spring_arm = SpringArm3D.new()
	_spring_arm.name = "ThirdPersonSpring"
	_spring_arm.spring_length = 3.4
	_spring_arm.collision_mask = 1
	_shoulder_pivot.add_child(_spring_arm)

	_tp_cam = Camera3D.new()
	_tp_cam.name = "ThirdPersonCamera"
	_tp_cam.fov = 66.0
	_tp_cam.near = 0.1
	_spring_arm.add_child(_tp_cam)

	_avatar = ModelFactory.create_mechanic_character()
	_avatar.name = "MechanicAvatar"
	add_child(_avatar)
	_avatar_hand = _avatar.find_child("HandSocket", true, false) as Node3D
	var l_leg: Node3D = _avatar.get_node_or_null("LeftLeg") as Node3D
	var r_leg: Node3D = _avatar.get_node_or_null("RightLeg") as Node3D
	if l_leg != null and r_leg != null:
		_avatar_legs = [l_leg, r_leg]
	var l_arm: Node3D = _avatar.get_node_or_null("LeftArm") as Node3D
	var r_arm: Node3D = _avatar.get_node_or_null("RightArm") as Node3D
	if l_arm != null and r_arm != null:
		_avatar_arms = [l_arm, r_arm]

	_fx_parent = Node3D.new()
	_fx_parent.name = "CombatFX"
	_fx_parent.top_level = true
	add_child(_fx_parent)

	GameState.weapon_changed.connect(_refresh_held_model)
	_apply_camera_mode(GameState.is_third_person)
	_refresh_held_model()


func bind_refs(world: WorkshopBuilder, horde_parent: Node3D) -> void:
	_world = world
	_horde_parent = horde_parent


func reset_spawn() -> void:
	global_position = Vector3(0.0, 0.05, -1.2)
	velocity = Vector3.ZERO
	rotation = Vector3.ZERO
	_pitch = -0.05
	_head.rotation.x = _pitch
	_shoulder_pivot.rotation.x = _pitch
	_ammo_by_uid.clear()
	_refresh_held_model()


func set_gameplay_active(active: bool) -> void:
	_controls_enabled = active
	if active and not _modal_open:
		_capture_mouse(true)
		_apply_camera_mode(GameState.is_third_person)
	else:
		_capture_mouse(false)


func set_modal_open(is_open: bool) -> void:
	_modal_open = is_open
	if is_open:
		_capture_mouse(false)
	elif _controls_enabled:
		_capture_mouse(true)


func toggle_camera_mode() -> void:
	var tp: bool = GameState.toggle_camera_mode()
	_apply_camera_mode(tp)
	sfx_requested.emit("camera_toggle")
	camera_mode_changed.emit(tp)


func _apply_camera_mode(third_person: bool) -> void:
	if _fp_cam == null or _tp_cam == null:
		return
	if _controls_enabled:
		_fp_cam.current = not third_person
		_tp_cam.current = third_person
	_vm_pivot.visible = not third_person
	_avatar.visible = third_person


func restore_active_camera() -> void:
	_apply_camera_mode(GameState.is_third_person)


func _capture_mouse(capture: bool) -> void:
	_pointer_captured = capture
	if DisplayServer.get_name() == "headless":
		return
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED if capture else Input.MOUSE_MODE_VISIBLE


func _unhandled_input(event: InputEvent) -> void:
	if not _controls_enabled or _modal_open:
		return

	if event is InputEventMouseMotion and _pointer_captured:
		var mm: InputEventMouseMotion = event as InputEventMouseMotion
		_rotate_look(-mm.relative.x * MOUSE_SENS, -mm.relative.y * MOUSE_SENS)

	if event is InputEventMouseButton and (event as InputEventMouseButton).pressed:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_WHEEL_UP:
			_cycle_slot(-1)
		elif mb.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			_cycle_slot(1)
		elif not _pointer_captured and mb.button_index == MOUSE_BUTTON_LEFT:
			_capture_mouse(true)

	if event is InputEventKey and (event as InputEventKey).pressed and not (event as InputEventKey).echo:
		var ke: InputEventKey = event as InputEventKey
		if ke.keycode == KEY_Q:
			_cycle_slot(1)

	if event.is_action_pressed("toggle_camera"):
		toggle_camera_mode()
	elif event.is_action_pressed("interact"):
		_try_interact()
	elif event.is_action_pressed("reload"):
		_start_reload()
	elif event.is_action_pressed("slot_1"):
		_select_slot(1)
	elif event.is_action_pressed("slot_2"):
		_select_slot(2)
	elif event.is_action_pressed("slot_3"):
		_select_slot(3)
	elif event.is_action_pressed("slot_4"):
		_select_slot(4)
	elif event.is_action_pressed("slot_5"):
		_select_slot(5)
	elif event.is_action_pressed("slot_6"):
		_select_slot(6)


func _select_slot(slot_num: int) -> void:
	_reload_timer = 0.0
	GameState.select_hotbar_slot(slot_num)
	sfx_requested.emit("ui_click")
	_emit_ammo_status()


func _cycle_slot(dir: int) -> void:
	var cur: int = 1
	if GameState.active_slot_type == "tool":
		var idx: int = GameData.TOOL_ORDER.find(GameState.active_tool_id)
		cur = idx + 1 if idx >= 0 else 1
	else:
		cur = 5 if GameState.active_weapon_uid == GameState.equipped_slot_5_uid else 6
	var next_slot: int = ((cur - 1 + dir + 6) % 6) + 1
	_select_slot(next_slot)


func _rotate_look(yaw_delta: float, pitch_delta: float) -> void:
	rotation.y += yaw_delta
	_pitch = clampf(_pitch + pitch_delta, -1.22, 1.22)
	_head.rotation.x = _pitch
	_shoulder_pivot.rotation.x = _pitch


func _physics_process(delta: float) -> void:
	_update_transient_fx(delta)

	if not _controls_enabled or _modal_open:
		velocity.x = 0.0
		velocity.z = 0.0
		return

	# Mira con stick derecho de gamepad (Steam Deck!)
	var joy_x: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_X)
	var joy_y: float = Input.get_joy_axis(0, JOY_AXIS_RIGHT_Y)
	if absf(joy_x) > 0.14 or absf(joy_y) > 0.14:
		_rotate_look(-joy_x * JOY_LOOK_SENS * delta, -joy_y * JOY_LOOK_SENS * delta)

	# Movimiento WASD relativo a la cámara
	var move_in: Vector2 = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var basis_y: Basis = Basis(Vector3.UP, rotation.y)
	var move_dir: Vector3 = (basis_y * Vector3(move_in.x, 0.0, move_in.y))
	move_dir.y = 0.0
	if move_dir.length_squared() > 0.001:
		move_dir = move_dir.normalized()

	var spd: float = MOVE_SPEED * (0.72 if Input.is_action_pressed("aim") else 1.0)
	velocity.x = lerpf(velocity.x, move_dir.x * spd, clampf(delta * 14.0, 0.0, 1.0))
	velocity.z = lerpf(velocity.z, move_dir.z * spd, clampf(delta * 14.0, 0.0, 1.0))

	if is_on_floor():
		if Input.is_action_just_pressed("jump"):
			velocity.y = JUMP_VELOCITY
	else:
		velocity.y -= GRAVITY * delta

	move_and_slide()
	if global_position.y < 0.0:
		global_position.y = 0.0
		velocity.y = 0.0

	# Enfriamiento y recarga
	_fire_cd = maxf(0.0, _fire_cd - delta)
	_recoil = maxf(0.0, _recoil - delta * 6.0)
	_swing_t = maxf(0.0, _swing_t - delta * 4.5)

	if _reload_timer > 0.0:
		_reload_timer -= delta
		if _reload_timer <= 0.0:
			_finish_reload()

	if Input.is_action_pressed("attack") and _fire_cd <= 0.0 and _reload_timer <= 0.0:
		_perform_primary_action()

	# Zoom de mira (RMB)
	var aiming: bool = Input.is_action_pressed("aim")
	_aim_blend = lerpf(_aim_blend, 1.0 if aiming else 0.0, clampf(delta * 12.0, 0.0, 1.0))
	_fp_cam.fov = lerpf(72.0, 52.0, _aim_blend)
	_tp_cam.fov = lerpf(66.0, 50.0, _aim_blend)

	_update_animations(delta, move_dir.length())
	_update_interact_raycast()


func _update_animations(delta: float, move_amount: float) -> void:
	if move_amount > 0.1 and is_on_floor():
		_bob_t += delta * 9.5
	else:
		_bob_t += delta * 1.6

	var bob_x: float = cos(_bob_t * 0.5) * (0.022 if move_amount > 0.1 else 0.004)
	var bob_y: float = sin(_bob_t) * (0.026 if move_amount > 0.1 else 0.006)
	var target_vm: Vector3 = _vm_base_pos.lerp(_vm_aim_pos, _aim_blend)
	target_vm += Vector3(bob_x, bob_y, _recoil * 0.14)
	_vm_pivot.position = target_vm
	_vm_pivot.rotation = Vector3(_recoil * 0.24 - sin(_swing_t * PI) * 0.65, -sin(_swing_t * PI) * 0.45, 0.0)

	# Animación del avatar en 3ra persona.
	if _avatar.visible:
		var leg_swing: float = sin(_bob_t) * (0.55 if move_amount > 0.1 else 0.0)
		if _avatar_legs.size() == 2:
			_avatar_legs[0].rotation.x = leg_swing
			_avatar_legs[1].rotation.x = -leg_swing
		if _avatar_arms.size() == 2:
			_avatar_arms[0].rotation.x = -leg_swing * 0.6
			_avatar_arms[1].rotation.x = -0.55 + _pitch * 0.55 + _recoil * 0.45 - sin(_swing_t * PI) * 0.9


func _get_active_camera() -> Camera3D:
	return _tp_cam if GameState.is_third_person else _fp_cam


func _get_aim_ray() -> Dictionary:
	var cam: Camera3D = _get_active_camera()
	var origin: Vector3 = cam.global_position
	var dir: Vector3 = -cam.global_transform.basis.z.normalized()
	return {"origin": origin, "dir": dir}


func _update_interact_raycast() -> void:
	var ray: Dictionary = _get_aim_ray()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		ray["origin"] as Vector3,
		(ray["origin"] as Vector3) + (ray["dir"] as Vector3) * (INTERACT_RANGE + (3.2 if GameState.is_third_person else 0.0))
	)
	q.collide_with_areas = true
	q.collide_with_bodies = true
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)

	var found_node: Node = null
	var found_label: String = ""
	var found_kind: String = ""

	if not hit.is_empty():
		var col: Object = hit.get("collider", null)
		if col is Node:
			var n: Node = col as Node
			if n.is_in_group("interactable"):
				found_node = n
			elif n.get_parent() != null and n.get_parent().is_in_group("interactable"):
				found_node = n.get_parent()
			if found_node != null:
				found_kind = String(found_node.get_meta("interact_kind", ""))
				found_label = String(found_node.get_meta("label", "Interactuar"))

	_current_interact_target = found_node
	_current_interact_kind = found_kind
	if found_node != null:
		interact_prompt_changed.emit("[E] " + found_label)
	else:
		interact_prompt_changed.emit("")


func _try_interact() -> void:
	if _current_interact_target == null:
		return
	interacted.emit(_current_interact_kind, _current_interact_target)


func _refresh_held_model() -> void:
	var key: String = ""
	var node_fp: Node3D = null
	var node_tp: Node3D = null

	if GameState.active_slot_type == "tool":
		var t_id: String = GameState.active_tool_id
		key = "tool_" + t_id
		if key != _active_mesh_key:
			node_fp = ModelFactory.create_tool_mesh(t_id)
			node_tp = ModelFactory.create_tool_mesh(t_id)
	else:
		var w: Dictionary = GameState.get_active_weapon()
		if not w.is_empty():
			var w_id: String = String(w.get("id", "llave_maza"))
			var rar: int = int(w.get("rarity", 1))
			var auth: String = String(w.get("authenticity", "original"))
			var tells: Dictionary = w.get("tells", {})
			key = "wpn_%s_%d_%s_%s" % [w_id, rar, auth, String(w.get("uid", ""))]
			if key != _active_mesh_key:
				node_fp = ModelFactory.create_weapon_mesh(w_id, rar, auth, tells)
				node_tp = ModelFactory.create_weapon_mesh(w_id, rar, auth, tells)
			_ensure_ammo_entry(w)

	if key != _active_mesh_key and _vm_holder != null:
		_active_mesh_key = key
		for c: Node in _vm_holder.get_children():
			c.queue_free()
		if node_fp != null:
			_vm_holder.add_child(node_fp)
		if _avatar_hand != null:
			for c: Node in _avatar_hand.get_children():
				c.queue_free()
			if node_tp != null:
				node_tp.scale = Vector3.ONE * 0.92
				_avatar_hand.add_child(node_tp)

	_emit_ammo_status()


func _ensure_ammo_entry(w: Dictionary) -> int:
	var uid: String = String(w.get("uid", ""))
	var w_def: Dictionary = GameData.get_weapon_def(String(w.get("id", "llave_maza")))
	var clip: int = int(w_def.get("clip", 0))
	if clip <= 0:
		return 0
	if not _ammo_by_uid.has(uid):
		_ammo_by_uid[uid] = clip
	return int(_ammo_by_uid[uid])


func _emit_ammo_status() -> void:
	if GameState.active_slot_type == "tool":
		ammo_changed.emit(-1, -1, false)
		return
	var w: Dictionary = GameState.get_active_weapon()
	if w.is_empty():
		ammo_changed.emit(-1, -1, false)
		return
	var w_def: Dictionary = GameData.get_weapon_def(String(w.get("id", "llave_maza")))
	var clip: int = int(w_def.get("clip", 0))
	if clip <= 0:
		ammo_changed.emit(-1, -1, false)
		return
	ammo_changed.emit(_ensure_ammo_entry(w), clip, _reload_timer > 0.0)


func _start_reload() -> void:
	if GameState.active_slot_type != "weapon" or _reload_timer > 0.0:
		return
	var w: Dictionary = GameState.get_active_weapon()
	if w.is_empty():
		return
	var w_def: Dictionary = GameData.get_weapon_def(String(w.get("id", "llave_maza")))
	var clip: int = int(w_def.get("clip", 0))
	if clip <= 0:
		return
	if _ensure_ammo_entry(w) >= clip:
		return
	_reload_timer = float(w_def.get("reload", 1.2))
	sfx_requested.emit("reload")
	_emit_ammo_status()


func _finish_reload() -> void:
	var w: Dictionary = GameState.get_active_weapon()
	if not w.is_empty():
		var w_def: Dictionary = GameData.get_weapon_def(String(w.get("id", "llave_maza")))
		var clip: int = int(w_def.get("clip", 0))
		_ammo_by_uid[String(w.get("uid", ""))] = clip
	_emit_ammo_status()


func _get_muzzle_world_pos() -> Vector3:
	var holder: Node3D = _avatar_hand if GameState.is_third_person else _vm_holder
	if holder != null:
		var marker: Node3D = holder.find_child("Muzzle", true, false) as Node3D
		if marker == null:
			marker = holder.find_child("EffectPoint", true, false) as Node3D
		if marker != null:
			return marker.global_position
	var cam: Camera3D = _get_active_camera()
	return cam.global_position + (-cam.global_transform.basis.z * 0.7) + Vector3(0.15, -0.1, 0.0)


func _perform_primary_action() -> void:
	if GameState.active_slot_type == "tool":
		_use_active_tool()
	else:
		_use_active_weapon()


func _use_active_tool() -> void:
	var t_id: String = GameState.active_tool_id
	var t_def: Dictionary = GameData.get_tool_def(t_id)
	_fire_cd = float(t_def.get("fire_rate", 0.45))

	if t_id == "escaner_fosforo":
		sfx_requested.emit("scan")
		_recoil = 0.25
		_perform_scan()
		return

	# Si el jugador apunta a una barricada, la herramienta repara las tablas!
	if _current_interact_kind == "barricade" and _current_interact_target != null:
		var bar_idx: int = int(_current_interact_target.get_meta("barricade_index", 0))
		var heal_amt: float = float(t_def.get("barricade_repair", 8.0))
		var gained: float = GameState.repair_barricade(bar_idx, heal_amt)
		if gained > 0.0 and _world != null:
			_world.set_barricade_hp(bar_idx, GameState.barricades[bar_idx] / 100.0)
			_spawn_spark_puff(_get_muzzle_world_pos(), Palette.AMBER_FIRE if t_id == "soplete_alquimico" else Palette.BRASS_BRIGHT)
			sfx_requested.emit("welder" if t_id == "soplete_alquimico" else ("brush" if t_id == "cepillo_bronce" else "wrench"))
			GameState.notification.emit("Barricada %d reforzada (+%.0f%%)." % [bar_idx + 1, gained], "lime")
			_swing_t = 0.85
			return

	# De lo contrario, uso ofensivo de emergencia.
	_swing_t = 1.0
	sfx_requested.emit("welder" if t_id == "soplete_alquimico" else "melee_swing")
	var dmg: float = float(t_def.get("damage", 16.0))
	var rng_dist: float = float(t_def.get("range", 2.9))
	if dmg > 0.0:
		_perform_melee_cleave(dmg, rng_dist, 1.4, Palette.AMBER_FIRE if t_id == "soplete_alquimico" else Palette.BRASS_BRIGHT)


func _perform_scan() -> void:
	var ray: Dictionary = _get_aim_ray()
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(
		ray["origin"] as Vector3,
		(ray["origin"] as Vector3) + (ray["dir"] as Vector3) * 18.0
	)
	q.collide_with_areas = true
	q.collide_with_bodies = true
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	if not hit.is_empty():
		var col: Object = hit.get("collider", null)
		if col is ZombieEnemy:
			scan_reported.emit((col as ZombieEnemy).get_scan_info())
			return
		elif col is Node:
			var n: Node = col as Node
			if n.get_parent() is ClientNPC:
				scan_reported.emit((n.get_parent() as ClientNPC).get_scan_info())
				return
			elif n.is_in_group("interactable"):
				scan_reported.emit("Estación: %s" % String(n.get_meta("label", "Objeto")))
				return
	var active_w: Dictionary = GameState.get_active_weapon()
	if not active_w.is_empty():
		var odds: Dictionary = GameData.calc_overclock_odds(int(active_w.get("overclock", 0)), GameState.pity_bonus, 0.5)
		scan_reported.emit("Arma lista: %s · Dur %.0f/%.0f · Overclock Subir %.0f%% / Fallo %.0f%%" % [
			active_w["name"], active_w["durability"], active_w["max_durability"],
			float(odds["upgrade_pct"]), float(odds["fail_pct"])
		])


func _use_active_weapon() -> void:
	var w: Dictionary = GameState.get_active_weapon()
	if w.is_empty():
		return
	var uid: String = String(w.get("uid", ""))
	var dur: float = float(w.get("durability", 0.0))
	if dur <= 0.0:
		_fire_cd = 0.35
		sfx_requested.emit("ui_click")
		GameState.notification.emit("¡%s está atascada! Repárala en el yunque." % w["name"], "crimson")
		return

	# Las falsificaciones pueden encasquillarse/fallar en pleno combate nocturno.
	if GameState.check_weapon_jam_on_fire(uid):
		_fire_cd = 0.55
		_recoil = 0.45
		crosshair_kick.emit(10.0)
		sfx_requested.emit("weapon_jam")
		_spawn_spark_puff(_get_muzzle_world_pos(), Palette.CRIMSON_ALERT)
		return

	var w_id: String = String(w.get("id", "llave_maza"))
	var w_def: Dictionary = GameData.get_weapon_def(w_id)
	var kind: String = String(w_def.get("kind", "melee"))
	var dmg: float = GameData.calc_effective_damage(w)
	var fire_rate: float = float(w_def.get("fire_rate", 0.5))
	var rng_dist: float = float(w_def.get("range", 40.0))
	var wear: float = float(w_def.get("wear_per_use", 1.5))

	if kind == "melee":
		_fire_cd = fire_rate
		_swing_t = 1.0
		crosshair_kick.emit(8.0)
		sfx_requested.emit("melee_swing")
		var hit_any: bool = _perform_melee_cleave(dmg, rng_dist, maxf(1.6, float(w_def.get("aoe_radius", 1.6))), Palette.BRASS_BRIGHT)
		if hit_any:
			sfx_requested.emit("melee_hit")
		GameState.damage_weapon(uid, wear * (1.0 if hit_any else 0.45))
		return

	# Ranged weapons
	var clip: int = int(w_def.get("clip", 0))
	if clip > 0:
		var cur_ammo: int = _ensure_ammo_entry(w)
		if cur_ammo <= 0:
			_start_reload()
			return
		_ammo_by_uid[uid] = cur_ammo - 1
		_emit_ammo_status()

	_fire_cd = fire_rate
	_recoil = 1.0 if w_id == "canon_fosforo" or w_id == "escopeta_metralla" else 0.62
	crosshair_kick.emit(14.0 if w_id == "canon_fosforo" or w_id == "escopeta_metralla" else 7.0)

	match w_id:
		"pistola_remaches": sfx_requested.emit("rivet_shot")
		"escopeta_metralla": sfx_requested.emit("shotgun")
		"ballesta_runica": sfx_requested.emit("crossbow")
		"canon_fosforo": sfx_requested.emit("plasma_cannon")
		_: sfx_requested.emit("rivet_shot")

	var muzzle: Vector3 = _get_muzzle_world_pos()
	var pellets: int = int(w_def.get("pellets", 1))
	var piercing: bool = bool(w_def.get("piercing", false))
	var aoe_radius: float = float(w_def.get("aoe_radius", 0.0))
	var tracer_col: Color = Palette.CYAN_RUNE if w_id == "ballesta_runica" else (Palette.ACID_LIME if w_id == "canon_fosforo" else Palette.GOLD_SPARK)

	_spawn_spark_puff(muzzle, tracer_col)

	var ray: Dictionary = _get_aim_ray()
	var base_origin: Vector3 = ray["origin"] as Vector3
	var base_dir: Vector3 = ray["dir"] as Vector3

	for _p: int in range(pellets):
		var spread: float = 0.068 if pellets > 1 else 0.0
		var dir: Vector3 = (base_dir + Vector3(
			randf_range(-spread, spread),
			randf_range(-spread, spread),
			randf_range(-spread, spread)
		)).normalized()
		if piercing:
			_fire_piercing_ray(base_origin, dir, rng_dist, dmg, muzzle, tracer_col)
		else:
			_fire_standard_ray(base_origin, dir, rng_dist, dmg, aoe_radius, muzzle, tracer_col)

	# Desgaste real por disparo (¡incluye armas propias, rentadas y en venta!).
	GameState.damage_weapon(uid, wear)
	if clip > 0 and int(_ammo_by_uid.get(uid, 0)) <= 0:
		_start_reload()


func _fire_standard_ray(origin: Vector3, dir: Vector3, max_dist: float, dmg: float, aoe_radius: float, muzzle: Vector3, color: Color) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var end_pos: Vector3 = origin + dir * max_dist
	var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(origin, end_pos, 1 | 4)
	q.exclude = [get_rid()]
	var hit: Dictionary = space.intersect_ray(q)
	var impact_pos: Vector3 = end_pos

	if not hit.is_empty():
		impact_pos = hit["position"] as Vector3
		var col: Object = hit.get("collider", null)
		if aoe_radius > 0.1:
			_trigger_aoe_blast(impact_pos, aoe_radius, dmg, color)
		elif col is ZombieEnemy:
			var z: ZombieEnemy = col as ZombieEnemy
			var is_ws: bool = z.is_hit_weakspot(impact_pos)
			z.apply_damage(dmg, dir, is_ws)
			sfx_requested.emit("zombie_hit")
			_spawn_spark_puff(impact_pos, Palette.ACID_LIME if is_ws else color)
		else:
			_spawn_spark_puff(impact_pos, Palette.BRASS_BRIGHT)

	_spawn_tracer(muzzle, impact_pos, color)


func _fire_piercing_ray(origin: Vector3, dir: Vector3, max_dist: float, dmg: float, muzzle: Vector3, color: Color) -> void:
	var space: PhysicsDirectSpaceState3D = get_world_3d().direct_space_state
	var exclude_rids: Array[RID] = [get_rid()]
	var cur_origin: Vector3 = origin
	var end_pos: Vector3 = origin + dir * max_dist
	var final_point: Vector3 = end_pos

	for _step: int in range(6):
		var q: PhysicsRayQueryParameters3D = PhysicsRayQueryParameters3D.create(cur_origin, end_pos, 1 | 4)
		q.exclude = exclude_rids
		var hit: Dictionary = space.intersect_ray(q)
		if hit.is_empty():
			break
		var pos: Vector3 = hit["position"] as Vector3
		final_point = pos
		var col: Object = hit.get("collider", null)
		if col is ZombieEnemy:
			var z: ZombieEnemy = col as ZombieEnemy
			z.apply_damage(dmg, dir, z.is_hit_weakspot(pos))
			sfx_requested.emit("zombie_hit")
			_spawn_spark_puff(pos, color)
			exclude_rids.append(z.get_rid())
			cur_origin = pos + dir * 0.18
		else:
			_spawn_spark_puff(pos, color)
			break

	_spawn_tracer(muzzle, final_point, color)


func _trigger_aoe_blast(center: Vector3, radius: float, dmg: float, color: Color) -> void:
	var blast: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = radius * 0.45
	sph.height = radius * 0.90
	sph.radial_segments = 14
	sph.rings = 8
	blast.mesh = sph
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	blast.material_override = mat
	blast.global_position = center
	_fx_parent.add_child(blast)
	_transient_fx.append({"node": blast, "mat": mat, "age": 0.0, "max_age": 0.34, "kind": "blast"})

	if _horde_parent != null:
		for child: Node in _horde_parent.get_children():
			if child is ZombieEnemy:
				var z: ZombieEnemy = child as ZombieEnemy
				var dist: float = z.global_position.distance_to(center)
				if dist <= radius + 0.8:
					var falloff: float = clampf(1.0 - (dist / (radius + 1.0)) * 0.45, 0.55, 1.0)
					var push_dir: Vector3 = (z.global_position - center).normalized()
					z.apply_damage(dmg * falloff, push_dir, false)


func _perform_melee_cleave(dmg: float, rng_dist: float, arc_width: float, spark_col: Color) -> bool:
	var hit_any: bool = false
	var forward: Vector3 = -global_transform.basis.z
	forward.y = 0.0
	forward = forward.normalized()
	if _horde_parent != null:
		for child: Node in _horde_parent.get_children():
			if child is ZombieEnemy:
				var z: ZombieEnemy = child as ZombieEnemy
				var to_z: Vector3 = z.global_position - global_position
				to_z.y = 0.0
				var dist: float = to_z.length()
				if dist <= rng_dist + arc_width * 0.45:
					var dot_val: float = forward.dot(to_z.normalized()) if dist > 0.05 else 1.0
					if dot_val >= 0.25 or dist < 1.8:
						z.apply_damage(dmg, forward, false)
						_spawn_spark_puff(z.global_position + Vector3(0.0, 1.2, 0.0), spark_col)
						hit_any = true
	return hit_any


func _spawn_tracer(from_pos: Vector3, to_pos: Vector3, color: Color) -> void:
	var dist: float = from_pos.distance_to(to_pos)
	if dist < 0.2:
		return
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var box: BoxMesh = BoxMesh.new()
	box.size = Vector3(0.045, 0.045, minf(dist, 42.0))
	mesh_inst.mesh = box
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mesh_inst.material_override = mat
	_fx_parent.add_child(mesh_inst)
	var mid: Vector3 = (from_pos + to_pos) * 0.5
	mesh_inst.global_position = mid
	mesh_inst.look_at(to_pos, Vector3.UP)
	_transient_fx.append({"node": mesh_inst, "mat": mat, "age": 0.0, "max_age": 0.09, "kind": "tracer"})


func _spawn_spark_puff(pos: Vector3, color: Color) -> void:
	var m: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.14
	sph.height = 0.28
	sph.radial_segments = 8
	sph.rings = 4
	m.mesh = sph
	var mat: StandardMaterial3D = StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = color
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.material_override = mat
	_fx_parent.add_child(m)
	m.global_position = pos
	_transient_fx.append({"node": m, "mat": mat, "age": 0.0, "max_age": 0.16, "kind": "spark"})


func _update_transient_fx(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for fx: Dictionary in _transient_fx:
		var node: Node3D = fx["node"] as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var age: float = float(fx["age"]) + delta
		var max_age: float = float(fx["max_age"])
		if age >= max_age:
			node.queue_free()
			continue
		var t: float = age / max_age
		var mat: StandardMaterial3D = fx["mat"] as StandardMaterial3D
		if mat != null:
			mat.albedo_color.a = 1.0 - t
		var kind: String = String(fx.get("kind", "spark"))
		if kind == "spark":
			node.scale = Vector3.ONE * lerpf(0.8, 2.4, t)
		elif kind == "blast":
			node.scale = Vector3.ONE * lerpf(0.6, 2.3, t)
		fx["age"] = age
		keep.append(fx)
	_transient_fx = keep
