extends Node3D
## Controlador maestro de FORJA DEL ECLIPSE.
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
var _title_orbit_t: float = 0.0
var _rack_visual_roots: Array[Node3D] = []


func _ready() -> void:
	_setup_audio_pool()
	_setup_title_camera()

	# Enlazar referencias cruzadas entre subsistemas.
	day_night.bind_world(world)
	npc_manager.bind_world(world)
	player.bind_refs(world, horde_manager)
	horde_manager.bind_refs(world, player)
	hud.bind_client_manager(npc_manager)

	# Conectar señales de jugador
	player.interact_prompt_changed.connect(hud.set_interact_prompt)
	player.interacted.connect(_on_player_interacted)
	player.sfx_requested.connect(play_sfx)
	player.crosshair_kick.connect(hud.add_crosshair_kick)
	player.ammo_changed.connect(hud.set_ammo_status)
	player.scan_reported.connect(hud.show_scan_readout)

	# Conectar señales de horda
	horde_manager.wave_started.connect(func(total: int, _d: int) -> void:
		hud.update_wave_hud(total, total)
		hud.show_toast("¡La horda del eclipse avanza por la calle!", "lime")
	)
	horde_manager.wave_progress.connect(hud.update_wave_hud)
	horde_manager.boss_updated.connect(hud.update_boss_hud)
	horde_manager.wave_cleared.connect(_on_wave_cleared)
	horde_manager.sfx_requested.connect(play_sfx)
	horde_manager.player_hit.connect(func(_dmg: float) -> void: hud.flash_damage())

	# Conectar señales de HUD
	hud.new_game_requested.connect(_start_new_game)
	hud.continue_requested.connect(_continue_saved_game)
	hud.start_night_requested.connect(_launch_night)
	hud.next_day_requested.connect(_begin_next_day)
	hud.toggle_camera_requested.connect(player.toggle_camera_mode)
	hud.toggle_mute_requested.connect(func() -> void: GameState.toggle_muted())
	hud.save_requested.connect(_save_now)
	hud.modal_state_changed.connect(player.set_modal_open)
	hud.sfx_requested.connect(play_sfx)
	hud.rack_updated.connect(_refresh_rack_3d_displays)
	hud.client_resolved.connect(npc_manager.resolve_client)

	# Conectar señales globales de GameState
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.weapon_changed.connect(_refresh_rack_3d_displays)
	GameState.fine_applied.connect(func(_amt: int, _w: String) -> void: play_sfx("fine_buzzer"))
	GameState.discount_earned.connect(func() -> void: play_sfx("discount_chime"))

	# Estado inicial en pantalla de título con vista cinematográfica del taller.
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


func _setup_title_camera() -> void:
	_title_cam = Camera3D.new()
	_title_cam.name = "TitleCamera"
	_title_cam.fov = 58.0
	add_child(_title_cam)
	_title_cam.position = Vector3(3.8, 3.2, -10.5)
	_title_cam.look_at(Vector3(0.0, 2.0, -3.5), Vector3.UP)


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
	if GameState.phase == "title" and _title_cam != null:
		_title_orbit_t += delta * 0.22
		_title_cam.position = Vector3(sin(_title_orbit_t) * 5.2, 3.1 + sin(_title_orbit_t * 1.4) * 0.25, -9.8 + cos(_title_orbit_t) * 1.6)
		_title_cam.look_at(Vector3(0.0, 1.9, -2.5), Vector3.UP)

	# Rotar suavemente las armas exhibidas en el estante 3D.
	for r: Node3D in _rack_visual_roots:
		if r != null and is_instance_valid(r):
			r.rotation.y += delta * 0.7


func _unhandled_input(event: InputEvent) -> void:
	if GameState.phase == "title":
		return

	if event.is_action_pressed("pause"):
		if hud.is_modal_open():
			if hud.get_active_modal() != "dawn" and hud.get_active_modal() != "gameover":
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


func _start_new_game() -> void:
	horde_manager.clear_all()
	GameState.new_game(false)
	player.reset_spawn()
	player.set_gameplay_active(true)
	npc_manager.spawn_day_clients(GameState.day)
	_refresh_barricades_visual()
	_refresh_rack_3d_displays()
	play_sfx("dawn_bell")
	hud.show_toast("Día 1: Atiende el mostrador [E] o pulsa [N] para iniciar la noche.", "gold")


func _continue_saved_game() -> void:
	if not GameState.load_game():
		hud.show_toast("No se encontró una partida guardada.", "crimson")
		return
	horde_manager.clear_all()
	player.reset_spawn()
	player.set_gameplay_active(true)
	npc_manager.spawn_day_clients(GameState.day)
	_refresh_barricades_visual()
	_refresh_rack_3d_displays()
	hud.show_toast("Partida cargada · Día %d." % GameState.day, "cyan")


func _save_now() -> void:
	if GameState.save_game():
		hud.show_toast("Partida guardada correctamente.", "lime")
	else:
		hud.show_toast("Error al guardar la partida.", "crimson")


func _on_phase_changed(new_phase: String) -> void:
	day_night.set_target_phase(new_phase, new_phase == "title")
	if world != null:
		world.set_alert_beacon(new_phase == "dusk" or new_phase == "night")

	if new_phase == "title":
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
	npc_manager.spawn_day_clients(GameState.day)
	_refresh_barricades_visual()
	_refresh_rack_3d_displays()
	GameState.save_game()
	hud.show_toast("Amanece el Día %d. Nuevos clientes esperan en el mostrador." % GameState.day, "gold")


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

	# Prioriza mostrar armas "en_venta" y luego armas propias/rentadas.
	var ordered: Array[Dictionary] = []
	for w: Dictionary in GameState.get_weapons_by_ownership("en_venta"):
		ordered.append(w)
	for w: Dictionary in GameState.get_weapons_by_ownership("propio"):
		ordered.append(w)
	for w: Dictionary in GameState.get_weapons_by_ownership("rentado"):
		ordered.append(w)

	for i: int in range(mini(world.rack_slots.size(), ordered.size())):
		var w: Dictionary = ordered[i]
		var holder: Node3D = Node3D.new()
		var mesh_w: Node3D = ModelFactory.create_weapon_mesh(String(w["id"]), int(w["rarity"]))
		mesh_w.scale = Vector3.ONE * 0.68
		mesh_w.rotation_degrees.y = 90.0
		holder.add_child(mesh_w)
		world.rack_slots[i].add_child(holder)
		_rack_visual_roots.append(holder)
