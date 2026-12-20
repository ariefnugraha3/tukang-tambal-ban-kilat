class_name SpecialMinigameOverlay
extends Control

## SpecialMinigameOverlay: 5 minigame komedi unik & taktil di area BottomThumbDock
## untuk kendaraan absurd spesial (V08..V12):
## - V08 train_bolts   : Kereta Api Nyasar — ketok 5 paku rel yang loncat-loncat!
## - V09 heli_rotor    : Helikopter Bos — kunci 3 baut baling-baling saat lewat zona emas!
## - V10 drone_tape    : Drone Paket COD — tempel 5 lakban di drone yang goyang-goyang!
## - V11 plane_launch  : Pesawat Nyangkut — pompa & engkol bergantian, lalu LEPAS LANDAS!
## - V12 ship_leaks    : Kapal Bocor di Kali — sumbat 5 air mancur lambung pakai ban dalam!

signal minigame_completed(vehicle_id: String, perfect_bonus: bool)
signal minigame_failed(vehicle_id: String)

class MinigameCanvas:
	extends Control

	var owner_overlay: SpecialMinigameOverlay = null

	func _draw() -> void:
		if owner_overlay != null:
			owner_overlay._draw_minigame_canvas(self)


const MINIGAME_DURATION_SEC: float = 16.0
const TRAIN_TARGET_HITS: int = 5
const HELI_TARGET_LOCKS: int = 3
const DRONE_TARGET_TAPES: int = 5
const PLANE_TARGET_STROKES: int = 8
const SHIP_TARGET_PLUGS: int = 5

const HELI_ZONE_HALF_RAD: float = 0.48

var vehicle_id: String = ""
var minigame_kind: String = ""
var _accent_col: Color = Palette.UI_AMBER
var _is_running: bool = false
var _time_left: float = MINIGAME_DURATION_SEC
var _anim_t: float = 0.0
var _mistakes: int = 0
var _feedback_text: String = ""
var _feedback_col: Color = Palette.UI_ESPRESSO
var _feedback_t: float = 0.0
var _rng := RandomNumberGenerator.new()

# UI nodes
var _card: PanelContainer = null
var _title_lbl: Label = null
var _subtitle_lbl: Label = null
var _progress_lbl: Label = null
var _timer_bar: ProgressBar = null
var _canvas: MinigameCanvas = null
var _action_row: HBoxContainer = null
var _btn_left: Button = null
var _btn_right: Button = null
var _btn_center: Button = null

# --- Train ("train_bolts") state ---
var _train_hits: int = 0
var _train_active_slot: int = 1
var _train_pop_phase: float = 0.0
var _train_mallet_slot: int = -1
var _train_mallet_t: float = 0.0
var _train_shake_t: float = 0.0

# --- Heli ("heli_rotor") state ---
var _heli_locks: int = 0
var _heli_angle: float = 0.0
var _heli_bolt_angles: Array[float] = [0.0, 2.094, 4.188]
var _heli_bolt_locked: Array[bool] = [false, false, false]
var _heli_miss_cd: float = 0.0
var _heli_hit_flash: float = 0.0

# --- Drone ("drone_tape") state ---
var _drone_tapes: int = 0
var _drone_crack_offsets: Array[Vector2] = [
	Vector2(-92.0, -54.0),
	Vector2(92.0, -54.0),
	Vector2(-92.0, 26.0),
	Vector2(92.0, 26.0),
	Vector2(24.0, 62.0), # Sudut atas dus COD supaya tulisan COD tetap terbaca!
]
var _drone_crack_fixed: Array[bool] = [false, false, false, false, false]
var _drone_offset: Vector2 = Vector2.ZERO
var _drone_bump: Vector2 = Vector2.ZERO

# --- Plane ("plane_launch") state ---
var _plane_strokes: int = 0
var _plane_expect_left: bool = true
var _plane_ready_launch: bool = false
var _plane_prop_angle: float = 0.0
var _plane_cough_t: float = 0.0

# --- Ship ("ship_leaks") state ---
var _ship_plugs: int = 0
var _ship_wave: int = 1
var _ship_flood: float = 0.0
var _ship_leak_norm_pos: Array[Vector2] = [
	Vector2(0.24, 0.44),
	Vector2(0.72, 0.42),
	Vector2(0.38, 0.56),
	Vector2(0.60, 0.58),
	Vector2(0.50, 0.38),
]
var _ship_leak_active: Array[bool] = [false, false, false, false, false]
var _ship_leak_plugged: Array[bool] = [false, false, false, false, false]

# Cached StyleBoxes
var _sb_card: StyleBoxFlat = null
var _sb_canvas_bg: StyleBoxFlat = null
var _sb_bar_bg: StyleBoxFlat = null
var _sb_bar_fill: StyleBoxFlat = null


func _ready() -> void:
	theme = Palette.ui_theme()
	_rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_STOP
	_build_ui()
	visible = false
	set_process(false)


func _build_ui() -> void:
	_sb_card = StyleBoxFlat.new()
	_sb_card.bg_color = Palette.UI_CREAM_CARD
	_sb_card.border_color = Palette.UI_WALNUT_BORDER
	_sb_card.set_border_width_all(3)
	_sb_card.border_width_bottom = 6
	_sb_card.set_corner_radius_all(20)
	_sb_card.set_content_margin_all(12)

	_sb_canvas_bg = StyleBoxFlat.new()
	_sb_canvas_bg.bg_color = Palette.UI_CREAM_INSET
	_sb_canvas_bg.border_color = Palette.UI_INSET_BORDER
	_sb_canvas_bg.set_border_width_all(2)
	_sb_canvas_bg.set_corner_radius_all(16)

	_sb_bar_bg = StyleBoxFlat.new()
	_sb_bar_bg.bg_color = Color("3E2D22")
	_sb_bar_bg.set_corner_radius_all(6)

	_sb_bar_fill = StyleBoxFlat.new()
	_sb_bar_fill.bg_color = Palette.UI_EMERALD
	_sb_bar_fill.set_corner_radius_all(5)

	var bg_tint := ColorRect.new()
	bg_tint.color = Color("D2BC9B")
	bg_tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bg_tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg_tint)

	var margin := MarginContainer.new()
	margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	margin.add_theme_constant_override("margin_left", 10)
	margin.add_theme_constant_override("margin_right", 10)
	margin.add_theme_constant_override("margin_top", 8)
	margin.add_theme_constant_override("margin_bottom", 10)
	add_child(margin)

	_card = PanelContainer.new()
	_card.name = "SpecialMinigameCard"
	_card.add_theme_stylebox_override("panel", _sb_card)
	margin.add_child(_card)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	_card.add_child(vb)

	# Header: Judul komedi + counter progres
	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 8)
	vb.add_child(hdr)

	var title_vb := VBoxContainer.new()
	title_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_vb.add_theme_constant_override("separation", -2)
	hdr.add_child(title_vb)

	_title_lbl = Label.new()
	_title_lbl.name = "SpecialTitleLabel"
	_title_lbl.add_theme_font_override("font", Palette.font_display())
	_title_lbl.add_theme_font_size_override("font_size", 21)
	_title_lbl.add_theme_color_override("font_color", Palette.UI_ESPRESSO)
	title_vb.add_child(_title_lbl)

	_subtitle_lbl = Label.new()
	_subtitle_lbl.name = "SpecialSubtitleLabel"
	_subtitle_lbl.add_theme_font_override("font", Palette.font_medium())
	_subtitle_lbl.add_theme_font_size_override("font_size", 12)
	_subtitle_lbl.add_theme_color_override("font_color", Palette.UI_MUTED_INK)
	title_vb.add_child(_subtitle_lbl)

	var prog_pill := PanelContainer.new()
	var pp_sb := StyleBoxFlat.new()
	pp_sb.bg_color = Palette.UI_HONEY_TINT
	pp_sb.border_color = Palette.UI_WALNUT_BORDER
	pp_sb.set_border_width_all(2)
	pp_sb.set_corner_radius_all(12)
	pp_sb.content_margin_left = 10
	pp_sb.content_margin_right = 10
	pp_sb.content_margin_top = 4
	pp_sb.content_margin_bottom = 4
	prog_pill.add_theme_stylebox_override("panel", pp_sb)
	prog_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	hdr.add_child(prog_pill)

	_progress_lbl = Label.new()
	_progress_lbl.name = "SpecialProgressLabel"
	_progress_lbl.text = "0 / 5"
	_progress_lbl.add_theme_font_override("font", Palette.font_display())
	_progress_lbl.add_theme_font_size_override("font_size", 17)
	_progress_lbl.add_theme_color_override("font_color", Palette.UI_ESPRESSO)
	prog_pill.add_child(_progress_lbl)

	# Bar waktu minigame
	_timer_bar = ProgressBar.new()
	_timer_bar.name = "SpecialTimerBar"
	_timer_bar.show_percentage = false
	_timer_bar.custom_minimum_size = Vector2(0, 11)
	_timer_bar.max_value = MINIGAME_DURATION_SEC
	_timer_bar.value = MINIGAME_DURATION_SEC
	_timer_bar.add_theme_stylebox_override("background", _sb_bar_bg)
	_timer_bar.add_theme_stylebox_override("fill", _sb_bar_fill)
	vb.add_child(_timer_bar)

	# Arena interaktif utama (custom _draw + direct touch/click)
	_canvas = MinigameCanvas.new()
	_canvas.name = "SpecialCanvas"
	_canvas.owner_overlay = self
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.custom_minimum_size = Vector2(0, 220)
	_canvas.clip_contents = true
	_canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	_canvas.gui_input.connect(_on_canvas_gui_input)
	vb.add_child(_canvas)

	# Baris tombol bawah (dipakai Heli KUNCI! & Plane POMPA / ENGKOL / LEPAS LANDAS!)
	_action_row = HBoxContainer.new()
	_action_row.name = "SpecialActionRow"
	_action_row.add_theme_constant_override("separation", 10)
	_action_row.visible = false
	vb.add_child(_action_row)

	_btn_left = _make_action_button("POMPA", Palette.UI_EMERALD, Palette.UI_EMERALD_DARK, Palette.FLOUR_WHITE)
	_btn_left.name = "SpecialLeftBtn"
	_btn_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_left.pressed.connect(func() -> void: _on_plane_button_pressed(true))
	_action_row.add_child(_btn_left)

	_btn_center = _make_action_button("KUNCI!", Palette.UI_AMBER, Palette.UI_AMBER_DARK, Palette.UI_ESPRESSO)
	_btn_center.name = "SpecialCenterBtn"
	_btn_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_center.pressed.connect(_on_center_button_pressed)
	_action_row.add_child(_btn_center)

	_btn_right = _make_action_button("ENGKOL", Palette.UI_CORAL, Palette.UI_CORAL_DARK, Palette.FLOUR_WHITE)
	_btn_right.name = "SpecialRightBtn"
	_btn_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_right.pressed.connect(func() -> void: _on_plane_button_pressed(false))
	_action_row.add_child(_btn_right)


func _make_action_button(txt: String, bg: Color, lip: Color, ink: Color) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(96, 58)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_override("font", Palette.font_display())
	btn.add_theme_font_size_override("font_size", 20)
	btn.add_theme_color_override("font_color", ink)
	btn.add_theme_color_override("font_hover_color", ink)
	btn.add_theme_color_override("font_pressed_color", ink)
	btn.add_theme_color_override("font_focus_color", ink)
	btn.add_theme_stylebox_override("normal", _make_btn_sb(bg, lip, 5))
	btn.add_theme_stylebox_override("hover", _make_btn_sb(bg.lightened(0.05), lip, 5))
	btn.add_theme_stylebox_override("focus", _make_btn_sb(bg, lip, 5))
	btn.add_theme_stylebox_override("pressed", _make_btn_sb(bg.darkened(0.08), lip, 2))
	return btn


func _make_btn_sb(bg: Color, lip: Color, bottom_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = lip
	sb.set_border_width_all(2)
	sb.border_width_bottom = bottom_w
	sb.set_corner_radius_all(16)
	sb.set_content_margin_all(8)
	return sb


func setup(cfg: Dictionary) -> void:
	vehicle_id = str(cfg.get("id", "V08"))
	minigame_kind = str(cfg.get("minigame", "train_bolts"))
	_accent_col = Color(str(cfg.get("accent_hex", "E8A444")))
	_is_running = true
	_time_left = MINIGAME_DURATION_SEC
	_anim_t = 0.0
	_mistakes = 0
	_feedback_text = ""
	_feedback_t = 0.0

	_title_lbl.text = str(cfg.get("callout", "EVENT SPESIAL!"))
	_subtitle_lbl.text = str(cfg.get("subtitle", "Ayo bereskan!"))
	_sb_card.border_color = _accent_col.darkened(0.28)
	_timer_bar.max_value = MINIGAME_DURATION_SEC
	_timer_bar.value = MINIGAME_DURATION_SEC

	_action_row.visible = false
	_btn_left.visible = false
	_btn_right.visible = false
	_btn_center.visible = false

	match minigame_kind:
		"train_bolts":
			_train_hits = 0
			_train_active_slot = _rng.randi_range(0, 3)
			_train_pop_phase = 0.0
			_train_mallet_slot = -1
			_train_mallet_t = 0.0
			_train_shake_t = 0.0
			_update_progress(0, TRAIN_TARGET_HITS)
		"heli_rotor":
			_heli_locks = 0
			_heli_angle = 0.0
			_heli_bolt_angles = [0.0, TAU / 3.0, TAU * 2.0 / 3.0]
			_heli_bolt_locked = [false, false, false]
			_heli_miss_cd = 0.0
			_heli_hit_flash = 0.0
			_action_row.visible = true
			_btn_center.visible = true
			_btn_center.text = "KUNCI BAUT!"
			_btn_center.add_theme_stylebox_override("normal", _make_btn_sb(Palette.UI_AMBER, Palette.UI_AMBER_DARK, 5))
			_update_progress(0, HELI_TARGET_LOCKS)
		"drone_tape":
			_drone_tapes = 0
			_drone_crack_fixed = [false, false, false, false, false]
			_drone_offset = Vector2.ZERO
			_drone_bump = Vector2.ZERO
			_update_progress(0, DRONE_TARGET_TAPES)
		"plane_launch":
			_plane_strokes = 0
			_plane_expect_left = true
			_plane_ready_launch = false
			_plane_prop_angle = 0.0
			_plane_cough_t = 0.0
			_action_row.visible = true
			_btn_left.visible = true
			_btn_right.visible = true
			_refresh_plane_buttons()
			_update_progress(0, PLANE_TARGET_STROKES + 1)
		"ship_leaks":
			_ship_plugs = 0
			_ship_wave = 1
			_ship_flood = 0.0
			_ship_leak_active = [true, true, false, false, false]
			_ship_leak_plugged = [false, false, false, false, false]
			_update_progress(0, SHIP_TARGET_PLUGS)

	visible = true
	set_process(true)
	_canvas.queue_redraw()


func deactivate() -> void:
	_is_running = false
	visible = false
	set_process(false)


func is_running() -> bool:
	return _is_running


func _update_progress(cur: int, total: int) -> void:
	_progress_lbl.text = "%d / %d" % [cur, total]


func _show_feedback(txt: String, col: Color) -> void:
	_feedback_text = txt
	_feedback_col = col
	_feedback_t = 0.65


func _finish_success() -> void:
	if not _is_running:
		return
	var perfect: bool = (_mistakes == 0)
	var vid: String = vehicle_id
	deactivate()
	minigame_completed.emit(vid, perfect)


func _finish_fail() -> void:
	if not _is_running:
		return
	var vid: String = vehicle_id
	deactivate()
	minigame_failed.emit(vid)


func _process(delta: float) -> void:
	if not _is_running:
		return
	_anim_t += delta
	_time_left = maxf(0.0, _time_left - delta)
	_timer_bar.value = _time_left
	if _time_left <= 4.0:
		_sb_bar_fill.bg_color = Palette.UI_CORAL
	elif _time_left <= 8.0:
		_sb_bar_fill.bg_color = Palette.UI_AMBER
	else:
		_sb_bar_fill.bg_color = Palette.UI_EMERALD

	if _feedback_t > 0.0:
		_feedback_t = maxf(0.0, _feedback_t - delta)

	match minigame_kind:
		"train_bolts":
			_train_pop_phase += delta * 6.0
			_train_mallet_t = maxf(0.0, _train_mallet_t - delta)
			_train_shake_t = maxf(0.0, _train_shake_t - delta)
		"heli_rotor":
			var spd: float = 2.15 + float(_heli_locks) * 0.55
			_heli_angle = wrapf(_heli_angle + delta * spd, 0.0, TAU)
			_heli_miss_cd = maxf(0.0, _heli_miss_cd - delta)
			_heli_hit_flash = maxf(0.0, _heli_hit_flash - delta)
		"drone_tape":
			var reduced: bool = GameManager != null and GameManager.is_reduced_motion()
			if not reduced:
				_drone_offset = Vector2(sin(_anim_t * 2.1) * 34.0, cos(_anim_t * 3.1) * 18.0)
			else:
				_drone_offset = Vector2.ZERO
			_drone_bump = _drone_bump.lerp(Vector2.ZERO, minf(1.0, delta * 12.0))
		"plane_launch":
			var p_spd: float = 5.0 + float(_plane_strokes) * 2.6 + (10.0 if _plane_ready_launch else 0.0)
			_plane_prop_angle = wrapf(_plane_prop_angle + delta * p_spd, 0.0, TAU)
			_plane_cough_t = maxf(0.0, _plane_cough_t - delta)
		"ship_leaks":
			var active_open: int = 0
			for i: int in 5:
				if _ship_leak_active[i] and not _ship_leak_plugged[i]:
					active_open += 1
			_ship_flood = clampf(_ship_flood + float(active_open) * 0.022 * delta, 0.0, 1.0)
			if _ship_flood >= 1.0:
				_finish_fail()
				return

	if _time_left <= 0.0:
		_finish_fail()
		return

	_canvas.queue_redraw()


# --- Input Routing ---

func _on_canvas_gui_input(event: InputEvent) -> void:
	if not _is_running:
		return
	var tap_pos := Vector2(-1.0, -1.0)
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		tap_pos = (event as InputEventScreenTouch).position
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			tap_pos = mb.position
	if tap_pos.x < 0.0:
		return
	_canvas.accept_event()

	match minigame_kind:
		"train_bolts":
			_handle_train_tap(tap_pos)
		"heli_rotor":
			_on_center_button_pressed()
		"drone_tape":
			_handle_drone_tap(tap_pos)
		"ship_leaks":
			_handle_ship_tap(tap_pos)


func _train_slot_pos(slot_idx: int) -> Vector2:
	var w: float = maxf(240.0, _canvas.size.x)
	var h: float = maxf(180.0, _canvas.size.y)
	var pad_x: float = w * 0.14
	var span_x: float = w - pad_x * 2.0
	return Vector2(pad_x + span_x * float(slot_idx) / 3.0, h * 0.56)


func _handle_train_tap(pos: Vector2) -> void:
	var best_slot: int = -1
	var best_d: float = 9999.0
	for i: int in 4:
		var sp: Vector2 = _train_slot_pos(i)
		var d: float = pos.distance_to(sp - Vector2(0.0, 18.0))
		if d < best_d:
			best_d = d
			best_slot = i
	if best_slot == _train_active_slot and best_d <= 86.0:
		_hit_train_active_slot()
	else:
		_mistakes += 1
		_train_shake_t = 0.25
		_show_feedback("MELESET!", Palette.UI_CORAL)
		if AudioManager != null:
			AudioManager.play_sfx("ui_click", 0.65)


func _hit_train_active_slot() -> void:
	_train_mallet_slot = _train_active_slot
	_train_mallet_t = 0.24
	_train_hits += 1
	if AudioManager != null:
		AudioManager.play_sfx("metal_clang", 0.95 + float(_train_hits) * 0.08)
	if GameManager != null:
		GameManager.vibrate_ms(30)
	var shouts: Array[String] = ["KLANG!", "DUK!", "PEYOT!", "JEBRET!", "AMAN BOS!"]
	_show_feedback(shouts[mini(_train_hits - 1, shouts.size() - 1)], Palette.UI_EMERALD_DARK)
	_update_progress(_train_hits, TRAIN_TARGET_HITS)
	if _train_hits >= TRAIN_TARGET_HITS:
		_finish_success()
		return
	var next_s: int = _train_active_slot
	while next_s == _train_active_slot:
		next_s = _rng.randi_range(0, 3)
	_train_active_slot = next_s
	_train_pop_phase = 0.0


func _on_center_button_pressed() -> void:
	if not _is_running:
		return
	if minigame_kind == "plane_launch" and _plane_ready_launch:
		if AudioManager != null:
			AudioManager.play_sfx("plane_zoom", 1.15)
		if GameManager != null:
			GameManager.vibrate_ms(60)
		_finish_success()
		return
	if minigame_kind != "heli_rotor":
		return
	if _heli_miss_cd > 0.0:
		return

	var target_ang: float = PI * 0.5
	var caught_idx: int = -1
	for i: int in 3:
		if _heli_bolt_locked[i]:
			continue
		var cur_ang: float = wrapf(_heli_angle + _heli_bolt_angles[i], 0.0, TAU)
		var diff: float = absf(angle_difference(cur_ang, target_ang))
		if diff <= HELI_ZONE_HALF_RAD:
			caught_idx = i
			break

	if caught_idx != -1:
		_heli_bolt_locked[caught_idx] = true
		_heli_locks += 1
		_heli_hit_flash = 0.25
		if AudioManager != null:
			AudioManager.play_sfx("wrench_tap", 1.05 + float(_heli_locks) * 0.14)
		if GameManager != null:
			GameManager.vibrate_ms(35)
		_show_feedback("KLEK! MANTAP!" if _heli_locks < HELI_TARGET_LOCKS else "KIPAS AMAN!", Palette.UI_EMERALD_DARK)
		_update_progress(_heli_locks, HELI_TARGET_LOCKS)
		if _heli_locks >= HELI_TARGET_LOCKS:
			_finish_success()
	else:
		_mistakes += 1
		_heli_miss_cd = 0.24
		_show_feedback("KECEPETAN!", Palette.UI_CORAL)
		if AudioManager != null:
			AudioManager.play_sfx("ui_click", 0.6)


func _drone_crack_screen_pos(idx: int) -> Vector2:
	var c: Vector2 = _canvas.size * 0.5 + _drone_offset + _drone_bump
	var sc: float = clampf(minf(_canvas.size.x / 360.0, _canvas.size.y / 220.0), 0.72, 1.15)
	return c + _drone_crack_offsets[idx] * sc


func _handle_drone_tap(pos: Vector2) -> void:
	for i: int in 5:
		if _drone_crack_fixed[i]:
			continue
		var cp: Vector2 = _drone_crack_screen_pos(i)
		if pos.distance_to(cp) <= 44.0:
			_fix_drone_crack(i)
			return
	_mistakes += 1
	_show_feedback("MELESET!", Palette.UI_CORAL)
	if AudioManager != null:
		AudioManager.play_sfx("ui_click", 0.7)


func _fix_drone_crack(idx: int) -> void:
	_drone_crack_fixed[idx] = true
	_drone_tapes += 1
	_drone_bump = Vector2(_rng.randf_range(-16.0, 16.0), _rng.randf_range(-10.0, 10.0))
	if AudioManager != null:
		AudioManager.play_sfx("tape_slap", 0.92 + float(_drone_tapes) * 0.07)
	if GameManager != null:
		GameManager.vibrate_ms(26)
	_show_feedback("COD AMAN!" if idx == 4 else "SRAAAK! PLAK!", Palette.UI_EMERALD_DARK)
	_update_progress(_drone_tapes, DRONE_TARGET_TAPES)
	if _drone_tapes >= DRONE_TARGET_TAPES:
		_finish_success()


func _refresh_plane_buttons() -> void:
	if _plane_ready_launch:
		_btn_left.visible = false
		_btn_right.visible = false
		_btn_center.visible = true
		_btn_center.text = "LEPAS LANDAS!"
		_btn_center.add_theme_stylebox_override("normal", _make_btn_sb(Palette.UI_AMBER, Palette.UI_AMBER_DARK, 6))
		return
	_btn_center.visible = false
	_btn_left.visible = true
	_btn_right.visible = true
	_btn_left.text = ">> POMPA <<" if _plane_expect_left else "POMPA"
	_btn_right.text = "ENGKOL" if _plane_expect_left else ">> ENGKOL <<"
	var l_ink: Color = Palette.FLOUR_WHITE if _plane_expect_left else Palette.UI_ESPRESSO
	var r_ink: Color = Palette.UI_ESPRESSO if _plane_expect_left else Palette.FLOUR_WHITE
	_btn_left.add_theme_color_override("font_color", l_ink)
	_btn_left.add_theme_color_override("font_hover_color", l_ink)
	_btn_left.add_theme_color_override("font_pressed_color", l_ink)
	_btn_left.add_theme_color_override("font_focus_color", l_ink)
	_btn_right.add_theme_color_override("font_color", r_ink)
	_btn_right.add_theme_color_override("font_hover_color", r_ink)
	_btn_right.add_theme_color_override("font_pressed_color", r_ink)
	_btn_right.add_theme_color_override("font_focus_color", r_ink)
	_btn_left.add_theme_stylebox_override("normal", _make_btn_sb(Palette.UI_EMERALD if _plane_expect_left else Palette.UI_SAND_BTN, Palette.UI_EMERALD_DARK if _plane_expect_left else Palette.UI_SAND_LIP, 5))
	_btn_right.add_theme_stylebox_override("normal", _make_btn_sb(Palette.UI_SAND_BTN if _plane_expect_left else Palette.UI_CORAL, Palette.UI_SAND_LIP if _plane_expect_left else Palette.UI_CORAL_DARK, 5))


func _on_plane_button_pressed(is_left: bool) -> void:
	if not _is_running or minigame_kind != "plane_launch" or _plane_ready_launch:
		return
	if is_left == _plane_expect_left:
		_plane_strokes += 1
		_plane_expect_left = not _plane_expect_left
		if AudioManager != null:
			AudioManager.play_sfx("pump_tick", 0.90 + float(_plane_strokes) * 0.08)
		if GameManager != null:
			GameManager.vibrate_ms(22)
		_show_feedback("BREM!" if is_left else "BRUM!", Palette.UI_EMERALD_DARK)
		_update_progress(_plane_strokes, PLANE_TARGET_STROKES + 1)
		if _plane_strokes >= PLANE_TARGET_STROKES:
			_plane_ready_launch = true
			_show_feedback("SIAP TERBANG!", Palette.UI_AMBER_DARK)
		_refresh_plane_buttons()
	else:
		_mistakes += 1
		_plane_cough_t = 0.28
		_show_feedback("UHUK! SALAH!", Palette.UI_CORAL)
		if AudioManager != null:
			AudioManager.play_sfx("ui_click", 0.6)


func _ship_leak_screen_pos(idx: int) -> Vector2:
	var n: Vector2 = _ship_leak_norm_pos[idx]
	return Vector2(n.x * _canvas.size.x, n.y * _canvas.size.y)


func _handle_ship_tap(pos: Vector2) -> void:
	for i: int in 5:
		if not _ship_leak_active[i] or _ship_leak_plugged[i]:
			continue
		if pos.distance_to(_ship_leak_screen_pos(i)) <= 46.0:
			_plug_ship_leak(i)
			return
	_mistakes += 1
	_show_feedback("BYUR! MELESET!", Palette.UI_CORAL)
	if AudioManager != null:
		AudioManager.play_sfx("ui_click", 0.65)


func _plug_ship_leak(idx: int) -> void:
	_ship_leak_plugged[idx] = true
	_ship_plugs += 1
	_ship_flood = maxf(0.0, _ship_flood - 0.14)
	if AudioManager != null:
		AudioManager.play_sfx("water_plug", 0.90 + float(_ship_plugs) * 0.08)
	if GameManager != null:
		GameManager.vibrate_ms(32)
	_show_feedback("PLOP! MAMPET!", Palette.UI_EMERALD_DARK)
	_update_progress(_ship_plugs, SHIP_TARGET_PLUGS)
	if _ship_wave == 1 and _ship_plugs >= 2:
		_ship_wave = 2
		for w2: int in [2, 3, 4]:
			_ship_leak_active[w2] = true
		_show_feedback("BOCOR LAGI!!", Palette.UI_CORAL)
		if AudioManager != null:
			AudioManager.play_sfx("ship_horn", 1.25, -5.0)
	elif _ship_plugs >= SHIP_TARGET_PLUGS:
		_finish_success()


# --- Custom Procedural Comedy Drawing ---

func _draw_minigame_canvas(c: Control) -> void:
	var w: float = c.size.x
	var h: float = c.size.y
	if w < 40.0 or h < 40.0:
		return
	c.draw_style_box(_sb_canvas_bg, Rect2(Vector2.ZERO, c.size))

	match minigame_kind:
		"train_bolts":
			_draw_train_canvas(c, w, h)
		"heli_rotor":
			_draw_heli_canvas(c, w, h)
		"drone_tape":
			_draw_drone_canvas(c, w, h)
		"plane_launch":
			_draw_plane_canvas(c, w, h)
		"ship_leaks":
			_draw_ship_canvas(c, w, h)

	if _feedback_t > 0.0 and not _feedback_text.is_empty():
		var f: Font = Palette.font_display()
		var fsz: int = 24
		var t_sz: Vector2 = f.get_string_size(_feedback_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz)
		var fy: float = 34.0 - (0.65 - _feedback_t) * 18.0
		var fp := Vector2((w - t_sz.x) * 0.5, fy)
		c.draw_string_outline(f, fp, _feedback_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, 6, Palette.FLOUR_WHITE)
		c.draw_string(f, fp, _feedback_text, HORIZONTAL_ALIGNMENT_LEFT, -1, fsz, _feedback_col)


func _draw_train_canvas(c: Control, w: float, h: float) -> void:
	var shake_x: float = sin(_anim_t * 50.0) * 6.0 if _train_shake_t > 0.0 else 0.0
	var track_y: float = h * 0.62
	# Bantalan rel kayu
	for t_i: int in 9:
		var tx: float = (w / 9.0) * float(t_i) + 12.0 + shake_x
		c.draw_rect(Rect2(tx, track_y - 16.0, 22.0, 44.0), Palette.CARAMEL)
	# Rel besi ganda
	c.draw_rect(Rect2(10.0 + shake_x, track_y - 14.0, w - 20.0, 9.0), Palette.STEEL_GRAY)
	c.draw_rect(Rect2(10.0 + shake_x, track_y + 12.0, w - 20.0, 9.0), Palette.STEEL_GRAY)

	# 4 lubang paku rel; 1 paku loncat-loncat minta diketok!
	for i: int in 4:
		var sp: Vector2 = _train_slot_pos(i) + Vector2(shake_x, 0.0)
		var is_act: bool = (i == _train_active_slot)
		c.draw_circle(sp, 26.0, Color("4A3528"))
		if is_act:
			var bounce: float = absf(sin(_train_pop_phase)) * 22.0
			var pulse_r: float = 34.0 + sin(_anim_t * 14.0) * 5.0
			c.draw_arc(sp - Vector2(0.0, 14.0 + bounce), pulse_r, 0.0, TAU, 20, Palette.ACCENT_GOLD, 4.0, true)
			# Baut/paku rel emas raksasa loncat!
			var bp := sp - Vector2(0.0, 24.0 + bounce)
			c.draw_rect(Rect2(bp.x - 10.0, bp.y, 20.0, 32.0 + bounce * 0.6), Palette.STEEL_GRAY)
			c.draw_rect(Rect2(bp.x - 21.0, bp.y - 16.0, 42.0, 20.0), Palette.UI_AMBER)
			c.draw_rect(Rect2(bp.x - 21.0, bp.y - 16.0, 42.0, 20.0), Palette.UI_ESPRESSO, false, 3.0)
			# Label "GETOK!" beroutline kontras
			var f: Font = Palette.font_display()
			var gt: String = "GETOK!"
			var g_sz: Vector2 = f.get_string_size(gt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14)
			var gp := bp + Vector2(-g_sz.x * 0.5, -24.0)
			c.draw_string_outline(f, gp, gt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, 4, Palette.FLOUR_WHITE)
			c.draw_string(f, gp, gt, HORIZONTAL_ALIGNMENT_LEFT, -1, 14, Palette.UI_CORAL)
		else:
			c.draw_circle(sp, 11.0, Palette.CHROME_WARM)

	# Animasi palu karet raksasa memukul
	if _train_mallet_t > 0.0 and _train_mallet_slot >= 0:
		var mp: Vector2 = _train_slot_pos(_train_mallet_slot) + Vector2(20.0, -34.0)
		c.draw_rect(Rect2(mp.x - 6.0, mp.y, 12.0, 44.0), Palette.CARAMEL)
		c.draw_rect(Rect2(mp.x - 30.0, mp.y - 20.0, 48.0, 26.0), Palette.UI_CORAL)


func _draw_heli_canvas(c: Control, w: float, h: float) -> void:
	var ctr := Vector2(w * 0.5, h * 0.52)
	var rad: float = minf(w, h) * 0.38
	# Cincin track + zona emas di bawah (PI * 0.5) + panah kecil penunjuk target
	c.draw_arc(ctr, rad, 0.0, TAU, 36, Color("C9B396"), 16.0, true)
	c.draw_arc(ctr, rad, PI * 0.5 - HELI_ZONE_HALF_RAD, PI * 0.5 + HELI_ZONE_HALF_RAD, 20, Palette.ACCENT_GOLD if _heli_hit_flash <= 0.0 else Palette.UI_EMERALD, 22.0, true)
	var arrow_tip := ctr + Vector2(0.0, rad - 18.0)
	var arrow_pts := PackedVector2Array([arrow_tip, arrow_tip + Vector2(-10.0, -14.0), arrow_tip + Vector2(10.0, -14.0)])
	c.draw_colored_polygon(arrow_pts, Palette.UI_AMBER_DARK)
	c.draw_circle(ctr, 24.0, Palette.STEEL_GRAY)
	c.draw_circle(ctr, 24.0, Palette.UI_WALNUT_BORDER, false, 3.0)

	# 3 bilah baling-baling berputar
	for i: int in 3:
		var ang: float = wrapf(_heli_angle + _heli_bolt_angles[i], 0.0, TAU)
		var tip: Vector2 = ctr + Vector2(cos(ang), sin(ang)) * rad
		var locked: bool = _heli_bolt_locked[i]
		c.draw_line(ctr, tip, Palette.UI_EMERALD if locked else Palette.RUBBER_DARK, 14.0, true)
		var bolt_col: Color = Palette.UI_EMERALD if locked else Palette.UI_CORAL
		var in_zone: bool = (not locked) and absf(angle_difference(ang, PI * 0.5)) <= HELI_ZONE_HALF_RAD
		if in_zone:
			bolt_col = Palette.BUTTER
			c.draw_circle(tip, 22.0, Color(1.0, 0.85, 0.25, 0.45))
		c.draw_circle(tip, 15.0, bolt_col)
		c.draw_circle(tip, 15.0, Palette.UI_ESPRESSO, false, 3.0)


func _draw_drone_canvas(c: Control, w: float, h: float) -> void:
	var ctr := Vector2(w * 0.5, h * 0.5) + _drone_offset + _drone_bump
	var sc: float = clampf(minf(w / 360.0, h / 220.0), 0.72, 1.15)
	# 4 lengan drone
	for i: int in 4:
		var cp: Vector2 = ctr + _drone_crack_offsets[i] * sc
		c.draw_line(ctr, cp, Palette.STEEL_GRAY, 10.0 * sc, true)
		c.draw_circle(cp, 28.0 * sc, Color(0.28, 0.24, 0.22, 0.16))
		c.draw_arc(cp, 28.0 * sc, 0.0, TAU, 16, Palette.TENT_PECEL_ORANGE, 4.0 * sc, true)
		var b_ang: float = _anim_t * 18.0 + float(i)
		c.draw_line(cp - Vector2(cos(b_ang), sin(b_ang)) * 22.0 * sc, cp + Vector2(cos(b_ang), sin(b_ang)) * 22.0 * sc, Palette.RUBBER_DARK, 4.5, true)
	# Tali & dus COD menggantung (tulisan COD di tengah-kiri agar tak tertutup titik retak)
	var box_p: Vector2 = ctr + Vector2(0.0, 74.0) * sc
	c.draw_line(ctr + Vector2(0.0, 14.0 * sc), box_p - Vector2(0.0, 18.0 * sc), Palette.DARK_BROWN, 3.0)
	c.draw_rect(Rect2(box_p - Vector2(34.0, 20.0) * sc, Vector2(68.0, 40.0) * sc), Palette.PINE)
	c.draw_rect(Rect2(box_p - Vector2(34.0, 20.0) * sc, Vector2(68.0, 40.0) * sc), Palette.DARK_BROWN, false, 3.0)
	var f: Font = Palette.font_display()
	var cod_sz: Vector2 = f.get_string_size("COD", HORIZONTAL_ALIGNMENT_LEFT, -1, int(17.0 * sc))
	var cod_p := box_p + Vector2(-cod_sz.x * 0.5 - 8.0 * sc, 6.0 * sc)
	c.draw_string_outline(f, cod_p, "COD", HORIZONTAL_ALIGNMENT_LEFT, -1, int(17.0 * sc), 4, Palette.FLOUR_WHITE)
	c.draw_string(f, cod_p, "COD", HORIZONTAL_ALIGNMENT_LEFT, -1, int(17.0 * sc), Palette.TENT_BAJA_RED)
	# Bodi tengah drone + mata panik
	c.draw_rect(Rect2(ctr - Vector2(38.0, 22.0) * sc, Vector2(76.0, 44.0) * sc), Palette.RUBBER_DARK)
	c.draw_circle(ctr + Vector2(-14.0, 0.0) * sc, 9.0 * sc, Palette.FLOUR_WHITE)
	c.draw_circle(ctr + Vector2(14.0, 0.0) * sc, 9.0 * sc, Palette.FLOUR_WHITE)
	c.draw_circle(ctr + Vector2(-14.0, 0.0) * sc, 4.5 * sc, Palette.OJOL_GREEN)
	c.draw_circle(ctr + Vector2(14.0, 0.0) * sc, 4.5 * sc, Palette.TENT_BAJA_RED)

	# Titik retak berkedip (merah/amber) ATAU lakban putih silang jika sudah ditambal!
	for i: int in 5:
		var pt: Vector2 = _drone_crack_screen_pos(i)
		if _drone_crack_fixed[i]:
			c.draw_line(pt + Vector2(-16.0, -8.0), pt + Vector2(16.0, 8.0), Color("FAF7EE"), 9.0)
			c.draw_line(pt + Vector2(-16.0, 8.0), pt + Vector2(16.0, -8.0), Color("EFE8D8"), 9.0)
		else:
			var r_pulse: float = 19.0 + sin(_anim_t * 16.0 + float(i)) * 4.0
			c.draw_circle(pt, r_pulse, Color(0.95, 0.30, 0.25, 0.85))
			c.draw_arc(pt, r_pulse + 4.0, 0.0, TAU, 16, Palette.ACCENT_GOLD, 3.0)


func _draw_plane_canvas(c: Control, w: float, h: float) -> void:
	var ctr := Vector2(w * 0.5, h * 0.45)
	var ratio: float = clampf(float(_plane_strokes) / float(PLANE_TARGET_STROKES), 0.0, 1.0)
	var jitter: Vector2 = Vector2(sin(_anim_t * 50.0) * 5.0, 0.0) if _plane_cough_t > 0.0 else Vector2.ZERO
	# Sayap & bodi pesawat kuning
	c.draw_rect(Rect2(ctr + Vector2(-115.0, -14.0) + jitter, Vector2(230.0, 28.0)), Palette.FLOUR_WHITE)
	c.draw_rect(Rect2(ctr + Vector2(-115.0, -14.0) + jitter, Vector2(230.0, 28.0)), Palette.UI_WALNUT_BORDER, false, 3.0)
	c.draw_circle(ctr + jitter, 46.0, Palette.TRUK_YELLOW)
	c.draw_circle(ctr + jitter, 46.0, Palette.UI_WALNUT_BORDER, false, 3.0)
	c.draw_circle(ctr + jitter, 20.0, Palette.TENT_BAJA_RED)
	# Baling-baling berputar makin kencang
	var p_len: float = 62.0
	var p_vec := Vector2(cos(_plane_prop_angle), sin(_plane_prop_angle)) * p_len
	c.draw_line(ctr - p_vec + jitter, ctr + p_vec + jitter, Palette.RUBBER_DARK, 10.0, true)
	c.draw_line(ctr - p_vec + jitter, ctr + p_vec + jitter, Palette.ACCENT_GOLD, 4.0, true)
	# Meteran daya mesin di bawah pesawat
	var gw: float = w - 64.0
	var gx: float = 32.0
	var gy: float = h - 38.0
	c.draw_rect(Rect2(gx, gy, gw, 20.0), Color("3E2D22"))
	var fill_col: Color = Palette.ACCENT_GOLD if _plane_ready_launch else Palette.UI_EMERALD
	c.draw_rect(Rect2(gx + 3.0, gy + 3.0, (gw - 6.0) * ratio, 14.0), fill_col)
	var f: Font = Palette.font_display()
	var pct_txt: String = "SIAP TERBANG!" if _plane_ready_launch else "MESIN %d%%" % int(round(ratio * 100.0))
	var pct_sz: Vector2 = f.get_string_size(pct_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16)
	c.draw_string(f, Vector2(gx + (gw - pct_sz.x) * 0.5, gy - 7.0), pct_txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Palette.UI_ESPRESSO)


func _draw_ship_canvas(c: Control, w: float, h: float) -> void:
	# Latar langit krem & air sungai biru mengayun di bawah kapal
	var water_top: float = h * 0.58
	c.draw_rect(Rect2(0.0, water_top, w, h - water_top), Color("6CBDD2"))
	# Gelombang putih tipis di permukaan sungai
	for wi: int in 4:
		var wx: float = fmod(_anim_t * 36.0 + float(wi) * (w * 0.28), w + 60.0) - 30.0
		c.draw_line(Vector2(wx, water_top + 8.0), Vector2(wx + 34.0, water_top + 8.0), Color("EBF9FA"), 3.5, true)

	# Cerobong belang merah-kuning + asap lucu di atas dek
	var sm_x: float = w * 0.36
	var sm_y: float = h * 0.04
	c.draw_rect(Rect2(sm_x, sm_y + 12.0, 28.0, 32.0), Palette.TENT_BAJA_RED)
	c.draw_rect(Rect2(sm_x - 2.0, sm_y + 16.0, 32.0, 10.0), Palette.ACCENT_GOLD)
	c.draw_rect(Rect2(sm_x - 2.0, sm_y + 8.0, 32.0, 8.0), Palette.RUBBER_DARK)
	c.draw_circle(Vector2(sm_x + 4.0 - fmod(_anim_t * 16.0, 18.0), sm_y - 4.0), 8.0, Palette.FLOUR_WHITE)

	# Dek kabin tingkat atas dengan jendela biru
	var cab_rect := Rect2(w * 0.31, h * 0.14, w * 0.38, h * 0.14)
	c.draw_rect(cab_rect, Palette.FLOUR_WHITE)
	c.draw_rect(cab_rect, Palette.UI_WALNUT_BORDER, false, 3.0)
	for jw: int in 3:
		c.draw_rect(Rect2(cab_rect.position.x + 14.0 + float(jw) * 44.0, cab_rect.position.y + 8.0, 30.0, 14.0), Color("68A3BA"))

	# Lambung kapal trapesium (haluan & buritan lancip lucu) + garis air merah
	var hull_pts := PackedVector2Array([
		Vector2(w * 0.08, h * 0.27),
		Vector2(w * 0.92, h * 0.27),
		Vector2(w * 0.84, h * 0.68),
		Vector2(w * 0.16, h * 0.68),
	])
	c.draw_colored_polygon(hull_pts, Palette.ENAMEL_NAVY)
	var red_pts := PackedVector2Array([
		Vector2(w * 0.135, h * 0.56),
		Vector2(w * 0.865, h * 0.56),
		Vector2(w * 0.84, h * 0.68),
		Vector2(w * 0.16, h * 0.68),
	])
	c.draw_colored_polygon(red_pts, Palette.TENT_BAJA_RED)
	if _ship_flood > 0.01:
		var top_f: float = lerpf(h * 0.68, h * 0.28, _ship_flood)
		c.draw_rect(Rect2(w * 0.18, top_f, w * 0.64, h * 0.68 - top_f), Color(0.32, 0.72, 0.88, 0.62))
	var outline_pts := PackedVector2Array([hull_pts[0], hull_pts[1], hull_pts[2], hull_pts[3], hull_pts[0]])
	c.draw_polyline(outline_pts, Palette.UI_WALNUT_BORDER, 4.0, true)
	# Jendela bundar emas (portholes)
	for px_n: float in [0.34, 0.50, 0.66]:
		c.draw_circle(Vector2(w * px_n, h * 0.34), 8.0, Palette.ACCENT_GOLD)
		c.draw_circle(Vector2(w * px_n, h * 0.34), 4.5, Color("68A3BA"))

	# 5 titik kebocoran air mancur / tambalan ban dalam!
	for i: int in 5:
		if not _ship_leak_active[i]:
			continue
		var lp: Vector2 = _ship_leak_screen_pos(i)
		if _ship_leak_plugged[i]:
			# Ban dalam hitam tambalan besar!
			c.draw_circle(lp, 20.0, Palette.RUBBER_DARK)
			c.draw_circle(lp, 8.0, Color("6B5C54"))
			c.draw_circle(lp, 20.0, Palette.UI_EMERALD, false, 3.0)
		else:
			# Semprotan air mancur biru naik ke atas
			var sp_h: float = 34.0 + absf(sin(_anim_t * 14.0 + float(i))) * 20.0
			c.draw_line(lp, lp + Vector2(-10.0, -sp_h), Color("BCEBF5"), 7.0, true)
			c.draw_line(lp, lp + Vector2(10.0, -sp_h * 0.85), Color("80D0E6"), 6.0, true)
			c.draw_circle(lp, 18.0 + sin(_anim_t * 16.0 + float(i)) * 3.0, Color("2A75A8"))
			c.draw_arc(lp, 24.0, 0.0, TAU, 16, Palette.ACCENT_GOLD, 3.0)
