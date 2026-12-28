class_name ZombieEnemy
extends CharacterBody3D
## Enemigo zombi bioluminiscente con 5 arquetipos, ataque a barricadas,
## proyectiles de escupidor, barra de vida 3D y drop de piezas al morir.

signal died(zombie: ZombieEnemy, zombie_id: String, world_pos: Vector3, gold_reward: int, drop_type: String)
signal hit_barricade(barricade_index: int, damage: float)
signal hit_player(damage: float)
signal spawn_spit(origin: Vector3, target_pos: Vector3, damage: float)
signal damaged_feedback(amount: float, is_weakspot: bool, world_pos: Vector3)

var zombie_id: String = "caminante"
var display_name: String = "Caminante de Ceniza"
var max_hp: float = 65.0
var hp: float = 65.0
var move_speed: float = 2.1
var attack_damage: float = 10.0
var barricade_damage: float = 8.0
var attack_range: float = 1.9
var attack_cooldown: float = 1.25
var gold_reward: int = 10
var is_boss: bool = false
var is_ranged: bool = false

var _model: Node3D = null
var _head: Node3D = null
var _left_arm: Node3D = null
var _right_arm: Node3D = null
var _left_leg: Node3D = null
var _right_leg: Node3D = null
var _weakspot: Node3D = null
var _hp_bar_bg: MeshInstance3D = null
var _hp_bar_fill: MeshInstance3D = null
var _hp_bar_root: Node3D = null

var _world: WorkshopBuilder = null
var _player: Node3D = null
var _anim_t: float = 0.0
var _atk_timer: float = 0.4
var _lunge_t: float = 0.0
var _flash_t: float = 0.0
var _knockback_vel: Vector3 = Vector3.ZERO
var _dead: bool = false
var _base_scale: Vector3 = Vector3.ONE
var _target_gate_index: int = 1
var _radius: float = 0.45
var _height: float = 1.85


func setup(z_id: String, day: int, world: WorkshopBuilder, player: Node3D, gate_idx: int) -> void:
	zombie_id = z_id if GameData.ZOMBIES.has(z_id) else "caminante"
	_world = world
	_player = player
	_target_gate_index = clampi(gate_idx, 0, 2)

	var z_def: Dictionary = GameData.get_zombie_def(zombie_id)
	display_name = String(z_def.get("name", zombie_id))
	var hp_scale: float = 1.0 + maxf(0.0, float(day - 1)) * 0.14
	max_hp = float(z_def.get("hp", 65.0)) * hp_scale
	hp = max_hp
	move_speed = float(z_def.get("speed", 2.1)) * (1.0 + minf(0.28, float(day - 1) * 0.03))
	attack_damage = float(z_def.get("damage", 10.0))
	barricade_damage = float(z_def.get("barricade_damage", 8.0))
	attack_range = float(z_def.get("attack_range", 1.9))
	attack_cooldown = float(z_def.get("attack_cooldown", 1.25))
	gold_reward = int(z_def.get("gold_reward", 10))
	is_boss = bool(z_def.get("is_boss", false))
	is_ranged = bool(z_def.get("ranged", false))

	match zombie_id:
		"corredor":
			_radius = 0.42
			_height = 1.65
		"bruto":
			_radius = 0.68
			_height = 2.25
		"escupidor":
			_radius = 0.48
			_height = 1.85
		"asediador":
			_radius = 0.95
			_height = 3.10
		_:
			_radius = 0.46
			_height = 1.85


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	add_to_group("zombie")
	set_meta("zombie_id", zombie_id)

	var col_shape: CollisionShape3D = CollisionShape3D.new()
	var cap: CapsuleShape3D = CapsuleShape3D.new()
	cap.radius = _radius
	cap.height = maxf(_height - _radius * 2.0, 0.4)
	col_shape.shape = cap
	col_shape.position = Vector3(0.0, _height * 0.5, 0.0)
	add_child(col_shape)

	_model = ModelFactory.create_zombie_mesh(zombie_id)
	add_child(_model)
	_base_scale = _model.scale

	_head = _model.get_node_or_null("Head") as Node3D
	_left_arm = _model.get_node_or_null("LeftArm") as Node3D
	_right_arm = _model.get_node_or_null("RightArm") as Node3D
	_left_leg = _model.get_node_or_null("LeftLeg") as Node3D
	_right_leg = _model.get_node_or_null("RightLeg") as Node3D
	_weakspot = _model.get_node_or_null("WeakSpot") as Node3D

	_build_hp_bar()
	_anim_t = randf() * TAU


func _build_hp_bar() -> void:
	_hp_bar_root = Node3D.new()
	_hp_bar_root.position = Vector3(0.0, _height + (0.65 if is_boss else 0.35), 0.0)
	add_child(_hp_bar_root)

	var bar_w: float = 1.45 if is_boss else 0.82
	var bar_h: float = 0.14 if is_boss else 0.09

	var bg_mesh: QuadMesh = QuadMesh.new()
	bg_mesh.size = Vector2(bar_w + 0.06, bar_h + 0.05)
	_hp_bar_bg = MeshInstance3D.new()
	_hp_bar_bg.mesh = bg_mesh
	var bg_mat: StandardMaterial3D = StandardMaterial3D.new()
	bg_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	bg_mat.albedo_color = Palette.INK
	bg_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_hp_bar_bg.material_override = bg_mat
	_hp_bar_root.add_child(_hp_bar_bg)

	var fill_mesh: QuadMesh = QuadMesh.new()
	fill_mesh.size = Vector2(bar_w, bar_h)
	_hp_bar_fill = MeshInstance3D.new()
	_hp_bar_fill.mesh = fill_mesh
	var fill_mat: StandardMaterial3D = StandardMaterial3D.new()
	fill_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	fill_mat.albedo_color = Palette.CRIMSON_ALERT if is_boss else Palette.ACID_LIME
	fill_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	fill_mat.no_depth_test = false
	_hp_bar_fill.material_override = fill_mat
	_hp_bar_fill.position = Vector3(0.0, 0.0, 0.02)
	_hp_bar_root.add_child(_hp_bar_fill)
	_hp_bar_root.visible = is_boss


func get_weakspot_world_pos() -> Vector3:
	if _weakspot != null and is_instance_valid(_weakspot):
		return _weakspot.global_position
	return global_position + Vector3(0.0, _height * 0.72, 0.0)


func is_hit_weakspot(hit_world_pos: Vector3) -> bool:
	var ws_pos: Vector3 = get_weakspot_world_pos()
	var threshold: float = 0.65 if is_boss else 0.36
	return hit_world_pos.distance_to(ws_pos) <= threshold


func get_scan_info() -> String:
	var tag: String = "JEFE" if is_boss else "HORDA"
	return "[%s] %s · HP %.0f/%.0f · Vel %.1f · Punto débil: 1.6x daño" % [
		tag, display_name, hp, max_hp, move_speed
	]


func apply_damage(amount: float, hit_dir: Vector3 = Vector3.ZERO, is_weakspot: bool = false) -> void:
	if _dead:
		return
	var final_dmg: float = amount * (1.6 if is_weakspot else 1.0)
	hp = maxf(0.0, hp - final_dmg)
	_flash_t = 0.14
	if _hp_bar_root != null:
		_hp_bar_root.visible = true
	_update_hp_bar()

	var kb_mult: float = 0.25 if is_boss else (0.45 if zombie_id == "bruto" else 1.0)
	var flat_dir: Vector3 = Vector3(hit_dir.x, 0.0, hit_dir.z)
	if flat_dir.length_squared() > 0.001:
		_knockback_vel += flat_dir.normalized() * (5.2 * kb_mult)

	damaged_feedback.emit(final_dmg, is_weakspot, global_position + Vector3(0.0, _height * 0.75, 0.0))

	if hp <= 0.0:
		_die()


func _update_hp_bar() -> void:
	if _hp_bar_fill == null:
		return
	var ratio: float = clampf(hp / maxf(max_hp, 1.0), 0.0, 1.0)
	_hp_bar_fill.scale.x = maxf(0.001, ratio)
	var mat: StandardMaterial3D = _hp_bar_fill.material_override as StandardMaterial3D
	if mat != null:
		if is_boss:
			mat.albedo_color = Palette.CRIMSON_ALERT.lerp(Palette.AMBER_FIRE, 0.35 * (1.0 - ratio))
		else:
			mat.albedo_color = Palette.ACID_LIME if ratio > 0.45 else Palette.CRIMSON_ALERT


func _die() -> void:
	if _dead:
		return
	_dead = true
	set_physics_process(false)
	collision_layer = 0
	var drop_type: String = GameData.roll_zombie_drop(zombie_id)
	died.emit(self, zombie_id, global_position + Vector3(0.0, 0.7, 0.0), gold_reward, drop_type)
	queue_free()


func _physics_process(delta: float) -> void:
	if _dead or GameState.phase == "gameover":
		return

	_anim_t += delta * (move_speed * 2.5 + 1.4)
	_atk_timer = maxf(0.0, _atk_timer - delta)
	_lunge_t = maxf(0.0, _lunge_t - delta)
	_flash_t = maxf(0.0, _flash_t - delta)

	# Decaimiento de retroceso
	_knockback_vel = _knockback_vel.move_toward(Vector3.ZERO, delta * 18.0)

	# Destino inteligente: barricada intacta primero, luego jugador.
	var target_pos: Vector3 = _player.global_position if (_player != null and is_instance_valid(_player)) else Vector3(0.0, 0.0, -1.2)
	var target_is_barricade: bool = false
	var chosen_gate: int = _target_gate_index

	if _world != null and global_position.z < -11.7:
		# Si el jugador salió a la calle muy cerca, perseguirlo directo.
		var dist_player: float = global_position.distance_to(target_pos)
		var gate_intact: bool = (chosen_gate >= 0 and chosen_gate < GameState.barricades.size() and GameState.barricades[chosen_gate] > 0.0)
		if gate_intact and not (target_pos.z < -11.6 and dist_player < 5.5):
			var gate_node: Node3D = _world.barricade_nodes[chosen_gate] if chosen_gate < _world.barricade_nodes.size() else null
			if gate_node != null:
				target_pos = Vector3(gate_node.global_position.x, 0.0, gate_node.global_position.z - 0.65)
				target_is_barricade = true
		elif not gate_intact:
			# Pasa por el hueco de la barricada rota antes de entrar al taller.
			if _world.barricade_nodes.size() > chosen_gate:
				var gate_x: float = _world.barricade_nodes[chosen_gate].global_position.x
				if global_position.z < -12.6:
					target_pos = Vector3(gate_x, 0.0, -10.8)
	elif _player != null and is_instance_valid(_player):
		# Dentro del patio/taller: si está detrás del mostrador y bloqueado por pared, entrar por puerta lateral.
		if global_position.z < -4.6 and target_pos.z > -4.0 and absf(global_position.x) < 3.1:
			var door_x: float = -4.6 if global_position.x <= 0.0 else 4.6
			target_pos = Vector3(door_x, 0.0, -3.5)

	var to_target: Vector3 = target_pos - global_position
	to_target.y = 0.0
	var dist: float = to_target.length()
	var stop_dist: float = attack_range if (not target_is_barricade or is_ranged) else maxf(1.25, _radius + 0.85)

	if dist > 0.05:
		var desired_dir: Vector3 = to_target / dist
		var target_yaw: float = atan2(-desired_dir.x, -desired_dir.z)
		rotation.y = lerp_angle(rotation.y, target_yaw, clampf(delta * 7.5, 0.0, 1.0))

	if dist > stop_dist:
		var dir: Vector3 = to_target / maxf(dist, 0.001)
		velocity.x = dir.x * move_speed + _knockback_vel.x
		velocity.z = dir.z * move_speed + _knockback_vel.z
	else:
		velocity.x = _knockback_vel.x
		velocity.z = _knockback_vel.z
		if _atk_timer <= 0.0:
			_atk_timer = attack_cooldown
			_lunge_t = 0.28
			if is_ranged and _player != null and is_instance_valid(_player):
				var origin: Vector3 = global_position + Vector3(0.0, 1.4, 0.0)
				var aim_pos: Vector3 = _player.global_position + Vector3(0.0, 1.1, 0.0)
				if target_is_barricade:
					aim_pos = target_pos + Vector3(0.0, 1.2, 0.5)
					hit_barricade.emit(chosen_gate, barricade_damage)
				spawn_spit.emit(origin, aim_pos, attack_damage)
			elif target_is_barricade:
				hit_barricade.emit(chosen_gate, barricade_damage)
			else:
				hit_player.emit(attack_damage)

	# Gravedad y movimiento
	if not is_on_floor():
		velocity.y -= 18.0 * delta
	else:
		velocity.y = 0.0
	move_and_slide()
	if global_position.y < 0.0:
		global_position.y = 0.0

	_animate_body(dist > stop_dist)


func _animate_body(is_walking: bool) -> void:
	if _model == null:
		return
	var swing: float = sin(_anim_t) * (0.48 if is_walking else 0.08)
	var lunge_pitch: float = -0.65 * (_lunge_t / 0.28) if _lunge_t > 0.0 else 0.0

	if _left_leg != null:
		_left_leg.rotation.x = swing
	if _right_leg != null:
		_right_leg.rotation.x = -swing
	if _left_arm != null:
		_left_arm.rotation.x = -0.75 + lunge_pitch - swing * 0.25
	if _right_arm != null:
		_right_arm.rotation.x = -0.75 + lunge_pitch + swing * 0.25
	if _head != null:
		_head.rotation.z = sin(_anim_t * 0.5) * 0.08

	_model.rotation.z = sin(_anim_t * 0.5) * (0.06 if is_walking else 0.02)
	if _flash_t > 0.0:
		var boost: float = 1.0 + (_flash_t / 0.14) * 0.14
		_model.scale = Vector3(_base_scale.x * boost, _base_scale.y * 0.92, _base_scale.z * boost)
	else:
		_model.scale = _base_scale

	if _hp_bar_root != null and _hp_bar_root.visible:
		_hp_bar_root.rotation.y = -rotation.y
