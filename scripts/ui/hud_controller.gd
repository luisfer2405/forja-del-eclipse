class_name HudController
extends CanvasLayer
## Interfaz Art-Deco "Tinta, Latón y Fósforo" construida 100% en código GDScript.
## Incluye pantalla de título, HUD activo (1P/3P, piezas, -10% desc., hotbar 1–6),
## Libro de Comercio (4 pestañas), Yunque/Overclock con minijuego de aguja,
## Estante/Arsenal, Reporte del Amanecer y Pausa / Game Over.

signal new_game_requested
signal continue_requested
signal start_night_requested
signal next_day_requested
signal toggle_camera_requested
signal toggle_mute_requested
signal save_requested
signal modal_state_changed(is_open: bool)
signal sfx_requested(sound_name: String)
signal rack_updated
signal client_resolved(client_uid: String)

const COL_INK: Color = Color("#140f1a")
const COL_PANEL: Color = Color(0.118, 0.090, 0.149, 0.94)
const COL_DARK: Color = Color(0.078, 0.055, 0.106, 0.92)
const COL_CARD: Color = Color(0.165, 0.125, 0.212, 0.95)
const COL_BRASS: Color = Color("#d9a441")
const COL_BRASS_BRIGHT: Color = Color("#f4cf6a")
const COL_CREAM: Color = Color("#f4ecd8")
const COL_MUTED: Color = Color("#b8adc4")
const COL_LIME: Color = Color("#8eff2b")
const COL_EMERALD: Color = Color("#2ecc71")
const COL_CYAN: Color = Color("#38e8ff")
const COL_CRIMSON: Color = Color("#e82c3a")
const COL_AMBER: Color = Color("#ff9e2c")
const COL_VIOLET: Color = Color("#c06bff")

# Contenedores principales
var _title_overlay: Control = null
var _btn_continue: Button = null
var _hud_root: Control = null
var _damage_flash: ColorRect = null
var _flash_alpha: float = 0.0

# HUD Superior Izquierdo
var _lbl_day: Label = null
var _lbl_phase: Label = null
var _lbl_gold: Label = null
var _hp_bar: ProgressBar = null
var _lbl_hp: Label = null
var _barricade_bars: Array[ProgressBar] = []

# HUD Superior Derecho
var _lbl_parts: Label = null
var _discount_badge: PanelContainer = null
var _btn_cam: Button = null
var _btn_mute: Button = null
var _btn_night: Button = null

# HUD Horda / Jefe
var _wave_banner: PanelContainer = null
var _lbl_wave: Label = null
var _boss_panel: PanelContainer = null
var _lbl_boss: Label = null
var _boss_bar: ProgressBar = null

# Centro / Crosshair / Prompt / Toasts
var _crosshair_root: Control = null
var _crosshair_ticks: Array[ColorRect] = []
var _crosshair_spread: float = 0.0
var _prompt_panel: PanelContainer = null
var _lbl_prompt: Label = null
var _scan_panel: PanelContainer = null
var _lbl_scan: Label = null
var _scan_timer: float = 0.0
var _toast_box: VBoxContainer = null
var _toasts: Array[Dictionary] = []

# Hotbar Inferior
var _hotbar_slots: Array[PanelContainer] = []
var _cur_ammo: int = -1
var _max_ammo: int = -1
var _is_reloading: bool = false

# Modales
var _modal_backdrop: ColorRect = null
var _modal_container: Control = null
var _active_modal: String = "" # "" | "counter" | "workbench" | "rack" | "dawn" | "pause" | "gameover"
var _counter_tab: String = "reparar"
var _selected_workbench_uid: String = ""

# Minijuego de Overclock (aguja oscilante)
var _gauge_active: bool = false
var _gauge_pos: float = 0.5
var _gauge_dir: float = 1.0
var _gauge_needle: ColorRect = null
var _gauge_track: ColorRect = null
var _gauge_status_lbl: Label = null
var _btn_gauge_strike: Button = null
var _last_oc_result: String = ""

# Datos externos inyectados por Main
var _client_manager: ClientManager = null


func bind_client_manager(cm: ClientManager) -> void:
	_client_manager = cm


func _ready() -> void:
	layer = 10
	_build_damage_flash()
	_build_hud()
	_build_title_overlay()
	_build_modal_layer()

	GameState.state_changed.connect(_refresh_hud)
	GameState.phase_changed.connect(_on_phase_changed)
	GameState.weapon_changed.connect(_refresh_hud)
	GameState.notification.connect(show_toast)
	GameState.discount_earned.connect(func() -> void: show_toast("¡DESCUENTO 10% GANADO PARA TU PRÓXIMA COMPRA/RENTA!", "gold"))

	_on_phase_changed(GameState.phase)
	_refresh_hud()


func _make_style(bg: Color, border: Color, border_w: int = 2, radius: int = 6, shadow_sz: int = 3) -> StyleBoxFlat:
	var sb: StyleBoxFlat = StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	if shadow_sz > 0:
		sb.shadow_color = Color(COL_INK.r, COL_INK.g, COL_INK.b, 0.72)
		sb.shadow_size = shadow_sz
		sb.shadow_offset = Vector2(2, 3)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 7
	sb.content_margin_bottom = 7
	return sb


func _make_label(text: String, size: int = 15, color: Color = COL_CREAM, bold_outline: bool = false) -> Label:
	var l: Label = Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	if bold_outline:
		l.add_theme_color_override("font_outline_color", COL_INK)
		l.add_theme_constant_override("outline_size", 4)
	return l


func _make_button(text: String, accent: Color = COL_BRASS, min_w: int = 0) -> Button:
	var b: Button = Button.new()
	b.text = text
	if min_w > 0:
		b.custom_minimum_size = Vector2(min_w, 34)
	else:
		b.custom_minimum_size = Vector2(0, 32)
	b.add_theme_font_size_override("font_size", 14)
	b.add_theme_color_override("font_color", COL_CREAM)
	b.add_theme_color_override("font_hover_color", COL_INK)
	b.add_theme_color_override("font_disabled_color", Color(0.55, 0.50, 0.58, 0.75))
	b.add_theme_stylebox_override("normal", _make_style(COL_CARD, accent, 2, 5, 2))
	b.add_theme_stylebox_override("hover", _make_style(accent, COL_BRASS_BRIGHT, 2, 5, 2))
	b.add_theme_stylebox_override("pressed", _make_style(accent.darkened(0.25), COL_CREAM, 2, 5, 1))
	b.add_theme_stylebox_override("disabled", _make_style(Color(0.11, 0.09, 0.13, 0.65), Color(0.35, 0.30, 0.40), 1, 5, 0))
	b.pressed.connect(func() -> void: sfx_requested.emit("ui_click"))
	return b


func _make_progress_bar(fill_col: Color, height: int = 12) -> ProgressBar:
	var pb: ProgressBar = ProgressBar.new()
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(60, height)
	var bg: StyleBoxFlat = StyleBoxFlat.new()
	bg.bg_color = COL_INK
	bg.border_color = COL_BRASS.darkened(0.35)
	bg.set_border_width_all(1)
	bg.set_corner_radius_all(3)
	var fill: StyleBoxFlat = StyleBoxFlat.new()
	fill.bg_color = fill_col
	fill.set_corner_radius_all(2)
	pb.add_theme_stylebox_override("background", bg)
	pb.add_theme_stylebox_override("fill", fill)
	return pb


func _build_damage_flash() -> void:
	_damage_flash = ColorRect.new()
	_damage_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_damage_flash.color = Color(0.9, 0.1, 0.15, 0.0)
	_damage_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_damage_flash)


func _build_title_overlay() -> void:
	_title_overlay = Control.new()
	_title_overlay.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_title_overlay)

	var dimmer: ColorRect = ColorRect.new()
	dimmer.set_anchors_preset(Control.PRESET_FULL_RECT)
	dimmer.color = Color(0.055, 0.035, 0.085, 0.50)
	_title_overlay.add_child(dimmer)

	var center: CenterContainer = CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	_title_overlay.add_child(center)

	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(620, 0)
	card.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BRASS, 3, 12, 8))
	center.add_child(card)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 14)
	card.add_child(v)

	var emblem: Label = _make_label("⚙  TINTA, LATÓN Y FÓSFORO  ⚙", 13, COL_BRASS_BRIGHT, true)
	emblem.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(emblem)

	var title: Label = _make_label("FORJA DEL ECLIPSE", 46, COL_BRASS_BRIGHT, true)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(title)

	var sub: Label = _make_label("Taller de Armas & Asedio · Kingmaker's Garage", 18, COL_CREAM, true)
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(sub)

	var tagline: Label = _make_label(
		"Repara, compra, vende y renta armas de día.\nDefiende el taller contra la horda bioluminiscente de noche.",
		14, COL_MUTED
	)
	tagline.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(tagline)

	var btn_row: HBoxContainer = HBoxContainer.new()
	btn_row.alignment = BoxContainer.ALIGNMENT_CENTER
	btn_row.add_theme_constant_override("separation", 18)
	v.add_child(btn_row)

	var btn_new: Button = _make_button("  NUEVA PARTIDA  ", COL_BRASS_BRIGHT, 210)
	btn_new.custom_minimum_size = Vector2(210, 48)
	btn_new.add_theme_font_size_override("font_size", 17)
	btn_new.pressed.connect(func() -> void: new_game_requested.emit())
	btn_row.add_child(btn_new)

	_btn_continue = _make_button("  CONTINUAR  ", COL_CYAN, 180)
	_btn_continue.custom_minimum_size = Vector2(180, 48)
	_btn_continue.add_theme_font_size_override("font_size", 17)
	_btn_continue.pressed.connect(func() -> void: continue_requested.emit())
	btn_row.add_child(_btn_continue)

	var controls_bar: PanelContainer = PanelContainer.new()
	controls_bar.add_theme_stylebox_override("panel", _make_style(COL_DARK, COL_BRASS.darkened(0.3), 1, 6, 0))
	v.add_child(controls_bar)
	var ctl_lbl: Label = _make_label(
		"WASD Mover  ·  V: 1P/3P  ·  E: Interactuar  ·  1–6: Equipo  ·  R: Recargar  ·  N: Iniciar Noche",
		13, COL_CREAM
	)
	ctl_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	controls_bar.add_child(ctl_lbl)


func _build_hud() -> void:
	_hud_root = Control.new()
	_hud_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_hud_root)

	# --- PANEL SUPERIOR IZQUIERDO ---
	var tl: PanelContainer = PanelContainer.new()
	tl.position = Vector2(14, 14)
	tl.custom_minimum_size = Vector2(290, 0)
	tl.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BRASS, 2, 8, 4))
	_hud_root.add_child(tl)

	var tl_v: VBoxContainer = VBoxContainer.new()
	tl_v.add_theme_constant_override("separation", 5)
	tl.add_child(tl_v)

	var top_line: HBoxContainer = HBoxContainer.new()
	top_line.add_theme_constant_override("separation", 10)
	tl_v.add_child(top_line)
	_lbl_day = _make_label("DÍA 1", 18, COL_BRASS_BRIGHT, true)
	top_line.add_child(_lbl_day)
	_lbl_phase = _make_label("DÍA", 14, COL_EMERALD, true)
	top_line.add_child(_lbl_phase)
	var spacer: Control = Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_line.add_child(spacer)
	_lbl_gold = _make_label("260 ORO", 17, COL_BRASS_BRIGHT, true)
	top_line.add_child(_lbl_gold)

	var hp_row: HBoxContainer = HBoxContainer.new()
	hp_row.add_theme_constant_override("separation", 8)
	tl_v.add_child(hp_row)
	_lbl_hp = _make_label("HP 100", 12, COL_CREAM)
	_lbl_hp.custom_minimum_size = Vector2(56, 0)
	hp_row.add_child(_lbl_hp)
	_hp_bar = _make_progress_bar(COL_CRIMSON, 13)
	_hp_bar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hp_row.add_child(_hp_bar)

	var bar_row: HBoxContainer = HBoxContainer.new()
	bar_row.add_theme_constant_override("separation", 6)
	tl_v.add_child(bar_row)
	bar_row.add_child(_make_label("BARR:", 11, COL_MUTED))
	_barricade_bars.clear()
	for i: int in range(3):
		var b_pb: ProgressBar = _make_progress_bar(COL_AMBER, 9)
		b_pb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		bar_row.add_child(b_pb)
		_barricade_bars.append(b_pb)

	# --- PANEL SUPERIOR DERECHO ---
	var tr_wrap: VBoxContainer = VBoxContainer.new()
	tr_wrap.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	tr_wrap.position = Vector2(-360, 14)
	tr_wrap.custom_minimum_size = Vector2(346, 0)
	tr_wrap.add_theme_constant_override("separation", 6)
	_hud_root.add_child(tr_wrap)

	var tr: PanelContainer = PanelContainer.new()
	tr.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BRASS, 2, 8, 4))
	tr_wrap.add_child(tr)

	_lbl_parts = _make_label("⚙ 6   🧪 3   ▤ 4   ✦ 1", 14, COL_CREAM, true)
	_lbl_parts.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	tr.add_child(_lbl_parts)

	var ctrl_row: HBoxContainer = HBoxContainer.new()
	ctrl_row.alignment = BoxContainer.ALIGNMENT_END
	ctrl_row.add_theme_constant_override("separation", 6)
	tr_wrap.add_child(ctrl_row)

	_discount_badge = PanelContainer.new()
	_discount_badge.add_theme_stylebox_override("panel", _make_style(COL_BRASS, COL_INK, 2, 6, 3))
	_discount_badge.add_child(_make_label("★ -10% DESC. ★", 12, COL_INK))
	_discount_badge.visible = false
	ctrl_row.add_child(_discount_badge)

	_btn_night = _make_button("N · NOCHE", COL_VIOLET)
	_btn_night.pressed.connect(func() -> void: start_night_requested.emit())
	ctrl_row.add_child(_btn_night)

	_btn_cam = _make_button("1P", COL_CYAN, 52)
	_btn_cam.pressed.connect(func() -> void: toggle_camera_requested.emit())
	ctrl_row.add_child(_btn_cam)

	_btn_mute = _make_button("♪", COL_BRASS, 40)
	_btn_mute.pressed.connect(func() -> void: toggle_mute_requested.emit())
	ctrl_row.add_child(_btn_mute)

	# --- HORDA / JEFE SUPERIOR CENTRAL ---
	var tc: VBoxContainer = VBoxContainer.new()
	tc.set_anchors_preset(Control.PRESET_TOP_WIDE)
	tc.position = Vector2(0, 14)
	tc.offset_left = 360
	tc.offset_right = -380
	tc.alignment = BoxContainer.ALIGNMENT_CENTER
	tc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tc.add_theme_constant_override("separation", 6)
	_hud_root.add_child(tc)

	_wave_banner = PanelContainer.new()
	_wave_banner.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_wave_banner.add_theme_stylebox_override("panel", _make_style(COL_DARK, COL_LIME, 2, 6, 3))
	_lbl_wave = _make_label("HORDA: 0 / 0", 15, COL_LIME, true)
	_wave_banner.add_child(_lbl_wave)
	_wave_banner.visible = false
	tc.add_child(_wave_banner)

	_boss_panel = PanelContainer.new()
	_boss_panel.custom_minimum_size = Vector2(360, 0)
	_boss_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_boss_panel.add_theme_stylebox_override("panel", _make_style(COL_DARK, COL_CRIMSON, 2, 6, 4))
	var bp_v: VBoxContainer = VBoxContainer.new()
	bp_v.add_theme_constant_override("separation", 3)
	_boss_panel.add_child(bp_v)
	_lbl_boss = _make_label("ASEDIADOR DEL ECLIPSE", 13, COL_CRIMSON, true)
	_lbl_boss.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	bp_v.add_child(_lbl_boss)
	_boss_bar = _make_progress_bar(COL_CRIMSON, 12)
	bp_v.add_child(_boss_bar)
	_boss_panel.visible = false
	tc.add_child(_boss_panel)

	# --- MIRA DINÁMICA CENTRAL ---
	_crosshair_root = Control.new()
	_crosshair_root.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(_crosshair_root)

	var dot: ColorRect = ColorRect.new()
	dot.color = COL_BRASS_BRIGHT
	dot.size = Vector2(4, 4)
	dot.position = Vector2(-2, -2)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair_root.add_child(dot)

	_crosshair_ticks.clear()
	var tick_sizes: Array[Vector2] = [Vector2(2, 9), Vector2(2, 9), Vector2(9, 2), Vector2(9, 2)]
	for ts: Vector2 in tick_sizes:
		var t: ColorRect = ColorRect.new()
		t.color = COL_CREAM
		t.size = ts
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_crosshair_root.add_child(t)
		_crosshair_ticks.append(t)

	# --- PROMPT DE INTERACCIÓN (sobre la hotbar para no tapar al mecánico en 3P) ---
	_prompt_panel = PanelContainer.new()
	_prompt_panel.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	_prompt_panel.anchor_left = 0.5
	_prompt_panel.anchor_right = 0.5
	_prompt_panel.offset_left = -200
	_prompt_panel.offset_right = 200
	_prompt_panel.offset_top = -156
	_prompt_panel.offset_bottom = -112
	_prompt_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.add_theme_stylebox_override("panel", _make_style(COL_DARK, COL_BRASS_BRIGHT, 2, 6, 3))
	_lbl_prompt = _make_label("", 15, COL_BRASS_BRIGHT, true)
	_lbl_prompt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_prompt_panel.add_child(_lbl_prompt)
	_prompt_panel.visible = false
	_hud_root.add_child(_prompt_panel)

	# --- LECTURA DE ESCÁNER ---
	_scan_panel = PanelContainer.new()
	_scan_panel.set_anchors_preset(Control.PRESET_CENTER)
	_scan_panel.position = Vector2(-240, -110)
	_scan_panel.custom_minimum_size = Vector2(480, 0)
	_scan_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_scan_panel.add_theme_stylebox_override("panel", _make_style(Color(0.05, 0.14, 0.19, 0.94), COL_CYAN, 2, 6, 3))
	_lbl_scan = _make_label("", 14, COL_CYAN, true)
	_lbl_scan.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl_scan.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_scan_panel.add_child(_lbl_scan)
	_scan_panel.visible = false
	_hud_root.add_child(_scan_panel)

	# --- FEED DE NOTIFICACIONES (TOASTS) ---
	_toast_box = VBoxContainer.new()
	_toast_box.set_anchors_preset(Control.PRESET_CENTER_RIGHT)
	_toast_box.position = Vector2(-360, -130)
	_toast_box.custom_minimum_size = Vector2(345, 0)
	_toast_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_toast_box.add_theme_constant_override("separation", 6)
	_hud_root.add_child(_toast_box)

	# --- HOTBAR 1–6 INFERIOR ---
	var hb_wrap: CenterContainer = CenterContainer.new()
	hb_wrap.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	hb_wrap.offset_top = -104
	hb_wrap.offset_bottom = -12
	hb_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hud_root.add_child(hb_wrap)

	var hb: HBoxContainer = HBoxContainer.new()
	hb.add_theme_constant_override("separation", 8)
	hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hb_wrap.add_child(hb)

	_hotbar_slots.clear()
	for i: int in range(6):
		var slot_p: PanelContainer = PanelContainer.new()
		slot_p.custom_minimum_size = Vector2(138 if i >= 4 else 112, 82)
		slot_p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		slot_p.add_theme_stylebox_override("panel", _make_style(COL_PANEL, COL_BRASS.darkened(0.35), 2, 6, 3))
		hb.add_child(slot_p)
		_hotbar_slots.append(slot_p)


func _build_modal_layer() -> void:
	_modal_backdrop = ColorRect.new()
	_modal_backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.color = Color(0.05, 0.03, 0.08, 0.65)
	_modal_backdrop.visible = false
	add_child(_modal_backdrop)

	_modal_container = CenterContainer.new()
	_modal_container.set_anchors_preset(Control.PRESET_FULL_RECT)
	_modal_backdrop.add_child(_modal_container)


func _process(delta: float) -> void:
	if _flash_alpha > 0.0:
		_flash_alpha = maxf(0.0, _flash_alpha - delta * 2.4)
		_damage_flash.color.a = _flash_alpha

	if _crosshair_spread > 0.0:
		_crosshair_spread = maxf(0.0, _crosshair_spread - delta * 36.0)
	_layout_crosshair()

	if _scan_timer > 0.0:
		_scan_timer -= delta
		if _scan_timer <= 0.0 and _scan_panel != null:
			_scan_panel.visible = false

	# Toasts expiran solos
	var keep_toasts: Array[Dictionary] = []
	for t: Dictionary in _toasts:
		var node: Node = t["node"] as Node
		var life: float = float(t["life"]) - delta
		if life <= 0.0:
			if node != null and is_instance_valid(node):
				node.queue_free()
		else:
			t["life"] = life
			keep_toasts.append(t)
	_toasts = keep_toasts

	# Minijuego de aguja oscilante en el yunque
	if _active_modal == "workbench" and _gauge_active and _gauge_needle != null and _gauge_track != null:
		_gauge_pos += _gauge_dir * delta * 1.45
		if _gauge_pos >= 1.0:
			_gauge_pos = 1.0
			_gauge_dir = -1.0
		elif _gauge_pos <= 0.0:
			_gauge_pos = 0.0
			_gauge_dir = 1.0
		var usable_w: float = maxf(10.0, _gauge_track.size.x - _gauge_needle.size.x)
		_gauge_needle.position.x = _gauge_pos * usable_w


func _unhandled_input(event: InputEvent) -> void:
	if _active_modal == "workbench" and _gauge_active:
		if event is InputEventKey and (event as InputEventKey).pressed and (event as InputEventKey).keycode == KEY_SPACE:
			_execute_gauge_strike()
			get_viewport().set_input_as_handled()


func _layout_crosshair() -> void:
	if _crosshair_ticks.size() != 4:
		return
	var gap: float = 6.0 + _crosshair_spread
	_crosshair_ticks[0].position = Vector2(-1, -gap - 9)
	_crosshair_ticks[1].position = Vector2(-1, gap)
	_crosshair_ticks[2].position = Vector2(-gap - 9, -1)
	_crosshair_ticks[3].position = Vector2(gap, -1)


func add_crosshair_kick(amount: float) -> void:
	_crosshair_spread = minf(28.0, _crosshair_spread + amount)


func flash_damage() -> void:
	_flash_alpha = 0.36


func set_interact_prompt(text: String) -> void:
	if _prompt_panel == null or _lbl_prompt == null:
		return
	if text.is_empty() or not _active_modal.is_empty() or GameState.phase == "title":
		_prompt_panel.visible = false
	else:
		_lbl_prompt.text = text
		_prompt_panel.visible = true


func set_ammo_status(cur_ammo: int, max_ammo: int, reloading: bool) -> void:
	_cur_ammo = cur_ammo
	_max_ammo = max_ammo
	_is_reloading = reloading
	_refresh_hotbar()


func show_scan_readout(text: String) -> void:
	if _scan_panel == null or _lbl_scan == null:
		return
	_lbl_scan.text = "◈ ESCÁNER: " + text
	_scan_panel.visible = true
	_scan_timer = 4.2


func show_toast(text: String, color_tag: String = "cream") -> void:
	if _toast_box == null:
		return
	var border_col: Color = COL_BRASS
	match color_tag:
		"gold": border_col = COL_BRASS_BRIGHT
		"lime": border_col = COL_LIME
		"cyan": border_col = COL_CYAN
		"crimson": border_col = COL_CRIMSON
		"violet": border_col = COL_VIOLET
	var p: PanelContainer = PanelContainer.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", _make_style(COL_DARK, border_col, 2, 6, 3))
	var l: Label = _make_label(text, 13, border_col if color_tag != "cream" else COL_CREAM)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	p.add_child(l)
	_toast_box.add_child(p)
	_toasts.append({"node": p, "life": 4.2})
	while _toasts.size() > 4:
		var oldest: Dictionary = _toasts.pop_front()
		var old_n: Node = oldest["node"] as Node
		if old_n != null and is_instance_valid(old_n):
			old_n.queue_free()


func update_wave_hud(alive: int, total: int) -> void:
	if _wave_banner == null or _lbl_wave == null:
		return
	if GameState.phase == "night":
		_wave_banner.visible = true
		_lbl_wave.text = "HORDA RESTANTE: %d / %d" % [alive, total]
	else:
		_wave_banner.visible = false


func update_boss_hud(active: bool, boss_name: String, hp: float, max_hp: float) -> void:
	if _boss_panel == null:
		return
	_boss_panel.visible = active and GameState.phase == "night"
	if active:
		_lbl_boss.text = "☠ %s  %.0f / %.0f" % [boss_name.to_upper(), hp, max_hp]
		_boss_bar.max_value = maxf(1.0, max_hp)
		_boss_bar.value = clampf(hp, 0.0, max_hp)


func _on_phase_changed(new_phase: String) -> void:
	var on_title: bool = (new_phase == "title")
	_title_overlay.visible = on_title
	_hud_root.visible = not on_title
	if _btn_continue != null:
		var can_cont: bool = GameState.has_save()
		_btn_continue.visible = true
		_btn_continue.disabled = not can_cont

	if new_phase == "dawn":
		open_modal("dawn")
	elif new_phase == "gameover":
		open_modal("gameover")
	elif new_phase == "night":
		close_modal()
		_wave_banner.visible = true
	else:
		_wave_banner.visible = false
		_boss_panel.visible = false

	_refresh_hud()


func _refresh_hud() -> void:
	if _lbl_day == null:
		return
	_lbl_day.text = "DÍA %d" % GameState.day
	var p_label: String = String(GameData.PHASE_LABELS.get(GameState.phase, GameState.phase.to_upper()))
	_lbl_phase.text = p_label
	match GameState.phase:
		"day": _lbl_phase.add_theme_color_override("font_color", COL_BRASS_BRIGHT)
		"dusk": _lbl_phase.add_theme_color_override("font_color", COL_AMBER)
		"night": _lbl_phase.add_theme_color_override("font_color", COL_LIME)
		"dawn": _lbl_phase.add_theme_color_override("font_color", COL_CYAN)
		_: _lbl_phase.add_theme_color_override("font_color", COL_CRIMSON)

	_lbl_gold.text = "%d ORO" % GameState.gold
	_lbl_hp.text = "HP %.0f" % GameState.player_hp
	_hp_bar.max_value = GameState.max_player_hp
	_hp_bar.value = GameState.player_hp

	for i: int in range(mini(_barricade_bars.size(), GameState.barricades.size())):
		_barricade_bars[i].max_value = 100.0
		_barricade_bars[i].value = GameState.barricades[i]

	_lbl_parts.text = "Engr %d  ·  Tubos %d  ·  Lám %d  ·  Núcl %d" % [
		int(GameState.parts.get("engranajes", 0)),
		int(GameState.parts.get("tubos", 0)),
		int(GameState.parts.get("laminas", 0)),
		int(GameState.parts.get("nucleos", 0)),
	]
	_discount_badge.visible = GameState.next_discount_active
	_btn_cam.text = "3P" if GameState.is_third_person else "1P"
	_btn_mute.text = "🔇" if GameState.muted else "♪"
	_btn_night.visible = (GameState.phase == "day" or GameState.phase == "dusk")

	_refresh_hotbar()


func _refresh_hotbar() -> void:
	for i: int in range(_hotbar_slots.size()):
		var p: PanelContainer = _hotbar_slots[i]
		for c: Node in p.get_children():
			c.queue_free()

		var is_selected: bool = false
		var v: VBoxContainer = VBoxContainer.new()
		v.add_theme_constant_override("separation", 2)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(v)

		if i < 4:
			var t_id: String = GameData.TOOL_ORDER[i]
			var t_def: Dictionary = GameData.get_tool_def(t_id)
			is_selected = (GameState.active_slot_type == "tool" and GameState.active_tool_id == t_id)
			var hdr: Label = _make_label("[%d] HERRAM." % (i + 1), 10, COL_MUTED)
			v.add_child(hdr)
			var nm: Label = _make_label(String(t_def.get("short_name", t_id)), 14, Color(String(t_def.get("color", "#f4ecd8"))), true)
			v.add_child(nm)
			var hint: String = "Suelda Barr." if t_id == "soplete_alquimico" else ("Inspecc." if t_id == "escaner_fosforo" else "Taller/Golpe")
			v.add_child(_make_label(hint, 10, COL_MUTED))
		else:
			var uid: String = GameState.equipped_slot_5_uid if i == 4 else GameState.equipped_slot_6_uid
			var w: Dictionary = GameState.get_weapon(uid)
			if w.is_empty():
				v.add_child(_make_label("[%d] VACÍO" % (i + 1), 11, COL_MUTED))
				v.add_child(_make_label("Sin arma", 12, COL_MUTED))
			else:
				is_selected = (GameState.active_slot_type == "weapon" and GameState.active_weapon_uid == uid)
				var own: String = String(w.get("ownership", "propio"))
				var own_col: Color = COL_EMERALD if own == "propio" else (COL_VIOLET if own == "rentado" else COL_AMBER)
				var own_lbl: String = String(GameData.OWNERSHIP_LABELS.get(own, own.to_upper()))

				var top_r: HBoxContainer = HBoxContainer.new()
				v.add_child(top_r)
				top_r.add_child(_make_label("[%d]" % (i + 1), 11, COL_BRASS_BRIGHT))
				var sp: Control = Control.new()
				sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				top_r.add_child(sp)
				top_r.add_child(_make_label(own_lbl, 10, own_col, true))

				var w_def: Dictionary = GameData.get_weapon_def(String(w.get("id", "llave_maza")))
				var oc_txt: String = " +%d" % int(w.get("overclock", 0)) if int(w.get("overclock", 0)) > 0 else ""
				v.add_child(_make_label(String(w_def.get("short_name", w["name"])) + oc_txt, 13, Palette.rarity_color(int(w.get("rarity", 1))), true))

				var dur: float = float(w.get("durability", 0.0))
				var max_d: float = maxf(1.0, float(w.get("max_durability", 100.0)))
				var dur_col: Color = COL_CRIMSON if dur <= 0.0 else (COL_AMBER if dur / max_d < 0.35 else COL_LIME)
				var pb: ProgressBar = _make_progress_bar(dur_col, 7)
				pb.max_value = max_d
				pb.value = dur
				v.add_child(pb)

				var sub_txt: String = "ATASCADA" if dur <= 0.0 else ("Dur %.0f%%" % ((dur / max_d) * 100.0))
				if is_selected and _max_ammo > 0:
					sub_txt = "RECARG..." if _is_reloading else "Mun %d/%d" % [_cur_ammo, _max_ammo]
				v.add_child(_make_label(sub_txt, 10, COL_CRIMSON if dur <= 0.0 else COL_CREAM))

		p.add_theme_stylebox_override(
			"panel",
			_make_style(COL_CARD if is_selected else COL_PANEL, COL_BRASS_BRIGHT if is_selected else COL_BRASS.darkened(0.45), 3 if is_selected else 1, 6, 4 if is_selected else 2)
		)


# ============================================================
# MODALES
# ============================================================

func is_modal_open() -> bool:
	return not _active_modal.is_empty()


func get_active_modal() -> String:
	return _active_modal


func open_modal(modal_name: String) -> void:
	_active_modal = modal_name
	_gauge_active = false
	_last_oc_result = ""
	_modal_backdrop.visible = true
	_prompt_panel.visible = false
	modal_state_changed.emit(true)
	_rebuild_active_modal()


func close_modal() -> void:
	if _active_modal.is_empty():
		return
	_active_modal = ""
	_gauge_active = false
	_modal_backdrop.visible = false
	for c: Node in _modal_container.get_children():
		c.queue_free()
	modal_state_changed.emit(false)
	_refresh_hud()


func _rebuild_active_modal() -> void:
	for c: Node in _modal_container.get_children():
		c.queue_free()
	match _active_modal:
		"counter": _build_counter_modal()
		"workbench": _build_workbench_modal()
		"rack": _build_rack_modal()
		"dawn": _build_dawn_modal()
		"pause": _build_pause_modal()
		"gameover": _build_gameover_modal()


func _make_modal_frame(title_text: String, accent: Color, width: int = 860, closable: bool = true) -> VBoxContainer:
	var card: PanelContainer = PanelContainer.new()
	card.custom_minimum_size = Vector2(width, 0)
	card.add_theme_stylebox_override("panel", _make_style(COL_PANEL, accent, 3, 10, 8))
	_modal_container.add_child(card)

	var v: VBoxContainer = VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	card.add_child(v)

	var hdr: HBoxContainer = HBoxContainer.new()
	v.add_child(hdr)
	hdr.add_child(_make_label(title_text, 22, accent, true))
	var sp: Control = Control.new()
	sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr.add_child(sp)
	if GameState.next_discount_active:
		var disc: PanelContainer = PanelContainer.new()
		disc.add_theme_stylebox_override("panel", _make_style(COL_BRASS_BRIGHT, COL_INK, 2, 5, 0))
		disc.add_child(_make_label("★ -10% ACTIVO ★", 12, COL_INK))
		hdr.add_child(disc)
	if closable:
		var close_b: Button = _make_button("CERRAR [ESC]", COL_CRIMSON)
		close_b.pressed.connect(close_modal)
		hdr.add_child(close_b)

	var sep: HSeparator = HSeparator.new()
	v.add_child(sep)
	return v


# --- 1. LIBRO DE COMERCIO (Mostrador) ---
func _build_counter_modal() -> void:
	var v: VBoxContainer = _make_modal_frame("LIBRO DE COMERCIO · MOSTRADOR", COL_BRASS_BRIGHT, 880)

	var tabs: HBoxContainer = HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 8)
	v.add_child(tabs)
	var tab_defs: Array[Array] = [
		["reparar", "REPARAR", COL_AMBER],
		["comprar", "COMPRAR", COL_EMERALD],
		["vender", "VENDER", COL_CYAN],
		["rentar", "RENTAR", COL_VIOLET],
	]
	for td: Array in tab_defs:
		var t_key: String = String(td[0])
		var b: Button = _make_button(String(td[1]), td[2] as Color if _counter_tab == t_key else COL_BRASS.darkened(0.4), 140)
		b.pressed.connect(func() -> void:
			_counter_tab = t_key
			_rebuild_active_modal()
		)
		tabs.add_child(b)

	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 390)
	v.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	match _counter_tab:
		"reparar": _fill_counter_repair(list)
		"comprar": _fill_counter_buy(list)
		"vender": _fill_counter_sell(list)
		"rentar": _fill_counter_rent(list)


func _fill_counter_repair(list: VBoxContainer) -> void:
	list.add_child(_make_label("ENCARGOS DE REPARACIÓN ACTIVOS (Usa piezas de zombi en el Yunque y entrega aquí):", 13, COL_MUTED))
	var orders_in_shop: Array[Dictionary] = GameState.get_weapons_by_ownership("cliente_reparar")
	for w: Dictionary in orders_in_shop:
		var row: PanelContainer = PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_style(COL_CARD, COL_AMBER, 2, 6, 2))
		list.add_child(row)
		var h: HBoxContainer = HBoxContainer.new()
		h.add_theme_constant_override("separation", 10)
		row.add_child(h)
		var dur: float = float(w.get("durability", 0.0))
		var max_d: float = maxf(1.0, float(w.get("max_durability", 100.0)))
		var pct: float = (dur / max_d) * 100.0
		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		info.add_child(_make_label("%s — %s" % [w["name"], w.get("client_name", "Cliente")], 15, COL_BRASS_BRIGHT))
		info.add_child(_make_label("Condición: %.0f%% (mín. 75%% para entregar) · Pago: %d oro (+15%% si 100%%)" % [pct, int(w.get("client_payout", 90))], 12, COL_CREAM))
		var uid: String = String(w["uid"])
		var btn_rep: Button = _make_button("REPARAR AQUÍ", COL_LIME)
		btn_rep.disabled = pct >= 99.5
		btn_rep.pressed.connect(func() -> void:
			var res: Dictionary = GameState.repair_weapon(uid, 100.0)
			if bool(res.get("ok", false)):
				sfx_requested.emit("hammer")
			else:
				show_toast(String(res.get("reason", "Sin piezas")), "crimson")
			_rebuild_active_modal()
		)
		h.add_child(btn_rep)
		var btn_del: Button = _make_button("ENTREGAR", COL_BRASS_BRIGHT)
		btn_del.disabled = pct < 75.0
		btn_del.pressed.connect(func() -> void:
			var res: Dictionary = GameState.deliver_repair_order(uid)
			if bool(res.get("ok", false)):
				sfx_requested.emit("coin")
			_rebuild_active_modal()
		)
		h.add_child(btn_del)

	if _client_manager != null:
		for ord: Dictionary in _client_manager.get_active_orders():
			if String(ord.get("order_kind", "")) == "reparar" and not bool(ord.get("already_in_shop", false)):
				var row2: PanelContainer = PanelContainer.new()
				row2.add_theme_stylebox_override("panel", _make_style(COL_DARK, COL_AMBER.darkened(0.2), 1, 6, 1))
				list.add_child(row2)
				var h2: HBoxContainer = HBoxContainer.new()
				row2.add_child(h2)
				var info2: VBoxContainer = VBoxContainer.new()
				info2.size_flags_horizontal = Control.SIZE_EXPAND_FILL
				h2.add_child(info2)
				info2.add_child(_make_label("NUEVO CLIENTE: %s" % ord["client_name"], 14, COL_AMBER))
				info2.add_child(_make_label(String(ord.get("summary", "")), 12, COL_CREAM))
				var c_uid: String = String(ord.get("client_uid", ""))
				var btn_acc: Button = _make_button("ACEPTAR ENCARGO", COL_AMBER)
				btn_acc.pressed.connect(func() -> void:
					GameState.accept_repair_order(ord)
					client_resolved.emit(c_uid)
					sfx_requested.emit("ui_click")
					_rebuild_active_modal()
				)
				h2.add_child(btn_acc)


func _fill_counter_buy(list: VBoxContainer) -> void:
	var disc_on: bool = GameState.next_discount_active
	list.add_child(_make_label(
		"COMPRA PERMANENTE (propiedad PROPIO — tuya para siempre)%s" % (" · ¡-10% DESC. APLICADO!" if disc_on else ""),
		13, COL_BRASS_BRIGHT if disc_on else COL_MUTED
	))
	var offers: Array = _client_manager.get_buy_offers() if _client_manager != null else []
	for off_v: Variant in offers:
		var off: Dictionary = off_v as Dictionary
		var w_id: String = String(off["weapon_id"])
		var rar: int = int(off["rarity"])
		var raw_p: int = int(off["price"])
		var final_p: int = GameData.calc_discounted_price(raw_p, disc_on)
		var w_def: Dictionary = GameData.get_weapon_def(w_id)
		var r_def: Dictionary = GameData.get_rarity(rar)

		var row: PanelContainer = PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_style(COL_CARD, COL_EMERALD, 2, 6, 2))
		list.add_child(row)
		var h: HBoxContainer = HBoxContainer.new()
		row.add_child(h)
		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		info.add_child(_make_label("%s [%s]" % [w_def["name"], r_def["name"]], 15, Palette.rarity_color(rar)))
		info.add_child(_make_label(String(w_def["description"]), 12, COL_MUTED))

		var p_txt: String = "%d → %d ORO (-10%%)" % [raw_p, final_p] if disc_on else "%d ORO" % final_p
		var btn_buy: Button = _make_button("COMPRAR · " + p_txt, COL_EMERALD, 210)
		btn_buy.disabled = GameState.gold < final_p
		btn_buy.pressed.connect(func() -> void:
			var res: Dictionary = GameState.buy_weapon(w_id, rar, raw_p)
			if bool(res.get("ok", false)):
				sfx_requested.emit("coin")
				rack_updated.emit()
			_rebuild_active_modal()
		)
		h.add_child(btn_buy)


func _fill_counter_sell(list: VBoxContainer) -> void:
	list.add_child(_make_label("VENDE ARMAS PROPIAS O EN VENTA (el desgaste reduce el pago):", 13, COL_MUTED))
	var found: int = 0
	for w: Dictionary in GameState.weapons:
		var own: String = String(w.get("ownership", ""))
		if own != "propio" and own != "en_venta":
			continue
		found += 1
		var uid: String = String(w["uid"])
		var offer: int = GameData.calc_sale_offer(w)
		var dur_pct: float = (float(w["durability"]) / maxf(1.0, float(w["max_durability"]))) * 100.0
		var row: PanelContainer = PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_style(COL_CARD, COL_CYAN, 2, 6, 2))
		list.add_child(row)
		var h: HBoxContainer = HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		row.add_child(h)
		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		info.add_child(_make_label("%s [%s]" % [w["name"], GameData.OWNERSHIP_LABELS.get(own, own)], 15, Palette.rarity_color(int(w["rarity"]))))
		info.add_child(_make_label("Durabilidad: %.0f%% · Overclock: +%d · Oferta: %d oro" % [dur_pct, int(w["overclock"]), offer], 12, COL_CREAM))
		var b_shelf: Button = _make_button("AL ESTANTE" if own == "propio" else "RETIRAR", COL_AMBER)
		b_shelf.pressed.connect(func() -> void:
			if own == "propio":
				GameState.put_on_sale(uid, offer)
			else:
				GameState.remove_from_sale(uid)
			rack_updated.emit()
			_rebuild_active_modal()
		)
		h.add_child(b_shelf)
		var b_sell: Button = _make_button("VENDER (%d)" % offer, COL_CYAN)
		b_sell.disabled = GameState.get_usable_weapons().size() <= 1
		b_sell.pressed.connect(func() -> void:
			var res: Dictionary = GameState.sell_weapon(uid, offer)
			if bool(res.get("ok", false)):
				sfx_requested.emit("coin")
				rack_updated.emit()
			_rebuild_active_modal()
		)
		h.add_child(b_sell)
	if found == 0:
		list.add_child(_make_label("No tienes armas propias disponibles para vender.", 13, COL_MUTED))


func _fill_counter_rent(list: VBoxContainer) -> void:
	var disc_on: bool = GameState.next_discount_active
	var warn: PanelContainer = PanelContainer.new()
	warn.add_theme_stylebox_override("panel", _make_style(COL_DARK, COL_VIOLET, 2, 6, 1))
	warn.add_child(_make_label(
		"⚠ CONTRATO DE RENTA: Fecha límite Día %d. Si devuelves el arma dañada (<80%%) o vencida: MULTA.\n★ ¡Si la reparas a ≥80%% y liquidas a tiempo, ganas un -10%% DE DESCUENTO para tu próxima compra/renta!" % (GameState.day + 1),
		12, COL_BRASS_BRIGHT
	))
	list.add_child(warn)

	var offers: Array = _client_manager.get_rent_offers() if _client_manager != null else []
	for off_v: Variant in offers:
		var off: Dictionary = off_v as Dictionary
		var w_id: String = String(off["weapon_id"])
		var rar: int = int(off["rarity"])
		var raw_fee: int = int(off["fee"])
		var final_fee: int = GameData.calc_discounted_price(raw_fee, disc_on)
		var dur_days: int = int(off.get("duration_days", 1))
		var w_def: Dictionary = GameData.get_weapon_def(w_id)
		var r_def: Dictionary = GameData.get_rarity(rar)

		var row: PanelContainer = PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_style(COL_CARD, COL_VIOLET, 2, 6, 2))
		list.add_child(row)
		var h: HBoxContainer = HBoxContainer.new()
		row.add_child(h)
		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		info.add_child(_make_label("%s [%s] — Hasta Día %d" % [w_def["name"], r_def["name"], GameState.day + dur_days], 15, Palette.rarity_color(rar)))
		info.add_child(_make_label(String(w_def["description"]), 12, COL_MUTED))

		var f_txt: String = "%d → %d ORO (-10%%)" % [raw_fee, final_fee] if disc_on else "%d ORO" % final_fee
		var btn_r: Button = _make_button("RENTAR · " + f_txt, COL_VIOLET, 210)
		btn_r.disabled = GameState.gold < final_fee
		btn_r.pressed.connect(func() -> void:
			var res: Dictionary = GameState.rent_weapon(w_id, rar, raw_fee, dur_days)
			if bool(res.get("ok", false)):
				sfx_requested.emit("coin")
				rack_updated.emit()
			_rebuild_active_modal()
		)
		h.add_child(btn_r)


# --- 2. YUNQUE / OVERCLOCK ---
func _build_workbench_modal() -> void:
	var v: VBoxContainer = _make_modal_frame("YUNQUE DE FORJA & OVERCLOCK", COL_AMBER, 900)

	var body: HBoxContainer = HBoxContainer.new()
	body.add_theme_constant_override("separation", 14)
	v.add_child(body)

	# Lista izquierda de todas las armas
	var left_scroll: ScrollContainer = ScrollContainer.new()
	left_scroll.custom_minimum_size = Vector2(400, 400)
	body.add_child(left_scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 6)
	left_scroll.add_child(list)

	if _selected_workbench_uid.is_empty() or GameState.get_weapon(_selected_workbench_uid).is_empty():
		if not GameState.weapons.is_empty():
			_selected_workbench_uid = String(GameState.weapons[0]["uid"])

	for w: Dictionary in GameState.weapons:
		var uid: String = String(w["uid"])
		var own: String = String(w.get("ownership", "propio"))
		var sel: bool = (uid == _selected_workbench_uid)
		var dur_pct: float = (float(w["durability"]) / maxf(1.0, float(w["max_durability"]))) * 100.0
		var b: Button = _make_button(
			"%s +%d [%s] · %.0f%%" % [w["name"], int(w["overclock"]), GameData.OWNERSHIP_LABELS.get(own, own), dur_pct],
			COL_BRASS_BRIGHT if sel else COL_BRASS.darkened(0.4)
		)
		b.pressed.connect(func() -> void:
			_selected_workbench_uid = uid
			_gauge_active = false
			_last_oc_result = ""
			_rebuild_active_modal()
		)
		list.add_child(b)

	# Panel derecho de reparación + overclock
	var right: PanelContainer = PanelContainer.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.add_theme_stylebox_override("panel", _make_style(COL_DARK, COL_BRASS, 2, 8, 2))
	body.add_child(right)

	var rv: VBoxContainer = VBoxContainer.new()
	rv.add_theme_constant_override("separation", 10)
	right.add_child(rv)

	var sel_w: Dictionary = GameState.get_weapon(_selected_workbench_uid)
	if sel_w.is_empty():
		rv.add_child(_make_label("Selecciona un arma del inventario.", 14, COL_MUTED))
		return

	var own_s: String = String(sel_w.get("ownership", "propio"))
	var dur_s: float = float(sel_w.get("durability", 0.0))
	var max_s: float = maxf(1.0, float(sel_w.get("max_durability", 100.0)))
	var cost: Dictionary = GameData.calc_repair_cost(sel_w)

	rv.add_child(_make_label("%s  +%d" % [sel_w["name"], int(sel_w["overclock"])], 20, Palette.rarity_color(int(sel_w["rarity"])), true))
	rv.add_child(_make_label("Estado: %s · Daño ef.: %.1f · Durabilidad: %.0f / %.0f" % [
		GameData.OWNERSHIP_LABELS.get(own_s, own_s),
		GameData.calc_effective_damage(sel_w),
		dur_s, max_s
	], 13, COL_CREAM))

	var dur_bar: ProgressBar = _make_progress_bar(COL_CRIMSON if dur_s <= 0 else (COL_AMBER if dur_s / max_s < 0.35 else COL_LIME), 14)
	dur_bar.max_value = max_s
	dur_bar.value = dur_s
	rv.add_child(dur_bar)

	var cost_txt: String = "Costo reparación: Engr %d · Tubos %d · Lám %d · Núcl %d" % [
		int(cost["engranajes"]), int(cost["tubos"]), int(cost["laminas"]), int(cost["nucleos"])
	]
	rv.add_child(_make_label(cost_txt, 12, COL_MUTED))

	var act_row: HBoxContainer = HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 8)
	rv.add_child(act_row)

	var btn_rep: Button = _make_button("REPARAR (PIEZAS)", COL_LIME)
	btn_rep.disabled = dur_s >= max_s - 0.1
	btn_rep.pressed.connect(func() -> void:
		var res: Dictionary = GameState.repair_weapon(_selected_workbench_uid, 100.0)
		if bool(res.get("ok", false)):
			sfx_requested.emit("hammer")
		else:
			show_toast(String(res.get("reason", "Sin piezas")), "crimson")
		_rebuild_active_modal()
	)
	act_row.add_child(btn_rep)

	if own_s == "cliente_reparar":
		var btn_del: Button = _make_button("ENTREGAR (%d oro)" % int(sel_w.get("client_payout", 90)), COL_BRASS_BRIGHT)
		btn_del.disabled = (dur_s / max_s) < 0.75
		btn_del.pressed.connect(func() -> void:
			var res: Dictionary = GameState.deliver_repair_order(_selected_workbench_uid)
			if bool(res.get("ok", false)):
				sfx_requested.emit("coin")
				_selected_workbench_uid = ""
			_rebuild_active_modal()
		)
		act_row.add_child(btn_del)
	elif own_s == "rentado":
		var btn_settle: Button = _make_button("LIQUIDAR RENTA", COL_VIOLET)
		btn_settle.pressed.connect(func() -> void:
			var res: Dictionary = GameState.settle_rental(_selected_workbench_uid)
			if bool(res.get("discount_granted", false)):
				sfx_requested.emit("discount_chime")
			else:
				sfx_requested.emit("fine_buzzer")
			_selected_workbench_uid = ""
			rack_updated.emit()
			_rebuild_active_modal()
		)
		act_row.add_child(btn_settle)

	rv.add_child(HSeparator.new())

	# Sección Overclock Push-Your-Luck + Minijuego de aguja
	rv.add_child(_make_label("⚡ OVERCLOCK ALQUÍMICO (Riesgo / Recompensa)", 16, COL_BRASS_BRIGHT, true))
	var odds: Dictionary = GameData.calc_overclock_odds(int(sel_w["overclock"]), GameState.pity_bonus, 0.5)
	rv.add_child(_make_label("Subir: %.1f%%  ·  Rasgo: %.1f%%  ·  Fallo: %.1f%%  ·  Piedad: +%.0f%%" % [
		float(odds["upgrade_pct"]), float(odds["quirk_pct"]), float(odds["fail_pct"]), GameState.pity_bonus * 100.0
	], 13, COL_CYAN))

	# Barra de presión / aguja
	_gauge_track = ColorRect.new()
	_gauge_track.custom_minimum_size = Vector2(380, 26)
	_gauge_track.color = Color("#241b31")
	rv.add_child(_gauge_track)

	var sweet_zone: ColorRect = ColorRect.new()
	sweet_zone.color = Color(0.95, 0.80, 0.25, 0.72)
	sweet_zone.anchor_left = 0.40
	sweet_zone.anchor_right = 0.60
	sweet_zone.anchor_top = 0.0
	sweet_zone.anchor_bottom = 1.0
	_gauge_track.add_child(sweet_zone)

	_gauge_needle = ColorRect.new()
	_gauge_needle.color = COL_LIME
	_gauge_needle.size = Vector2(8, 26)
	_gauge_needle.position = Vector2(180, 0)
	_gauge_track.add_child(_gauge_needle)

	_gauge_status_lbl = _make_label(
		_last_oc_result if not _last_oc_result.is_empty() else "Pulsa INICIAR y detén la aguja en la zona dorada [ESPACIO].",
		12, COL_BRASS_BRIGHT if not _last_oc_result.is_empty() else COL_MUTED
	)
	_gauge_status_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	rv.add_child(_gauge_status_lbl)

	var oc_row: HBoxContainer = HBoxContainer.new()
	oc_row.add_theme_constant_override("separation", 10)
	rv.add_child(oc_row)

	var btn_start_oc: Button = _make_button("INICIAR PRESIÓN", COL_AMBER)
	btn_start_oc.disabled = (own_s == "cliente_reparar") or int(sel_w["overclock"]) >= GameData.OVERCLOCK_MAX_LEVEL or _gauge_active
	btn_start_oc.pressed.connect(func() -> void:
		_gauge_active = true
		_gauge_pos = 0.05
		_gauge_dir = 1.0
		_btn_gauge_strike.disabled = false
		btn_start_oc.disabled = true
		_gauge_status_lbl.text = "¡Detén la aguja en la franja dorada con ESPACIO o clic!"
	)
	oc_row.add_child(btn_start_oc)

	_btn_gauge_strike = _make_button("¡GOLPEAR! [ESPACIO]", COL_BRASS_BRIGHT)
	_btn_gauge_strike.disabled = not _gauge_active
	_btn_gauge_strike.pressed.connect(_execute_gauge_strike)
	oc_row.add_child(_btn_gauge_strike)


func _execute_gauge_strike() -> void:
	if not _gauge_active or _selected_workbench_uid.is_empty():
		return
	_gauge_active = false
	var dist_from_center: float = absf(_gauge_pos - 0.5)
	var precision: float = clampf(1.0 - dist_from_center * 2.0, 0.0, 1.0)
	var res: Dictionary = GameState.overclock_weapon(_selected_workbench_uid, precision)
	var outcome: String = String(res.get("outcome", "fail"))
	if outcome == "upgrade":
		sfx_requested.emit("overclock_ok")
		_last_oc_result = "¡ÉXITO! (Precisión %.0f%%) Subió a +%d." % [precision * 100.0, int(res["new_overclock"])]
	elif outcome == "quirk_stay":
		sfx_requested.emit("hammer")
		_last_oc_result = "Rasgo obtenido (Precisión %.0f%%): %s." % [precision * 100.0, String(res.get("new_quirk", ""))]
	else:
		sfx_requested.emit("overclock_fail")
		_last_oc_result = "¡FALLO! (Precisión %.0f%%) -14 durabilidad, +4%% piedad." % (precision * 100.0)
	_rebuild_active_modal()


# --- 3. ESTANTE / ARSENAL ---
func _build_rack_modal() -> void:
	var v: VBoxContainer = _make_modal_frame("ESTANTE DE VENTA & ARSENAL PERSONAL", COL_TURQUOISE_OR_CYAN(), 880)
	var scroll: ScrollContainer = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 410)
	v.add_child(scroll)
	var list: VBoxContainer = VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	scroll.add_child(list)

	for w: Dictionary in GameState.get_usable_weapons():
		var uid: String = String(w["uid"])
		var own: String = String(w.get("ownership", "propio"))
		var own_col: Color = COL_EMERALD if own == "propio" else (COL_VIOLET if own == "rentado" else COL_AMBER)
		var row: PanelContainer = PanelContainer.new()
		row.add_theme_stylebox_override("panel", _make_style(COL_CARD, own_col, 2, 6, 2))
		list.add_child(row)
		var h: HBoxContainer = HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		row.add_child(h)

		var info: VBoxContainer = VBoxContainer.new()
		info.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		h.add_child(info)
		var slot_tag: String = ""
		if GameState.equipped_slot_5_uid == uid: slot_tag = " [RANURA 5]"
		elif GameState.equipped_slot_6_uid == uid: slot_tag = " [RANURA 6]"
		info.add_child(_make_label("%s +%d [%s]%s" % [w["name"], int(w["overclock"]), GameData.OWNERSHIP_LABELS.get(own, own), slot_tag], 15, Palette.rarity_color(int(w["rarity"]))))
		info.add_child(_make_label("Dur: %.0f/%.0f · Daño ef.: %.1f" % [float(w["durability"]), float(w["max_durability"]), GameData.calc_effective_damage(w)], 12, COL_CREAM))

		var b5: Button = _make_button("EQ [5]", COL_BRASS)
		b5.pressed.connect(func() -> void:
			GameState.equip_weapon_slot(5, uid)
			_rebuild_active_modal()
		)
		h.add_child(b5)
		var b6: Button = _make_button("EQ [6]", COL_BRASS)
		b6.pressed.connect(func() -> void:
			GameState.equip_weapon_slot(6, uid)
			_rebuild_active_modal()
		)
		h.add_child(b6)

		if own == "propio" or own == "en_venta":
			var b_tog: Button = _make_button("A VENTA" if own == "propio" else "A PERSONAL", COL_AMBER)
			b_tog.pressed.connect(func() -> void:
				if own == "propio":
					GameState.put_on_sale(uid)
				else:
					GameState.remove_from_sale(uid)
				rack_updated.emit()
				_rebuild_active_modal()
			)
			h.add_child(b_tog)
		elif own == "rentado":
			var b_s: Button = _make_button("LIQUIDAR", COL_VIOLET)
			b_s.pressed.connect(func() -> void:
				var res: Dictionary = GameState.settle_rental(uid)
				sfx_requested.emit("discount_chime" if bool(res.get("discount_granted", false)) else "fine_buzzer")
				rack_updated.emit()
				_rebuild_active_modal()
			)
			h.add_child(b_s)


func COL_TURQUOISE_OR_CYAN() -> Color:
	return COL_CYAN


# --- 4. REPORTE DEL AMANECER ---
func _build_dawn_modal() -> void:
	var v: VBoxContainer = _make_modal_frame("☀ REPORTE DEL AMANECER", COL_BRASS_BRIGHT, 640, false)
	var rep: Dictionary = GameState.pending_dawn_report

	v.add_child(_make_label("¡Sobreviviste a la Noche %d!" % int(rep.get("day_survived", GameState.day - 1)), 20, COL_LIME, true))

	var grid: PanelContainer = PanelContainer.new()
	grid.add_theme_stylebox_override("panel", _make_style(COL_DARK, COL_BRASS, 1, 6, 0))
	v.add_child(grid)
	var gv: VBoxContainer = VBoxContainer.new()
	gv.add_theme_constant_override("separation", 6)
	grid.add_child(gv)

	gv.add_child(_make_label("• Zombis abatidos esta noche:  %d" % int(rep.get("zombies_killed", 0)), 15, COL_CREAM))
	gv.add_child(_make_label("• Piezas de arma recolectadas:  %d" % int(rep.get("parts_collected", 0)), 15, COL_CYAN))
	gv.add_child(_make_label("• Reparaciones completadas:  %d" % int(rep.get("repairs_done", 0)), 15, COL_CREAM))
	gv.add_child(_make_label("• Ventas realizadas:  %d" % int(rep.get("sales_done", 0)), 15, COL_CREAM))

	var fines: Array = rep.get("fines", [])
	var discounts: Array = rep.get("discounts_earned", [])
	if not fines.is_empty():
		var f_panel: PanelContainer = PanelContainer.new()
		f_panel.add_theme_stylebox_override("panel", _make_style(Color(0.28, 0.06, 0.09, 0.95), COL_CRIMSON, 3, 6, 2))
		var fv: VBoxContainer = VBoxContainer.new()
		f_panel.add_child(fv)
		fv.add_child(_make_label("✖ MULTAS PAGADAS: %d ORO" % int(rep.get("total_fines", 0)), 17, COL_CRIMSON, true))
		for f_item: Variant in fines:
			var fi: Dictionary = f_item as Dictionary
			fv.add_child(_make_label("  - %s: %d oro (dañada o vencida)" % [fi["weapon_name"], int(fi["fine"])], 13, COL_CREAM))
		v.add_child(f_panel)
	elif not discounts.is_empty() or bool(rep.get("discount_active", false)):
		var d_panel: PanelContainer = PanelContainer.new()
		d_panel.add_theme_stylebox_override("panel", _make_style(Color(0.26, 0.20, 0.06, 0.95), COL_BRASS_BRIGHT, 3, 6, 2))
		d_panel.add_child(_make_label("★ ¡DESCUENTO 10% GANADO PARA TU PRÓXIMA COMPRA O RENTA! ★", 15, COL_BRASS_BRIGHT, true))
		v.add_child(d_panel)

	var btn_next: Button = _make_button("  SIGUIENTE DÍA (DÍA %d)  " % GameState.day, COL_BRASS_BRIGHT, 260)
	btn_next.custom_minimum_size = Vector2(260, 46)
	btn_next.pressed.connect(func() -> void:
		close_modal()
		next_day_requested.emit()
	)
	v.add_child(btn_next)


# --- 5. PAUSA / GAME OVER ---
func _build_pause_modal() -> void:
	var v: VBoxContainer = _make_modal_frame("PAUSA", COL_BRASS, 420)
	var b_res: Button = _make_button("CONTINUAR", COL_EMERALD)
	b_res.pressed.connect(close_modal)
	v.add_child(b_res)

	var b_cam: Button = _make_button("CÁMARA: %s [V]" % ("3ra Persona" if GameState.is_third_person else "1ra Persona"), COL_CYAN)
	b_cam.pressed.connect(func() -> void:
		toggle_camera_requested.emit()
		_rebuild_active_modal()
	)
	v.add_child(b_cam)

	var b_aud: Button = _make_button("SONIDO: %s" % ("SILENCIO" if GameState.muted else "ACTIVO"), COL_AMBER)
	b_aud.pressed.connect(func() -> void:
		toggle_mute_requested.emit()
		_rebuild_active_modal()
	)
	v.add_child(b_aud)

	var b_sav: Button = _make_button("GUARDAR PARTIDA", COL_BRASS_BRIGHT)
	b_sav.pressed.connect(func() -> void: save_requested.emit())
	v.add_child(b_sav)

	var b_new: Button = _make_button("REINICIAR PARTIDA", COL_CRIMSON)
	b_new.pressed.connect(func() -> void:
		close_modal()
		new_game_requested.emit()
	)
	v.add_child(b_new)


func _build_gameover_modal() -> void:
	var v: VBoxContainer = _make_modal_frame("EL TALLER HA CAÍDO", COL_CRIMSON, 480, false)
	v.add_child(_make_label("La horda del eclipse rompió las defensas el Día %d." % GameState.day, 15, COL_CREAM))
	v.add_child(_make_label("Zombis abatidos totales: %d · Reparaciones: %d" % [
		int(GameState.stats.get("zombies_killed", 0)),
		int(GameState.stats.get("repairs_done", 0)),
	], 13, COL_MUTED))
	var b_retry: Button = _make_button("REINTENTAR", COL_BRASS_BRIGHT)
	b_retry.custom_minimum_size = Vector2(0, 44)
	b_retry.pressed.connect(func() -> void:
		close_modal()
		new_game_requested.emit()
	)
	v.add_child(b_retry)
