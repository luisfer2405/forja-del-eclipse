class_name HordeManager
extends Node3D
## Gestiona oleadas nocturnas escalonadas, proyectiles de escupidores,
## explosiones cómicas de muerte y recolección de piezas de zombi.

signal wave_started(total_count: int, day: int)
signal wave_progress(alive_plus_pending: int, total_count: int)
signal boss_updated(active: bool, boss_name: String, hp: float, max_hp: float)
signal wave_cleared()
signal sfx_requested(sound_name: String)
signal damage_feedback(amount: float, is_weakspot: bool, world_pos: Vector3)
signal player_hit(damage: float)

var _world: WorkshopBuilder = null
var _player: Node3D = null
var _spawn_queue: Array[String] = []
var _active_zombies: Array[ZombieEnemy] = []
var _pickups: Array[PartPickup] = []
var _spit_projectiles: Array[Dictionary] = []
var _fx_bursts: Array[Dictionary] = []

var _total_in_wave: int = 0
var _spawn_timer: float = 0.0
var _spawn_interval: float = 1.25
var _wave_active: bool = false
var _active_boss: ZombieEnemy = null
var _current_day: int = 1


func bind_refs(world: WorkshopBuilder, player: Node3D) -> void:
	_world = world
	_player = player


func start_wave(day: int) -> void:
	clear_wave_entities()
	_current_day = maxi(1, day)
	_spawn_queue.clear()

	var comp: Array[Dictionary] = GameData.get_level_wave_composition(GameState.current_level, GameState.level_day)
	var non_boss: Array[String] = []
	var bosses: Array[String] = []
	for entry: Dictionary in comp:
		var z_id: String = String(entry.get("id", "caminante"))
		var count: int = int(entry.get("count", 1))
		for _i: int in range(count):
			if z_id == "asediador":
				bosses.append(z_id)
			else:
				non_boss.append(z_id)
	non_boss.shuffle()
	_spawn_queue.append_array(non_boss)
	_spawn_queue.append_array(bosses)

	_total_in_wave = _spawn_queue.size()
	_spawn_interval = maxf(0.50, 1.32 - float(GameState.current_level - 1) * 0.12 - float(GameState.level_day - 1) * 0.08)
	_spawn_timer = 0.45
	_wave_active = true
	_active_boss = null
	wave_started.emit(_total_in_wave, _current_day)
	wave_progress.emit(_total_in_wave, _total_in_wave)
	boss_updated.emit(false, "", 0.0, 1.0)


func clear_wave_entities() -> void:
	for z: ZombieEnemy in _active_zombies:
		if is_instance_valid(z):
			z.queue_free()
	_active_zombies.clear()
	_active_boss = null
	for p: Dictionary in _spit_projectiles:
		var node: Node3D = p.get("node", null) as Node3D
		if node != null and is_instance_valid(node):
			node.queue_free()
	_spit_projectiles.clear()
	_spawn_queue.clear()
	_wave_active = false
	boss_updated.emit(false, "", 0.0, 1.0)


func clear_all() -> void:
	clear_wave_entities()
	for pk: PartPickup in _pickups:
		if is_instance_valid(pk):
			pk.queue_free()
	_pickups.clear()
	for fx: Dictionary in _fx_bursts:
		var n: Node3D = fx.get("node", null) as Node3D
		if n != null and is_instance_valid(n):
			n.queue_free()
	_fx_bursts.clear()


func auto_collect_all_pickups() -> int:
	var collected_count: int = 0
	var copy: Array[PartPickup] = _pickups.duplicate()
	for pk: PartPickup in copy:
		if pk != null and is_instance_valid(pk):
			collected_count += pk.amount
			pk.force_collect()
	_pickups.clear()
	return collected_count


func get_alive_count() -> int:
	var count: int = 0
	for z: ZombieEnemy in _active_zombies:
		if is_instance_valid(z):
			count += 1
	return count + _spawn_queue.size()


func get_active_zombies() -> Array[ZombieEnemy]:
	var alive: Array[ZombieEnemy] = []
	for z: ZombieEnemy in _active_zombies:
		if is_instance_valid(z):
			alive.append(z)
	return alive


func _process(delta: float) -> void:
	_update_spit_projectiles(delta)
	_update_fx_bursts(delta)

	if not _wave_active or GameState.phase != "night":
		return

	if not _spawn_queue.is_empty():
		_spawn_timer -= delta
		if _spawn_timer <= 0.0:
			_spawn_next_zombie()
			_spawn_timer = _spawn_interval

	if _active_boss != null and is_instance_valid(_active_boss):
		boss_updated.emit(true, _active_boss.display_name, _active_boss.hp, _active_boss.max_hp)
	else:
		_active_boss = null
		boss_updated.emit(false, "", 0.0, 1.0)


func _spawn_next_zombie() -> void:
	if _spawn_queue.is_empty():
		return
	var z_id: String = _spawn_queue.pop_front()
	var lane_idx: int = randi_range(0, 2)
	var spawn_pos: Vector3 = Vector3(float(lane_idx - 1) * 6.0, 0.0, -25.8)
	if z_id == "asediador" and _world != null:
		lane_idx = 1
		spawn_pos = _world.boss_spawn
	elif _world != null and not _world.zombie_spawns.is_empty():
		lane_idx = randi_range(0, _world.zombie_spawns.size() - 1)
		spawn_pos = _world.zombie_spawns[lane_idx]
		spawn_pos.x += randf_range(-1.4, 1.4)
		spawn_pos.z += randf_range(-1.2, 0.8)

	var z: ZombieEnemy = ZombieEnemy.new()
	z.setup(z_id, _current_day, _world, _player, lane_idx)
	if z.is_boss:
		var lv_def: Dictionary = GameData.get_level_def(GameState.current_level)
		var b_mult: float = float(lv_def.get("boss_hp_mult", 1.0))
		z.max_hp *= b_mult
		z.hp = z.max_hp
	z.position = spawn_pos
	z.died.connect(_on_zombie_died)
	z.hit_barricade.connect(_on_zombie_hit_barricade)
	z.hit_player.connect(_on_zombie_hit_player)
	z.spawn_spit.connect(_on_spawn_spit)
	z.damaged_feedback.connect(_on_zombie_damaged_feedback)
	add_child(z)
	_active_zombies.append(z)

	if z.is_boss:
		_active_boss = z
		sfx_requested.emit("eclipse_horn")
		spawn_death_burst(spawn_pos + Vector3(0.0, 1.6, 0.0), Palette.MAGENTA_BILE, 2.2)
		boss_updated.emit(true, z.display_name, z.hp, z.max_hp)


func _on_zombie_died(zombie: ZombieEnemy, zombie_id: String, world_pos: Vector3, gold_reward: int, drop_type: String) -> void:
	_active_zombies.erase(zombie)
	if zombie == _active_boss:
		_active_boss = null
		boss_updated.emit(false, "", 0.0, 1.0)

	GameState.register_zombie_kill(zombie_id, gold_reward)
	sfx_requested.emit("zombie_die")
	spawn_death_burst(world_pos, Palette.ACID_LIME if zombie_id != "asediador" else Palette.MAGENTA_BILE, 1.8 if zombie_id == "asediador" else 1.0)

	# Jefe suelta múltiples piezas valiosas.
	var drop_count: int = 3 if zombie_id == "asediador" else 1
	for i: int in range(drop_count):
		var p_type: String = drop_type if i == 0 else GameData.roll_zombie_drop(zombie_id)
		var pk: PartPickup = PartPickup.new()
		pk.setup(p_type, 2 if zombie_id == "asediador" else 1, _player)
		pk.position = world_pos + Vector3(randf_range(-0.35, 0.35), 0.1, randf_range(-0.35, 0.35))
		pk.collected.connect(_on_pickup_collected)
		add_child(pk)
		_pickups.append(pk)

	var left: int = get_alive_count()
	wave_progress.emit(left, _total_in_wave)
	if left <= 0 and _wave_active:
		_wave_active = false
		wave_cleared.emit()


func _on_pickup_collected(_part_type: String, _amount: int) -> void:
	sfx_requested.emit("pickup")
	var valid: Array[PartPickup] = []
	for pk: PartPickup in _pickups:
		if is_instance_valid(pk):
			valid.append(pk)
	_pickups = valid


func _on_zombie_hit_barricade(barricade_index: int, damage: float) -> void:
	var new_hp: float = GameState.damage_barricade(barricade_index, damage)
	if _world != null:
		_world.set_barricade_hp(barricade_index, new_hp / 100.0)
	sfx_requested.emit("barricade_hit")


func _on_zombie_hit_player(damage: float) -> void:
	GameState.damage_player(damage)
	player_hit.emit(damage)
	sfx_requested.emit("player_hurt")


func _on_zombie_damaged_feedback(amount: float, is_weakspot: bool, world_pos: Vector3) -> void:
	damage_feedback.emit(amount, is_weakspot, world_pos)


func _on_spawn_spit(origin: Vector3, target_pos: Vector3, damage: float) -> void:
	var mesh_inst: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.20
	sph.height = 0.40
	sph.radial_segments = 10
	sph.rings = 6
	mesh_inst.mesh = sph
	mesh_inst.material_override = MaterialFactory.make_glow(Palette.ACID_LIME, 2.8, 0.015)
	mesh_inst.position = origin
	add_child(mesh_inst)

	var dir: Vector3 = (target_pos - origin).normalized()
	_spit_projectiles.append({
		"node": mesh_inst,
		"vel": dir * 11.5,
		"damage": damage,
		"life": 3.0,
	})


func _update_spit_projectiles(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for proj: Dictionary in _spit_projectiles:
		var node: Node3D = proj["node"] as Node3D
		if node == null or not is_instance_valid(node):
			continue
		var life: float = float(proj["life"]) - delta
		var vel: Vector3 = proj["vel"] as Vector3
		node.global_position += vel * delta
		var hit: bool = false
		if _player != null and is_instance_valid(_player):
			var player_center: Vector3 = _player.global_position + Vector3(0.0, 1.0, 0.0)
			if node.global_position.distance_to(player_center) <= 0.95:
				_on_zombie_hit_player(float(proj["damage"]))
				spawn_death_burst(node.global_position, Palette.ACID_LIME, 0.55)
				hit = true
		if hit or life <= 0.0 or node.global_position.y < 0.05 or node.global_position.z > 5.0:
			node.queue_free()
		else:
			proj["life"] = life
			keep.append(proj)
	_spit_projectiles = keep


func spawn_death_burst(pos: Vector3, color: Color, scale_mult: float = 1.0) -> void:
	var root: Node3D = Node3D.new()
	root.position = pos
	add_child(root)

	# Esfera central cómica que se expande y desvanece.
	var core: MeshInstance3D = MeshInstance3D.new()
	var sph: SphereMesh = SphereMesh.new()
	sph.radius = 0.42 * scale_mult
	sph.height = 0.84 * scale_mult
	sph.radial_segments = 10
	sph.rings = 6
	core.mesh = sph
	var core_mat: StandardMaterial3D = StandardMaterial3D.new()
	core_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	core_mat.albedo_color = color
	core_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	core.material_override = core_mat
	root.add_child(core)

	var shards: Array[Dictionary] = []
	for i: int in range(6):
		var box_m: BoxMesh = BoxMesh.new()
		box_m.size = Vector3.ONE * 0.16 * scale_mult
		var shard: MeshInstance3D = MeshInstance3D.new()
		shard.mesh = box_m
		shard.material_override = MaterialFactory.make_glow(color.lerp(Palette.BRASS_BRIGHT, float(i % 2) * 0.5), 2.2)
		root.add_child(shard)
		var angle: float = float(i) * TAU / 6.0 + randf() * 0.4
		shards.append({
			"node": shard,
			"vel": Vector3(cos(angle) * 3.8, randf_range(2.2, 4.5), sin(angle) * 3.8) * scale_mult,
		})

	_fx_bursts.append({
		"node": root,
		"core": core,
		"core_mat": core_mat,
		"shards": shards,
		"age": 0.0,
		"max_age": 0.42,
	})


func _update_fx_bursts(delta: float) -> void:
	var keep: Array[Dictionary] = []
	for fx: Dictionary in _fx_bursts:
		var root: Node3D = fx["node"] as Node3D
		if root == null or not is_instance_valid(root):
			continue
		var age: float = float(fx["age"]) + delta
		var max_age: float = float(fx["max_age"])
		if age >= max_age:
			root.queue_free()
			continue
		var t: float = age / max_age
		var core: MeshInstance3D = fx["core"] as MeshInstance3D
		var core_mat: StandardMaterial3D = fx["core_mat"] as StandardMaterial3D
		if core != null:
			core.scale = Vector3.ONE * lerpf(0.7, 2.2, t)
		if core_mat != null:
			core_mat.albedo_color.a = 1.0 - t
		for sh: Dictionary in fx["shards"]:
			var s_node: Node3D = sh["node"] as Node3D
			var s_vel: Vector3 = sh["vel"] as Vector3
			s_vel.y -= 10.0 * delta
			sh["vel"] = s_vel
			if s_node != null:
				s_node.position += s_vel * delta
				s_node.rotation += Vector3(4.0, 5.0, 3.0) * delta
				s_node.scale = Vector3.ONE * maxf(0.05, 1.0 - t)
		fx["age"] = age
		keep.append(fx)
	_fx_bursts = keep
