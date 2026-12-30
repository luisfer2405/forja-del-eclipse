extends Node3D
## Controlador maestro de FORJA DEL ECLIPSE (Fase 2: 5 Distritos, Expedientes & Inspección 3D).
## Conecta World, DayNightDirector, Player, NPCManager, HordeManager, HUD y AudioPool.

@onready var world: WorkshopBuilder = $World
@onready var day_night: DayNightDirector = $DayNightDirector
@onready var player: PlayerController = $Player
@onready var npc_manager: ClientManager = $NPCManager
@onready var horde_manager: HordeManager = $HordeManager
@onready var hud: HudController = $HUD
@onready var audio_pool: Node = $AudioPool

var _audio_players: Array[AudioStreamPlayer] = []
var _audio_cursor: int = 0
var _title_cam: Camera3D = null
var _inspect_cam: Camera3D = null
var _inspect_weapon_root: Node3D = null
var _title_orbit_t: float = 0.0
var _rack_visual_roots: Array[Node3D] = []


func _ready() -> void:
	_setup_audio_pool()
	_setup_cameras()

	day_night.bind_world(world)
	npc_manager.bind_world(world)
	player.bind_refs(world, horde_manager)
	horde_manager.bind_refs(world, player)
	hud.bind_client_manager(npc_manager)

	# Señales de jugador
	player.interact_prompt_changed.connect(hud.set_interact_prompt)
	player.interacted.connect(_on_player_interacted)
	player.sfx_requested.connect(play_sfx)
	player.crosshair_kick.connect(hud.add_crosshair_kick)
	player.ammo_changed.connect(hud.set_ammo_status)
	player.scan_reported.connect(hud.show_scan_readout)

	# Señales de horda
	horde_manager.wave_started.connect(func(total: int, _d: int) -> void:
		hud.update_wave_hud(total, total)
		hud.show_toast("¡La horda del eclipse avanza por la calle!", "lime")
	)
	horde_manager.wave_progress.connect(hud.update_wave_hud)
	horde_manager.boss_updated.connect(hud.update_boss_hud)
	horde_manager.wave_cleared.connect(_on_wave_cleared)
	horde_manager.sfx_requested.connect(play_sfx)
	horde_manager.player_hit.connect(func(_dmg: float) -> void: hud.flash_damage())

	# Señales de HUD
	hud.new_game_requested.connect(_start_new_game)
	hud.continue_requested.connect(_continue_saved_game)
	hud.map_requested.connect(_open_campaign_map)
	hud.level_selected.connect(_start_level)
	hud.start_night_requested.connect(_launch_night)
	hud.next_day_requested.connect(_begin_next_day)
	hud.complete_level_requested.connect(_finish_current_level)
	hud.toggle_camera_requested.connect(player.toggle_camera_mode)
	hud.toggle_mute_requested.connect(func() -> void: GameState.toggle_muted())
	hud.save_requested.connect(_save_now)
	hud.modal_state_changed.connect(player.set_modal_open)
	hud.sfx_requested.connect(play_sfx)
	hud.rack_updated.connect(_refresh_rack_3d_displays)
	hud.client_resolved.connect(npc_manager.resolve_client)
	hud.client_order_updated.connect(npc_manager.update_client_order)
	hud.inspection_opened.connect(_on_inspection_opened)
	hud.inspection_closed.connect(_on_inspection_closed)
	hud.inspection_rotate_delta.connect(_on_inspection_rotate_delta)

	# Señales globales de GameState
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.weapon_changed.connect(_refresh_rack_3d_displays)
	GameState.fine_applied.connect(func(_amt: int, _w: String) -> void: play_sfx("fine_buzzer"))
	GameState.discount_earned.connect(func() -> void: play_sfx("discount_chime"))
	GameState.weapon_jammed.connect(func(_uid: String, _name: String) -> void: play_sfx("weapon_jam"))

	# Estado inicial
	_on_phase_changed(GameState.phase)
	_refresh_barricades_visual()
	_refresh_rack_3d_displays()


func _setup_audio_pool() -> void:
	_audio_players.clear()
	for i: int in range(10):
		var ap: AudioStreamPlayer = AudioStreamPlayer.new()
		ap.name = "SfxChannel_%d" % i
		audio_pool.add_child(ap)
		_audio_players.append(ap)


func _setup_cameras() -> void:
	_title_cam = Camera3D.new()
	_title_cam.name = "TitleCamera"
	_title_cam.fov = 58.0
	add_child(_title_cam)
	_title_cam.position = Vector3(3.8, 3.2, -10.5)
	_title_cam.look_at(Vector3(0.0, 2.0, -3.5), Vector3.UP)

	_inspect_cam = Camera3D.new()
	_inspect_cam.name = "InspectionCamera"
	_inspect_cam.fov = 42.0
	_inspect_cam.near = 0.05
	add_child(_inspect_cam)


func play_sfx(sound_name: String) -> void:
	if GameState.muted or _audio_players.is_empty():
		return
	var stream: AudioStreamWAV = SfxSynth.get_stream(sound_name)
	if stream == null:
		return
	var ap: AudioStreamPlayer = _audio_players[_audio_cursor]
	_audio_cursor = (_audio_cursor + 1) % _audio_players.size()
	ap.stream = stream
	ap.play()


func _process(delta: float) -> void:
	if (GameState.phase == "title" or GameState.phase == "map" or GameState.phase == "level_complete") and _title_cam != null and not _inspect_cam.current:
		_title_orbit_t += delta * 0.22
		_title_cam.position = Vector3(sin(_title_orbit_t) * 5.2, 3.1 + sin(_title_orbit_t * 1.4) * 0.25, -9.8 + cos(_title_orbit_t) * 1.6)
		_title_cam.look_at(Vector3(0.0, 1.9, -2.5), Vector3.UP)

	for r: Node3D in _rack_visual_roots:
		if r != null and is_instance_valid(r):
			r.rotation.y += delta * 0.7


func _unhandled_input(event: InputEvent) -> void:
	if GameState.phase == "title" or GameState.phase == "map" or GameState.phase == "level_complete":
		return

	if event.is_action_pressed("pause"):
		if hud.is_modal_open():
			var act: String = hud.get_active_modal()
			if act != "dawn" and act != "gameover" and act != "level_complete" and act != "map":
				hud.close_modal()
		else:
			hud.open_modal("pause")
		get_viewport().set_input_as_handled()
	elif event.is_action_pressed("start_night"):
		if (GameState.phase == "day" or GameState.phase == "dusk") and not hud.is_modal_open():
			_launch_night()
	elif event.is_action_pressed("inventory"):
		if hud.is_modal_open() and hud.get_active_modal() == "rack":
			hud.close_modal()
		elif not hud.is_modal_open():
			hud.open_modal("rack")


func _open_campaign_map() -> void:
	horde_manager.clear_wave_entities()
	GameState.set_phase("map")
	play_sfx("map_select")


func _start_new_game() -> void:
	_start_level(1)


func _start_level(level_id: int) -> void:
	horde_manager.clear_all()
	if not GameState.start_level(level_id, false):
		hud.show_toast("Este distrito aún está bloqueado.", "crimson")
		return
	if world != null and world.has_method("build_level"):
		world.build_level(level_id)
	day_night.set_level(level_id, true)
	player.reset_spawn()
	player.set_gameplay_active(true)
	npc_manager.spawn_day_clients(GameState.level_day, level_id)
	_refresh_barricades_visual()
	_refresh_rack_3d_displays()
	play_sfx("dawn_bell")
	var lv_def: Dictionary = GameData.get_level_def(level_id)
	hud.show_toast("Nivel %d: %s · Atiende [E] o inicia la noche [N]." % [level_id, String(lv_def.get("name", ""))], "gold")


func _continue_saved_game() -> void:
	if not GameState.load_game():
		hud.show_toast("No se encontró una partida guardada.", "crimson")
		return
	horde_manager.clear_all()
	if world != null and world.has_method("build_level"):
		world.build_level(GameState.current_level)
	day_night.set_level(GameState.current_level, true)
	player.reset_spawn()
	player.set_gameplay_active(true)
	npc_manager.spawn_day_clients(GameState.level_day, GameState.current_level)
	_refresh_barricades_visual()
	_refresh_rack_3d_displays()
	hud.show_toast("Partida cargada · Nivel %d Día %d." % [GameState.current_level, GameState.level_day], "cyan")


func _save_now() -> void:
	if GameState.save_game():
		hud.show_toast("Partida guardada correctamente.", "lime")
	else:
		hud.show_toast("Error al guardar la partida.", "crimson")


func _on_phase_changed(new_phase: String) -> void:
	day_night.set_target_phase(new_phase, new_phase == "title" or new_phase == "map")
	if world != null:
		world.set_alert_beacon(new_phase == "dusk" or new_phase == "night")

	if new_phase == "title" or new_phase == "map" or new_phase == "level_complete":
		player.set_gameplay_active(false)
		if _title_cam != null:
			_title_cam.current = true
	elif new_phase == "day":
		player.set_gameplay_active(true)
	elif new_phase == "gameover":
		player.set_gameplay_active(false)
		horde_manager.clear_wave_entities()


func _launch_night() -> void:
	if GameState.phase == "night":
		return
	hud.close_modal()
	npc_manager.dismiss_all_for_night()
	GameState.set_phase("night")
	play_sfx("eclipse_horn")
	horde_manager.start_wave(GameState.day)


func _on_wave_cleared() -> void:
	var auto_parts: int = horde_manager.auto_collect_all_pickups()
	if auto_parts > 0:
		hud.show_toast("Piezas recogidas al amanecer: +%d" % auto_parts, "cyan")
	play_sfx("dawn_bell")
	GameState.process_dawn_settlement()
	GameState.save_game()
	_refresh_rack_3d_displays()


func _begin_next_day() -> void:
	GameState.begin_next_day()
	npc_manager.spawn_day_clients(GameState.level_day, GameState.current_level)
	_refresh_barricades_visual()
	_refresh_rack_3d_displays()
	GameState.save_game()
	hud.show_toast("Amanece el Día %d. Nuevos expedientes esperan en el mostrador." % GameState.level_day, "gold")


func _finish_current_level() -> void:
	play_sfx("level_clear")
	GameState.complete_current_level()
	GameState.save_game()


func _on_player_interacted(kind: String, target_node: Node) -> void:
	match kind:
		"counter", "client":
			hud.open_modal("counter")
			play_sfx("ui_click")
		"workbench":
			hud.open_modal("workbench")
			play_sfx("ui_click")
		"rack":
			hud.open_modal("rack")
			play_sfx("ui_click")
		"inspection":
			var active_w: Dictionary = GameState.get_active_weapon()
			if not active_w.is_empty():
				hud.open_inspection({"source": "weapon", "uid": String(active_w["uid"]), "weapon": active_w})
				play_sfx("scanner_beep")
			else:
				hud.show_toast("Equipa o trae un arma para inspeccionar.", "amber")
		"barricade":
			var idx: int = int(target_node.get_meta("barricade_index", 0))
			var amt: float = 22.0 if GameState.active_tool_id == "soplete_alquimico" else 12.0
			var gained: float = GameState.repair_barricade(idx, amt)
			if gained > 0.0:
				world.set_barricade_hp(idx, GameState.barricades[idx] / 100.0)
				play_sfx("welder")
				hud.show_toast("Barricada %d reparada (+%.0f%%)." % [idx + 1, gained], "lime")
			else:
				hud.show_toast("Barricada %d ya está al 100%%." % (idx + 1), "cream")


func _on_inspection_opened(context: Dictionary) -> void:
	if world == null or _inspect_cam == null:
		return
	var is_client: bool = (String(context.get("source", "")) == "client")
	var data: Dictionary = context.get("order", {}) if is_client else context.get("weapon", {})
	var w_id: String = String(data.get("weapon_id", data.get("id", "pistola_remaches")))
	var rar: int = int(data.get("rarity", 1))
	var auth: String = String(data.get("authenticity", "original"))
	var tells: Dictionary = data.get("tells", {})

	if world.inspection_mount != null:
		for c: Node in world.inspection_mount.get_children():
			world.inspection_mount.remove_child(c)
			c.queue_free()
		_inspect_weapon_root = Node3D.new()
		_inspect_weapon_root.rotation_degrees = Vector3(6.0, 62.0, 0.0)
		var mesh_w: Node3D = ModelFactory.create_weapon_mesh(w_id, rar, auth, tells)
		mesh_w.scale = Vector3.ONE * 0.96
		_inspect_weapon_root.add_child(mesh_w)
		world.inspection_mount.add_child(_inspect_weapon_root)

	if world.inspection_light != null:
		world.inspection_light.light_energy = 5.2

	_inspect_cam.global_position = world.inspection_camera_pos
	_inspect_cam.look_at(world.inspection_camera_target, Vector3.UP)
	_inspect_cam.current = true
	play_sfx("scanner_beep")


func _on_inspection_rotate_delta(yaw_rad: float) -> void:
	if _inspect_weapon_root != null and is_instance_valid(_inspect_weapon_root):
		_inspect_weapon_root.rotation.y += yaw_rad


func _on_inspection_closed() -> void:
	if world != null and world.inspection_mount != null:
		for c: Node in world.inspection_mount.get_children():
			world.inspection_mount.remove_child(c)
			c.queue_free()
	_inspect_weapon_root = null
	if world != null and world.inspection_light != null:
		world.inspection_light.light_energy = 2.6
	if GameState.phase == "day" or GameState.phase == "dusk" or GameState.phase == "night":
		player.restore_active_camera()


func _refresh_barricades_visual() -> void:
	if world == null:
		return
	for i: int in range(GameState.barricades.size()):
		world.set_barricade_hp(i, GameState.barricades[i] / 100.0)


func _refresh_rack_3d_displays() -> void:
	if world == null:
		return
	_rack_visual_roots.clear()
	for slot: Node3D in world.rack_slots:
		for c: Node in slot.get_children():
			c.queue_free()

	var ordered: Array[Dictionary] = []
	for w: Dictionary in GameState.get_weapons_by_ownership("en_venta"):
		ordered.append(w)
	for w: Dictionary in GameState.get_weapons_by_ownership("consignacion"):
		ordered.append(w)
	for w: Dictionary in GameState.get_weapons_by_ownership("propio"):
		ordered.append(w)
	for w: Dictionary in GameState.get_weapons_by_ownership("rentado"):
		ordered.append(w)

	for i: int in range(mini(world.rack_slots.size(), ordered.size())):
		var w: Dictionary = ordered[i]
		var holder: Node3D = Node3D.new()
		var mesh_w: Node3D = ModelFactory.create_weapon_mesh(
			String(w["id"]),
			int(w["rarity"]),
			String(w.get("authenticity", "original")),
			w.get("tells", {})
		)
		mesh_w.scale = Vector3.ONE * 0.68
		mesh_w.rotation_degrees.y = 90.0
		holder.add_child(mesh_w)
		world.rack_slots[i].add_child(holder)
		_rack_visual_roots.append(holder)
