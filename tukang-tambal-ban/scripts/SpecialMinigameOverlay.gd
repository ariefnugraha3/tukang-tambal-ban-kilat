class_name SpecialMinigameOverlay
extends Control

## SpecialMinigameOverlay: Lapisan UI diegetik transparan & ringkas di atas SpecialWorkbench3D
## (2 tahap cepat ~4.2-5.0 detik total untuk V08..V12, meniru gaya bersih Stage1-3 reguler!).
## Tidak memiliki timer gagal sendiri karena memakai Patience Bar kendaraan di antrean.

signal substage_completed(vehicle_id: String, stage_num: int)
signal minigame_completed(vehicle_id: String, perfect_bonus: bool)
signal mistake_occurred(vehicle_id: String, label: String)

const TRAIN_TARGET_HITS: int = 3
const HELI_TARGET_LOCKS: int = 2
const HELI_ZONE_HALF_RAD: float = 0.56
const ALT_TARGET_STROKES: int = 4
const DRONE_TARGET_TAPES: int = 3
const SHIP_TARGET_PLUGS: int = 3
const SHIP_BAIL_TAP_GAIN: float = 0.25
const SHIP_BAIL_HOLD_RATE: float = 0.58
const PLANE_LAUNCH_HOLD_RATE: float = 0.54
const PLANE_LAUNCH_TAP_BURST: float = 0.14
const PLANE_ZONE_MIN: float = 0.62
const PLANE_ZONE_MAX: float = 0.85

var special_workbench_3d: SpecialWorkbench3D = null
var workbench_rect_control: Control = null

var vehicle_id: String = ""
var current_stage_num: int = 1
var minigame_kind: String = ""
var _config: Dictionary = {}
var _accent_col: Color = Palette.UI_AMBER
var _is_running: bool = false
var _anim_t: float = 0.0
var _mistakes: int = 0
var _feedback_t: float = 0.0
var _freeze_t: float = 0.0
var _rng := RandomNumberGenerator.new()

# UI nodes (minimal floating diegetic HUD)
var _stage_pill_panel: PanelContainer = null
var _stage_pill_lbl: Label = null
var _title_lbl: Label = null
var _progress_lbl: Label = null
var _feedback_lbl: Label = null
var _target_badge: Label = null
var _hint_lbl: Label = null
var _hit_layer: Control = null
var _action_row: HBoxContainer = null
var _btn_left: Button = null
var _btn_right: Button = null
var _btn_center: Button = null
var _center_hold_active: bool = false
var _center_hold_elapsed: float = 0.0
var _throttle_dragging: bool = false
var _drag_start_y: float = 0.0
var _drag_start_power: float = 0.0

# --- Shared timing-bar state (train_steam, drone_cod) ---
var _bar_cursor: float = 0.10
var _bar_dir: float = 1.0
var _bar_speed: float = 1.05
var _bar_green_half: float = 0.18
var _bar_gold_half: float = 0.055

# --- Train (train_bolts) ---
var _train_hits: int = 0
var _train_active_slot: int = 1
var _train_hit_mask: Array[bool] = [false, false, false, false]

# --- Heli (heli_rotor & heli_balance) ---
var _heli_locks: int = 0
var _heli_angle: float = 0.0
var _heli_zone_half_rad: float = HELI_ZONE_HALF_RAD
var _heli_bolt_angles: Array[float] = [0.0, PI]
var _heli_bolt_locked: Array[bool] = [false, false]

# --- Alternating L/R state (heli_balance & plane_crank) ---
var _alt_strokes: int = 0
var _alt_expect_left: bool = true

# --- Drone (drone_tape) ---
var _drone_tapes: int = 0
var _drone_crack_fixed: Array[bool] = [false, false, false]

# --- Plane (plane_launch) ---
var _plane_power: float = 0.0
var _plane_prop_angle: float = 0.0
var _plane_zone_min: float = PLANE_ZONE_MIN
var _plane_zone_max: float = PLANE_ZONE_MAX

# --- Ship (ship_leaks & ship_bail) ---
var _ship_plugs: int = 0
var _ship_leak_plugged: Array[bool] = [false, false, false]
var _ship_bail_pct: float = 0.0
var _ship_bail_tap_gain: float = SHIP_BAIL_TAP_GAIN

# --- V13..V17 UNIQUE MECHANICS STATE ---
var _ext_drag_pos: Vector2 = Vector2.ZERO
var _ext_drag_start: Vector2 = Vector2.ZERO
# tank_belt
var _belt_placed: Array[bool] = [false, false]
var _belt_drag_idx: int = -1
# tank_cork
var _cork_pull: float = 0.0
var _cork_dragging: bool = false
var _cork_popped: bool = false
# dozer_mud
var _mud_cleaned: Array[bool] = [false, false, false, false, false]
var _mud_scrubbing: bool = false
# dozer_rocks
var _rocks_gone: Array[bool] = [false, false, false]
var _rock_drag_idx: int = -1
# fork_stack
var _stack_count: int = 0
var _stack_crate_x: float = 0.0
var _stack_dir: float = 1.0
# fork_crank
var _crank_pct: float = 0.0
var _crank_angle: float = 0.0
var _crank_dragging: bool = false
var _crank_prev_ang: float = 0.0
# barrow_nails
var _nails_pull: Array[float] = [0.0, 0.0, 0.0]
var _nails_popped: Array[bool] = [false, false, false]
var _nail_drag_idx: int = -1
# barrow_toss
var _toss_hits: int = 0
var _toss_tray_x: float = 0.0
var _toss_aiming: bool = false
var _toss_aim_vec: Vector2 = Vector2.ZERO
# ufo_wires
var _wires_done: Array[bool] = [false, false]
var _wire_drag_idx: int = -1
# ufo_simon
var _simon_seq: Array[int] = [0, 1, 2]
var _simon_play_idx: int = 0
var _simon_play_timer: float = 0.0
var _simon_demo_active: bool = false
var _simon_input_idx: int = 0


func _ready() -> void:
	theme = Palette.ui_theme()
	_rng.randomize()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build_ui()
	visible = false
	set_process(false)


func _build_ui() -> void:
	# Layer sentuh transparan penuh di atas SubViewport 3D (tanpa kartu krem penghalang!)
	_hit_layer = Control.new()
	_hit_layer.name = "SpecialHitLayer"
	_hit_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_hit_layer.mouse_filter = Control.MOUSE_FILTER_STOP
	_hit_layer.gui_input.connect(_on_hit_layer_gui_input)
	add_child(_hit_layer)

	# Baris atas sangat ramping: kiri [● ○ 1/2 | JUDUL] & kanan [0 / 3]
	var top_bar := HBoxContainer.new()
	top_bar.name = "SpecialTopBar"
	top_bar.anchor_left = 0.0
	top_bar.anchor_right = 1.0
	top_bar.anchor_top = 0.0
	top_bar.anchor_bottom = 0.0
	top_bar.offset_left = 12.0
	top_bar.offset_right = -12.0
	top_bar.offset_top = 8.0
	top_bar.offset_bottom = 44.0
	top_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_theme_constant_override("separation", 8)
	add_child(top_bar)

	_stage_pill_panel = PanelContainer.new()
	_stage_pill_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sp_sb := StyleBoxFlat.new()
	sp_sb.bg_color = Color(0.24, 0.15, 0.09, 0.88)
	sp_sb.border_color = Palette.UI_AMBER
	sp_sb.set_border_width_all(2)
	sp_sb.set_corner_radius_all(3)
	sp_sb.content_margin_left = 10
	sp_sb.content_margin_right = 10
	sp_sb.content_margin_top = 3
	sp_sb.content_margin_bottom = 3
	_stage_pill_panel.add_theme_stylebox_override("panel", sp_sb)
	top_bar.add_child(_stage_pill_panel)

	var left_hb := HBoxContainer.new()
	left_hb.add_theme_constant_override("separation", 8)
	left_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stage_pill_panel.add_child(left_hb)

	_stage_pill_lbl = Label.new()
	_stage_pill_lbl.name = "SpecialStagePill"
	_stage_pill_lbl.text = "● ○  1/2"
	_stage_pill_lbl.add_theme_font_override("font", Palette.font_display())
	_stage_pill_lbl.add_theme_font_size_override("font_size", 15)
	_stage_pill_lbl.add_theme_color_override("font_color", Color("F8C668"))
	left_hb.add_child(_stage_pill_lbl)

	_title_lbl = Label.new()
	_title_lbl.name = "SpecialTitleLabel"
	_title_lbl.add_theme_font_override("font", Palette.font_display())
	_title_lbl.add_theme_font_size_override("font_size", 17)
	_title_lbl.add_theme_color_override("font_color", Palette.FLOUR_WHITE)
	left_hb.add_child(_title_lbl)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_bar.add_child(spacer)

	var prog_pill := PanelContainer.new()
	prog_pill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var pp_sb := StyleBoxFlat.new()
	pp_sb.bg_color = Color(0.96, 0.89, 0.74, 0.94)
	pp_sb.border_color = Palette.UI_WALNUT_BORDER
	pp_sb.set_border_width_all(2)
	pp_sb.set_corner_radius_all(3)
	pp_sb.content_margin_left = 10
	pp_sb.content_margin_right = 10
	pp_sb.content_margin_top = 3
	pp_sb.content_margin_bottom = 3
	prog_pill.add_theme_stylebox_override("panel", pp_sb)
	top_bar.add_child(prog_pill)

	_progress_lbl = Label.new()
	_progress_lbl.name = "SpecialProgressLabel"
	_progress_lbl.text = "0 / 3"
	_progress_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_progress_lbl.add_theme_font_override("font", Palette.font_display())
	_progress_lbl.add_theme_font_size_override("font_size", 17)
	_progress_lbl.add_theme_color_override("font_color", Palette.UI_ESPRESSO)
	prog_pill.add_child(_progress_lbl)

	# Teks petunjuk mikro di bawah pill atas (1 baris bersih, outline putih agar kontras di atas kayu 3D)
	_hint_lbl = Label.new()
	_hint_lbl.name = "SpecialSubtitleLabel"
	_hint_lbl.anchor_left = 0.0
	_hint_lbl.anchor_right = 1.0
	_hint_lbl.anchor_top = 0.0
	_hint_lbl.anchor_bottom = 0.0
	_hint_lbl.offset_left = 14.0
	_hint_lbl.offset_right = -14.0
	_hint_lbl.offset_top = 42.0
	_hint_lbl.offset_bottom = 62.0
	_hint_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hint_lbl.add_theme_font_override("font", Palette.font_bold())
	_hint_lbl.add_theme_font_size_override("font_size", 13)
	_hint_lbl.add_theme_color_override("font_color", Palette.UI_ESPRESSO)
	_hint_lbl.add_theme_color_override("font_outline_color", Color("FFF9EC"))
	_hint_lbl.add_theme_constant_override("outline_size", 5)
	_hint_lbl.visible = false
	add_child(_hint_lbl)

	# Teks feedback komedi mengambang (KLANG! / SRAAAK! / PLOP! / PERFECT!)
	_feedback_lbl = Label.new()
	_feedback_lbl.name = "SpecialFeedbackLabel"
	_feedback_lbl.anchor_left = 0.0
	_feedback_lbl.anchor_right = 1.0
	_feedback_lbl.anchor_top = 0.17
	_feedback_lbl.anchor_bottom = 0.27
	_feedback_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_feedback_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_feedback_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_feedback_lbl.add_theme_font_override("font", Palette.font_display())
	_feedback_lbl.add_theme_font_size_override("font_size", 28)
	_feedback_lbl.add_theme_color_override("font_color", Palette.UI_EMERALD)
	_feedback_lbl.add_theme_color_override("font_outline_color", Palette.FLOUR_WHITE)
	_feedback_lbl.add_theme_constant_override("outline_size", 7)
	_feedback_lbl.visible = false
	add_child(_feedback_lbl)

	# Badge penunjuk diegetik mengambang tepat di atas objek 3D yang harus di-tap/digeser
	_target_badge = Label.new()
	_target_badge.name = "SpecialTargetBadge"
	_target_badge.text = "TAP!"
	_target_badge.size = Vector2(128.0, 28.0)
	_target_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_target_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_target_badge.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_target_badge.add_theme_font_override("font", Palette.font_display())
	_target_badge.add_theme_font_size_override("font_size", 18)
	_target_badge.add_theme_color_override("font_color", Palette.UI_ESPRESSO)
	_target_badge.add_theme_color_override("font_outline_color", Color("FFF3C4"))
	_target_badge.add_theme_constant_override("outline_size", 6)
	_target_badge.visible = false
	add_child(_target_badge)

	# Baris tombol bawah ramping (muncul HANYA untuk tahap berbasis tombol!)
	_action_row = HBoxContainer.new()
	_action_row.name = "SpecialActionRow"
	_action_row.anchor_left = 0.0
	_action_row.anchor_right = 1.0
	_action_row.anchor_top = 1.0
	_action_row.anchor_bottom = 1.0
	_action_row.offset_left = 20.0
	_action_row.offset_right = -20.0
	_action_row.offset_top = -66.0
	_action_row.offset_bottom = -12.0
	_action_row.add_theme_constant_override("separation", 12)
	_action_row.visible = false
	add_child(_action_row)

	_btn_left = _make_action_button("POMPA", Palette.UI_EMERALD, Palette.UI_EMERALD_DARK, Palette.FLOUR_WHITE)
	_btn_left.name = "SpecialLeftBtn"
	_btn_left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_left.pressed.connect(func() -> void: _on_alt_button_pressed(true))
	_action_row.add_child(_btn_left)

	_btn_center = _make_action_button("KUNCI!", Palette.UI_AMBER, Palette.UI_AMBER_DARK, Palette.UI_ESPRESSO)
	_btn_center.name = "SpecialCenterBtn"
	_btn_center.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_center.button_down.connect(_on_center_button_down)
	_btn_center.button_up.connect(_on_center_button_up)
	_action_row.add_child(_btn_center)

	_btn_right = _make_action_button("ENGKOL", Palette.UI_CORAL, Palette.UI_CORAL_DARK, Palette.FLOUR_WHITE)
	_btn_right.name = "SpecialRightBtn"
	_btn_right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_btn_right.pressed.connect(func() -> void: _on_alt_button_pressed(false))
	_action_row.add_child(_btn_right)


func _make_action_button(txt: String, bg: Color, lip: Color, ink: Color) -> Button:
	var btn := Button.new()
	btn.text = txt
	btn.custom_minimum_size = Vector2(96, 52)
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_override("font", Palette.font_display())
	btn.add_theme_font_size_override("font_size", 19)
	_set_btn_palette(btn, bg, lip, ink)
	return btn


func _make_btn_sb(bg: Color, lip: Color, bottom_w: int) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = lip
	sb.set_border_width_all(2)
	sb.border_width_bottom = bottom_w
	sb.set_corner_radius_all(4)
	sb.content_margin_left = 10
	sb.content_margin_right = 10
	sb.content_margin_top = 6
	sb.content_margin_bottom = 6
	sb.shadow_color = Color(0.16, 0.10, 0.05, 0.24)
	sb.shadow_size = 5
	sb.shadow_offset = Vector2(0, 2)
	return sb


func _set_btn_palette(btn: Button, bg: Color, lip: Color, ink: Color) -> void:
	btn.add_theme_color_override("font_color", ink)
	btn.add_theme_color_override("font_hover_color", ink)
	btn.add_theme_color_override("font_pressed_color", ink)
	btn.add_theme_color_override("font_focus_color", ink)
	btn.add_theme_stylebox_override("normal", _make_btn_sb(bg, lip, 5))
	btn.add_theme_stylebox_override("hover", _make_btn_sb(bg.lightened(0.05), lip, 5))
	btn.add_theme_stylebox_override("focus", _make_btn_sb(bg, lip, 5))
	btn.add_theme_stylebox_override("pressed", _make_btn_sb(bg.darkened(0.08), lip, 2))


func setup(cfg: Dictionary) -> void:
	_config = cfg
	vehicle_id = str(cfg.get("id", "V08"))
	_accent_col = Color(str(cfg.get("accent_hex", "E8A444")))
	_mistakes = 0
	_anim_t = 0.0
	_is_running = true
	if _stage_pill_panel != null:
		var sb: StyleBoxFlat = _stage_pill_panel.get_theme_stylebox("panel") as StyleBoxFlat
		if sb != null:
			sb.border_color = _accent_col
	_enter_substage(1)
	visible = true
	set_process(true)


func _enter_substage(stage_num: int) -> void:
	current_stage_num = stage_num
	reset_hold_state()
	_freeze_t = 0.0
	_feedback_t = 0.0
	if _feedback_lbl != null:
		_feedback_lbl.visible = false

	var key_kind: String = "minigame_1" if stage_num == 1 else "minigame_2"
	var key_title: String = "title_1" if stage_num == 1 else "title_2"
	minigame_kind = str(_config.get(key_kind, "train_bolts"))

	_title_lbl.text = Loc.special_title(vehicle_id, stage_num, str(_config.get(key_title, Loc.t("fb_special"))))
	_hint_lbl.text = ""
	_hint_lbl.visible = false
	_stage_pill_lbl.text = "● ○  1/2" if stage_num == 1 else "● ●  2/2"

	_action_row.visible = false
	_btn_left.visible = false
	_btn_right.visible = false
	_btn_center.visible = false

	if special_workbench_3d != null:
		special_workbench_3d.setup_stage(minigame_kind)

	var day_mult: float = GameManager.get_bar_speed_multiplier() if GameManager != null else 1.0
	var patch_mult: float = GameManager.get_patch_zone_multiplier() if GameManager != null else 1.0
	var comp_extra_norm: float = GameManager.get_compressor_zone_extra_norm() if GameManager != null else 0.0
	var comp_rate_mult: float = GameManager.get_compressor_rate_multiplier() if GameManager != null else 1.0
	_heli_zone_half_rad = clampf(HELI_ZONE_HALF_RAD * patch_mult, HELI_ZONE_HALF_RAD, 1.05)
	_plane_zone_min = clampf(PLANE_ZONE_MIN - comp_extra_norm * 0.5, 0.35, PLANE_ZONE_MIN)
	_plane_zone_max = clampf(PLANE_ZONE_MAX + comp_extra_norm * 0.5, PLANE_ZONE_MAX, 0.96)
	_ship_bail_tap_gain = SHIP_BAIL_TAP_GAIN * comp_rate_mult

	match minigame_kind:
		"train_bolts":
			_train_hits = 0
			_train_hit_mask = [false, false, false, false]
			_train_active_slot = _rng.randi_range(0, 3)
			if special_workbench_3d != null:
				special_workbench_3d.set_train_bolts_state(_train_active_slot, _train_hit_mask)
			_update_progress(0, TRAIN_TARGET_HITS)
		"train_steam", "drone_cod":
			_bar_cursor = 0.08
			_bar_dir = 1.0
			_bar_speed = (0.92 if minigame_kind == "train_steam" else 0.98) * minf(1.45, 0.90 + day_mult * 0.15)
			_bar_green_half = clampf(0.18 * patch_mult, 0.14, 0.34)
			_bar_gold_half = clampf(_bar_green_half * 0.28, 0.04, 0.10)
			if special_workbench_3d != null:
				special_workbench_3d.set_timing_bar_state(_bar_cursor, _bar_green_half, _bar_gold_half)
			_update_progress(0, 1)
		"heli_rotor":
			_heli_locks = 0
			_heli_angle = 0.0
			_heli_bolt_angles = [0.0, PI]
			_heli_bolt_locked = [false, false]
			if special_workbench_3d != null:
				special_workbench_3d.set_heli_rotor_state(_heli_angle, _heli_bolt_locked, _heli_zone_half_rad)
			_update_progress(0, HELI_TARGET_LOCKS)
		"heli_balance", "plane_crank":
			_alt_strokes = 0
			_alt_expect_left = true
			_plane_prop_angle = 0.0
			if special_workbench_3d != null:
				special_workbench_3d.set_alt_state(_alt_strokes, ALT_TARGET_STROKES, _alt_expect_left)
			_update_progress(0, ALT_TARGET_STROKES)
		"drone_tape":
			_drone_tapes = 0
			_drone_crack_fixed = [false, false, false]
			if special_workbench_3d != null:
				special_workbench_3d.set_drone_tape_state(_drone_crack_fixed)
			_update_progress(0, DRONE_TARGET_TAPES)
		"plane_launch":
			_plane_power = 0.0
			_plane_prop_angle = 0.0
			if special_workbench_3d != null:
				special_workbench_3d.set_plane_launch_state(0.0, false, 0.0, _plane_zone_min, _plane_zone_max)
			_update_progress(0, 100)
		"ship_leaks":
			_ship_plugs = 0
			_ship_leak_plugged = [false, false, false]
			if special_workbench_3d != null:
				special_workbench_3d.set_ship_leaks_state(_ship_leak_plugged)
			_update_progress(0, SHIP_TARGET_PLUGS)
		"ship_bail":
			_ship_bail_pct = 0.0
			if special_workbench_3d != null:
				special_workbench_3d.set_ship_bail_state(0.0, false)
			_update_progress(0, 100)
		"tank_belt":
			_belt_placed = [false, false]
			_belt_drag_idx = -1
			_update_progress(0, 2)
		"tank_cork":
			_cork_pull = 0.0
			_cork_dragging = false
			_cork_popped = false
			_update_progress(0, 100)
		"dozer_mud":
			_mud_cleaned = [false, false, false, false, false]
			_mud_scrubbing = false
			_update_progress(0, 5)
		"dozer_rocks":
			_rocks_gone = [false, false, false]
			_rock_drag_idx = -1
			_update_progress(0, 3)
		"fork_stack":
			_stack_count = 0
			_stack_crate_x = -0.32
			_stack_dir = 1.0
			if _ext() != null:
				_ext().call("set_stack_state", _stack_crate_x, 0)
			_update_progress(0, 2)
		"fork_crank":
			_crank_pct = 0.0
			_crank_angle = 0.0
			_crank_dragging = false
			_update_progress(0, 100)
		"barrow_nails":
			_nails_pull = [0.0, 0.0, 0.0]
			_nails_popped = [false, false, false]
			_nail_drag_idx = -1
			_update_progress(0, 3)
		"barrow_toss":
			_toss_hits = 0
			_toss_tray_x = 0.0
			_toss_aiming = false
			_toss_aim_vec = Vector2.ZERO
			_update_progress(0, 2)
		"ufo_wires":
			_wires_done = [false, false]
			_wire_drag_idx = -1
			_update_progress(0, 2)
		"ufo_simon":
			_simon_seq = [_rng.randi_range(0, 2), _rng.randi_range(0, 2), _rng.randi_range(0, 2)]
			if _simon_seq[0] == _simon_seq[1] and _simon_seq[1] == _simon_seq[2]:
				_simon_seq[2] = (_simon_seq[2] + 1) % 3
			_start_simon_demo()
			_update_progress(0, 3)
	_update_target_badge()


func deactivate() -> void:
	_is_running = false
	reset_hold_state()
	if _target_badge != null:
		_target_badge.visible = false
	if special_workbench_3d != null:
		special_workbench_3d.hide_all()
	visible = false
	set_process(false)


func reset_hold_state() -> void:
	_center_hold_active = false
	_center_hold_elapsed = 0.0
	_throttle_dragging = false
	_belt_drag_idx = -1
	_cork_dragging = false
	_mud_scrubbing = false
	_rock_drag_idx = -1
	_crank_dragging = false
	_nail_drag_idx = -1
	_toss_aiming = false
	_wire_drag_idx = -1


func is_running() -> bool:
	return _is_running


func _roll_double_action() -> bool:
	var chance: float = GameManager.get_double_bolt_chance() if GameManager != null else 0.0
	return chance > 0.0 and _rng.randf() < chance


func debug_jump_to_stage(stage_num: int) -> void:
	if not _is_running:
		return
	_enter_substage(clampi(stage_num, 1, 2))


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		reset_hold_state()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		reset_hold_state()


func _update_progress(cur: int, total: int) -> void:
	if minigame_kind in ["plane_launch", "ship_bail", "tank_cork", "fork_crank"]:
		_progress_lbl.text = "%d%%" % cur
	else:
		_progress_lbl.text = "%d / %d" % [cur, total]


func _show_feedback(txt: String, col: Color) -> void:
	_feedback_t = 0.62
	if _feedback_lbl != null:
		_feedback_lbl.text = txt
		_feedback_lbl.add_theme_color_override("font_color", col)
		_feedback_lbl.pivot_offset = _feedback_lbl.size * 0.5
		_feedback_lbl.scale = Vector2(1.25, 1.25)
		_feedback_lbl.modulate.a = 1.0
		_feedback_lbl.visible = true


func _advance_stage() -> void:
	if not _is_running:
		return
	if current_stage_num == 1:
		substage_completed.emit(vehicle_id, 1)
		_enter_substage(2)
		_show_feedback(Loc.t("fb_next_2_2"), Palette.UI_EMERALD_DARK)
	else:
		var perfect: bool = (_mistakes == 0)
		var vid: String = vehicle_id
		deactivate()
		minigame_completed.emit(vid, perfect)


func _register_mistake(msg: String) -> void:
	_mistakes += 1
	_freeze_t = 0.28
	_show_feedback(msg, Palette.UI_CORAL)
	if special_workbench_3d != null:
		special_workbench_3d.trigger_error_shake()
	if AudioManager != null:
		AudioManager.play_sfx("ui_click", 0.62)
	if GameManager != null:
		GameManager.vibrate_ms(35)
	mistake_occurred.emit(vehicle_id, msg)


func _process(delta: float) -> void:
	if not _is_running:
		return
	_anim_t += delta
	if _feedback_t > 0.0:
		_feedback_t = maxf(0.0, _feedback_t - delta)
		if _feedback_lbl != null:
			_feedback_lbl.scale = _feedback_lbl.scale.lerp(Vector2.ONE, minf(1.0, delta * 14.0))
			_feedback_lbl.modulate.a = clampf(_feedback_t / 0.25, 0.0, 1.0)
			if _feedback_t <= 0.0:
				_feedback_lbl.visible = false
	if _freeze_t > 0.0:
		_freeze_t = maxf(0.0, _freeze_t - delta)
		return

	match minigame_kind:
		"train_steam", "drone_cod":
			_bar_cursor += _bar_dir * _bar_speed * delta
			if _bar_cursor >= 1.0:
				_bar_cursor = 1.0 - (_bar_cursor - 1.0)
				_bar_dir = -1.0
			elif _bar_cursor <= 0.0:
				_bar_cursor = -_bar_cursor
				_bar_dir = 1.0
			if special_workbench_3d != null:
				special_workbench_3d.set_timing_bar_state(_bar_cursor, _bar_green_half, _bar_gold_half)
		"heli_rotor":
			var spd: float = 2.65 + float(_heli_locks) * 0.45
			_heli_angle = wrapf(_heli_angle + delta * spd, 0.0, TAU)
			if special_workbench_3d != null:
				special_workbench_3d.set_heli_rotor_state(_heli_angle, _heli_bolt_locked, _heli_zone_half_rad)
		"plane_launch":
			_plane_prop_angle = wrapf(_plane_prop_angle + delta * (12.0 + _plane_power * 22.0), 0.0, TAU)
			if _center_hold_active:
				_center_hold_elapsed += delta
				if _center_hold_elapsed >= 0.14:
					var comp_mult: float = GameManager.get_compressor_rate_multiplier() if GameManager != null else 1.0
					_plane_power += PLANE_LAUNCH_HOLD_RATE * comp_mult * delta
					_update_progress(int(round(clampf(_plane_power, 0.0, 1.0) * 100.0)), 100)
					if _plane_power > _plane_zone_max + 0.06:
						_plane_power = 0.0
						reset_hold_state()
						_update_progress(0, 100)
						_register_mistake(Loc.t("fb_too_late"))
						if AudioManager != null:
							AudioManager.play_sfx("tire_pop", 1.1, -4.0)
			if special_workbench_3d != null:
				special_workbench_3d.set_plane_launch_state(_plane_power, _center_hold_active or _throttle_dragging, _plane_prop_angle, _plane_zone_min, _plane_zone_max)
		"ship_bail":
			if special_workbench_3d != null:
				special_workbench_3d.set_ship_bail_state(_ship_bail_pct, false)
		"fork_stack":
			var spd_fs: float = 0.72 + float(_stack_count) * 0.24
			_stack_crate_x += _stack_dir * spd_fs * delta
			if _stack_crate_x >= 0.36:
				_stack_crate_x = 0.36
				_stack_dir = -1.0
			elif _stack_crate_x <= -0.36:
				_stack_crate_x = -0.36
				_stack_dir = 1.0
			if _ext() != null:
				_ext().call("set_stack_state", _stack_crate_x, _stack_count)
		"barrow_toss":
			if _toss_hits >= 1:
				_toss_tray_x = sin(_anim_t * 1.9) * 0.20
			if _ext() != null:
				_ext().call("set_toss_state", _toss_tray_x, _toss_aiming, _toss_aim_vec)
		"ufo_simon":
			if _simon_demo_active:
				_simon_play_timer -= delta
				if _simon_play_timer <= 0.0:
					if _simon_play_idx < _simon_seq.size():
						var pad_i: int = _simon_seq[_simon_play_idx]
						if _ext() != null:
							_ext().call("trigger_simon_flash", pad_i, 0.26)
						if AudioManager != null:
							AudioManager.play_sfx("wrench_tap", 0.90 + float(pad_i) * 0.28, -3.0)
						_simon_play_idx += 1
						_simon_play_timer = 0.38
					else:
						_simon_demo_active = false
	_update_target_badge()


func _update_target_badge() -> void:
	if _target_badge != null:
		_target_badge.visible = false


# --- Projected Screen Coordinate Mapping (exact Stage1Bolts pattern) ---

func _map_vp_pos(raw_p: Vector2) -> Vector2:
	if special_workbench_3d == null or workbench_rect_control == null:
		return raw_p
	var vp: Viewport = special_workbench_3d.get_viewport()
	if vp == null:
		return raw_p
	var vp_size := Vector2(vp.size)
	if vp_size.x <= 10.0 or vp_size.y <= 10.0:
		return raw_p
	var rect_pos: Vector2 = workbench_rect_control.position
	var rect_sz: Vector2 = workbench_rect_control.size
	return rect_pos + Vector2(raw_p.x / vp_size.x * rect_sz.x, raw_p.y / vp_size.y * rect_sz.y)


# --- Input Routing ---

func _on_hit_layer_gui_input(event: InputEvent) -> void:
	if not _is_running:
		return

	# Gestur seret-geser khusus untuk tuas gas pesawat (V11 2/2 plane_launch)
	if minigame_kind == "plane_launch":
		if event is InputEventScreenTouch:
			var st: InputEventScreenTouch = event as InputEventScreenTouch
			if st.pressed:
				_begin_throttle_drag(st.position)
			else:
				_end_throttle_drag()
			_hit_layer.accept_event()
		elif event is InputEventScreenDrag and _throttle_dragging:
			_update_throttle_drag((event as InputEventScreenDrag).position)
			_hit_layer.accept_event()
		elif event is InputEventMouseButton:
			var mb: InputEventMouseButton = event as InputEventMouseButton
			if mb.button_index == MOUSE_BUTTON_LEFT:
				if mb.pressed:
					_begin_throttle_drag(mb.position)
				else:
					_end_throttle_drag()
				_hit_layer.accept_event()
		elif event is InputEventMouseMotion and _throttle_dragging:
			_update_throttle_drag((event as InputEventMouseMotion).position)
			_hit_layer.accept_event()
		return

	if minigame_kind in ["tank_belt", "tank_cork", "dozer_mud", "dozer_rocks", "fork_crank", "barrow_nails", "barrow_toss", "ufo_wires"]:
		_route_ext_pointer_event(event)
		return

	if _freeze_t > 0.0:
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
	_hit_layer.accept_event()

	match minigame_kind:
		"train_bolts":
			_handle_train_tap(tap_pos)
		"train_steam", "drone_cod", "heli_rotor":
			_on_center_button_down()
		"heli_balance":
			_handle_heli_balance_tap(tap_pos)
		"plane_crank":
			_handle_plane_crank_tap(tap_pos)
		"drone_tape":
			_handle_drone_tap(tap_pos)
		"ship_leaks":
			_handle_ship_tap(tap_pos)
		"ship_bail":
			_handle_ship_bail_tap(tap_pos)
		"fork_stack":
			_handle_fork_stack_tap()
		"ufo_simon":
			_handle_ufo_simon_tap(tap_pos)


func _begin_throttle_drag(pos: Vector2) -> void:
	if _freeze_t > 0.0:
		return
	var tp: Vector2 = _map_vp_pos(special_workbench_3d.get_plane_throttle_screen_pos()) if (special_workbench_3d != null and special_workbench_3d.camera != null) else Vector2(size.x * 0.80, size.y * 0.55)
	if pos.distance_to(tp) <= 135.0 or pos.x >= size.x * 0.56:
		_throttle_dragging = true
		_drag_start_y = pos.y
		_drag_start_power = _plane_power
		if AudioManager != null:
			AudioManager.play_sfx("pump_tick", 0.95 + _plane_power * 0.4, -4.5)


func _update_throttle_drag(pos: Vector2) -> void:
	if _freeze_t > 0.0:
		return
	var delta_up: float = (_drag_start_y - pos.y) / 130.0
	_plane_power = clampf(_drag_start_power + delta_up, 0.0, 1.0)
	_update_progress(int(round(_plane_power * 100.0)), 100)
	if special_workbench_3d != null:
		special_workbench_3d.set_plane_launch_state(_plane_power, true, _plane_prop_angle, _plane_zone_min, _plane_zone_max)
	if _plane_power > _plane_zone_max + 0.08:
		_plane_power = 0.0
		_throttle_dragging = false
		_update_progress(0, 100)
		_register_mistake(Loc.t("fb_too_late"))
		if AudioManager != null:
			AudioManager.play_sfx("tire_pop", 1.1, -4.0)


func _end_throttle_drag() -> void:
	if not _throttle_dragging:
		return
	_throttle_dragging = false
	if _plane_power >= _plane_zone_min and _plane_power <= _plane_zone_max + 0.06:
		if AudioManager != null:
			AudioManager.play_sfx("plane_zoom", 1.12)
		_advance_stage()


func _handle_heli_balance_tap(pos: Vector2) -> void:
	var lp: Vector2 = _map_vp_pos(special_workbench_3d.get_heli_pad_screen_pos(true)) if (special_workbench_3d != null and special_workbench_3d.camera != null) else Vector2(size.x * 0.25, size.y * 0.42)
	var rp: Vector2 = _map_vp_pos(special_workbench_3d.get_heli_pad_screen_pos(false)) if (special_workbench_3d != null and special_workbench_3d.camera != null) else Vector2(size.x * 0.75, size.y * 0.42)
	var dl: float = pos.distance_to(lp)
	var dr: float = pos.distance_to(rp)
	if minf(dl, dr) <= 135.0:
		_on_alt_button_pressed(dl <= dr)
	else:
		_on_alt_button_pressed(pos.x < size.x * 0.5)


func _handle_plane_crank_tap(pos: Vector2) -> void:
	var lp: Vector2 = _map_vp_pos(special_workbench_3d.get_plane_lever_screen_pos(true)) if (special_workbench_3d != null and special_workbench_3d.camera != null) else Vector2(size.x * 0.26, size.y * 0.58)
	var rp: Vector2 = _map_vp_pos(special_workbench_3d.get_plane_lever_screen_pos(false)) if (special_workbench_3d != null and special_workbench_3d.camera != null) else Vector2(size.x * 0.74, size.y * 0.58)
	var dl: float = pos.distance_to(lp)
	var dr: float = pos.distance_to(rp)
	if minf(dl, dr) <= 120.0:
		_on_alt_button_pressed(dl <= dr)
	else:
		_on_alt_button_pressed(pos.x < size.x * 0.5)


func _handle_ship_bail_tap(pos: Vector2) -> void:
	var pp: Vector2 = _map_vp_pos(special_workbench_3d.get_ship_pump_screen_pos()) if (special_workbench_3d != null and special_workbench_3d.camera != null) else Vector2(size.x * 0.68, size.y * 0.42)
	if pos.distance_to(pp) <= 145.0 or pos.x >= size.x * 0.42:
		_on_center_button_down()
		reset_hold_state()
	else:
		_show_feedback(Loc.t("fb_tap_pump"), Palette.UI_AMBER_DARK)


func _on_center_button_down() -> void:
	if not _is_running or _freeze_t > 0.0:
		return
	match minigame_kind:
		"train_steam", "drone_cod":
			_trigger_timing_bar_tap()
		"heli_rotor":
			_trigger_heli_lock()
		"plane_launch":
			_center_hold_active = true
			_center_hold_elapsed = 0.0
			_plane_power += PLANE_LAUNCH_TAP_BURST
			_update_progress(int(round(clampf(_plane_power, 0.0, 1.0) * 100.0)), 100)
			if AudioManager != null:
				AudioManager.play_sfx("pump_tick", 0.95 + _plane_power * 0.45, -3.5)
			if _plane_power > _plane_zone_max + 0.06:
				_plane_power = 0.0
				reset_hold_state()
				_update_progress(0, 100)
				_register_mistake(Loc.t("fb_too_late"))
		"ship_bail":
			_center_hold_active = true
			_center_hold_elapsed = 0.0
			_ship_bail_pct = minf(1.0, _ship_bail_pct + _ship_bail_tap_gain)
			_update_progress(int(round(_ship_bail_pct * 100.0)), 100)
			if special_workbench_3d != null:
				special_workbench_3d.trigger_ship_bail_stroke()
			if AudioManager != null:
				AudioManager.play_sfx("water_plug", 0.92 + _ship_bail_pct * 0.35, -3.5)
			_show_feedback(Loc.t("fb_splash"), Palette.UI_EMERALD_DARK)
			if _ship_bail_pct >= 1.0:
				_advance_stage()


func _on_center_button_up() -> void:
	if not _is_running:
		return
	if minigame_kind == "plane_launch" and _center_hold_active:
		reset_hold_state()
		if _plane_power >= _plane_zone_min and _plane_power <= _plane_zone_max + 0.06:
			if AudioManager != null:
				AudioManager.play_sfx("plane_zoom", 1.12)
			_advance_stage()
	elif minigame_kind == "ship_bail":
		reset_hold_state()


func _trigger_timing_bar_tap() -> void:
	var dist: float = absf(_bar_cursor - 0.5)
	if dist <= _bar_green_half:
		if special_workbench_3d != null:
			special_workbench_3d.trigger_timing_slam()
		if dist <= _bar_gold_half:
			if AudioManager != null:
				AudioManager.play_sfx("patch_perfect")
			_show_feedback(Loc.t("fb_perfect"), Palette.ACCENT_GOLD)
		else:
			if AudioManager != null:
				AudioManager.play_sfx("tape_slap" if minigame_kind == "drone_cod" else "patch_good")
			_show_feedback(Loc.t("fb_nice_steam") if minigame_kind == "train_steam" else Loc.t("fb_sealed"), Palette.UI_EMERALD_DARK)
		_advance_stage()
	else:
		_register_mistake(Loc.t("fb_miss"))


func _train_slot_pos(slot_idx: int) -> Vector2:
	if special_workbench_3d != null and special_workbench_3d.camera != null:
		return _map_vp_pos(special_workbench_3d.get_train_slot_screen_pos(slot_idx))
	var w: float = maxf(240.0, size.x)
	var h: float = maxf(180.0, size.y)
	var pad_x: float = w * 0.14
	return Vector2(pad_x + (w - pad_x * 2.0) * float(slot_idx) / 3.0, h * 0.58)


func _handle_train_tap(pos: Vector2) -> void:
	var best_slot: int = -1
	var best_d: float = 9999.0
	for i: int in 4:
		var d: float = pos.distance_to(_train_slot_pos(i))
		if d < best_d:
			best_d = d
			best_slot = i
	if best_slot == _train_active_slot and best_d <= 92.0:
		_hit_train_active_slot()
	else:
		_register_mistake(Loc.t("fb_miss"))


func _hit_train_active_slot() -> void:
	_train_hit_mask[_train_active_slot] = true
	if special_workbench_3d != null:
		special_workbench_3d.trigger_train_hit(_train_active_slot)
	var gained: int = 2 if (_train_hits + 1 < TRAIN_TARGET_HITS and _roll_double_action()) else 1
	_train_hits = mini(TRAIN_TARGET_HITS, _train_hits + gained)
	if AudioManager != null:
		AudioManager.play_sfx("metal_clang", 0.95 + float(_train_hits) * 0.10)
	if GameManager != null:
		GameManager.vibrate_ms(26)
	var shouts: Array[String] = [Loc.t("fb_clang1"), Loc.t("fb_clang2"), Loc.t("fb_clang3")]
	_show_feedback(Loc.t("fb_double_clang") if gained == 2 else shouts[mini(_train_hits - 1, shouts.size() - 1)], Palette.ACCENT_GOLD if gained == 2 else Palette.UI_EMERALD_DARK)
	_update_progress(_train_hits, TRAIN_TARGET_HITS)
	if _train_hits >= TRAIN_TARGET_HITS:
		_advance_stage()
		return
	var next_s: int = _train_active_slot
	while next_s == _train_active_slot:
		next_s = _rng.randi_range(0, 3)
	_train_active_slot = next_s
	if special_workbench_3d != null:
		special_workbench_3d.set_train_bolts_state(_train_active_slot, _train_hit_mask)


func _trigger_heli_lock() -> void:
	var target_ang: float = PI * 0.5
	var caught_idx: int = -1
	for i: int in 2:
		if _heli_bolt_locked[i]:
			continue
		var cur_ang: float = wrapf(_heli_angle + _heli_bolt_angles[i], 0.0, TAU)
		if absf(angle_difference(cur_ang, target_ang)) <= _heli_zone_half_rad:
			caught_idx = i
			break
	if caught_idx != -1:
		_heli_bolt_locked[caught_idx] = true
		_heli_locks += 1
		var doubled: bool = false
		if _heli_locks < HELI_TARGET_LOCKS and _roll_double_action():
			var other_idx: int = 1 - caught_idx
			if not _heli_bolt_locked[other_idx]:
				_heli_bolt_locked[other_idx] = true
				_heli_locks += 1
				doubled = true
		if special_workbench_3d != null:
			special_workbench_3d.set_heli_rotor_state(_heli_angle, _heli_bolt_locked, _heli_zone_half_rad)
			special_workbench_3d.trigger_heli_lock()
		if AudioManager != null:
			AudioManager.play_sfx("wrench_tap", 1.05 + float(_heli_locks) * 0.16)
		if GameManager != null:
			GameManager.vibrate_ms(30)
		_show_feedback(Loc.t("fb_double_lock") if doubled else (Loc.t("fb_lock") if _heli_locks < HELI_TARGET_LOCKS else Loc.t("fb_rotor_safe")), Palette.ACCENT_GOLD if doubled else Palette.UI_EMERALD_DARK)
		_update_progress(_heli_locks, HELI_TARGET_LOCKS)
		if _heli_locks >= HELI_TARGET_LOCKS:
			_advance_stage()
	else:
		_register_mistake(Loc.t("fb_too_fast"))


func _refresh_alt_buttons() -> void:
	var l_txt: String = Loc.t("btn_left") if minigame_kind == "heli_balance" else Loc.t("btn_pump")
	var r_txt: String = Loc.t("btn_right") if minigame_kind == "heli_balance" else Loc.t("btn_crank")
	_btn_left.text = ">> %s <<" % l_txt if _alt_expect_left else l_txt
	_btn_right.text = r_txt if _alt_expect_left else ">> %s <<" % r_txt
	_set_btn_palette(
		_btn_left,
		Palette.UI_EMERALD if _alt_expect_left else Palette.UI_SAND_BTN,
		Palette.UI_EMERALD_DARK if _alt_expect_left else Palette.UI_SAND_LIP,
		Palette.FLOUR_WHITE if _alt_expect_left else Palette.UI_ESPRESSO
	)
	_set_btn_palette(
		_btn_right,
		Palette.UI_SAND_BTN if _alt_expect_left else Palette.UI_CORAL,
		Palette.UI_SAND_LIP if _alt_expect_left else Palette.UI_CORAL_DARK,
		Palette.UI_ESPRESSO if _alt_expect_left else Palette.FLOUR_WHITE
	)


func _on_alt_button_pressed(is_left: bool) -> void:
	if not _is_running or _freeze_t > 0.0:
		return
	if not (minigame_kind in ["heli_balance", "plane_crank"]):
		return
	if is_left == _alt_expect_left:
		var gained: int = 2 if (_alt_strokes + 1 < ALT_TARGET_STROKES and _roll_double_action()) else 1
		_alt_strokes = mini(ALT_TARGET_STROKES, _alt_strokes + gained)
		_alt_expect_left = not _alt_expect_left
		if special_workbench_3d != null:
			special_workbench_3d.trigger_alt_stroke(is_left)
			special_workbench_3d.set_alt_state(_alt_strokes, ALT_TARGET_STROKES, _alt_expect_left)
		if AudioManager != null:
			AudioManager.play_sfx("pump_tick" if minigame_kind == "plane_crank" else "wrench_tap", 0.92 + float(_alt_strokes) * 0.10)
		if GameManager != null:
			GameManager.vibrate_ms(22)
		_show_feedback(Loc.t("fb_double") if gained == 2 else (Loc.t("fb_sip") if is_left else Loc.t("fb_brum")), Palette.ACCENT_GOLD if gained == 2 else Palette.UI_EMERALD_DARK)
		_update_progress(_alt_strokes, ALT_TARGET_STROKES)
		_refresh_alt_buttons()
		_update_target_badge()
		if _alt_strokes >= ALT_TARGET_STROKES:
			_advance_stage()
	else:
		_register_mistake(Loc.t("fb_wrong_side"))


func _drone_crack_screen_pos(idx: int) -> Vector2:
	if special_workbench_3d != null and special_workbench_3d.camera != null:
		return _map_vp_pos(special_workbench_3d.get_drone_crack_screen_pos(idx))
	return size * 0.5


func _handle_drone_tap(pos: Vector2) -> void:
	for i: int in 3:
		if _drone_crack_fixed[i]:
			continue
		if pos.distance_to(_drone_crack_screen_pos(i)) <= 66.0:
			_fix_drone_crack(i)
			return
	_register_mistake(Loc.t("fb_miss"))


func _fix_drone_crack(idx: int) -> void:
	_drone_crack_fixed[idx] = true
	_drone_tapes += 1
	var doubled: bool = false
	if _drone_tapes < DRONE_TARGET_TAPES and _roll_double_action():
		for j: int in 3:
			if not _drone_crack_fixed[j]:
				_drone_crack_fixed[j] = true
				_drone_tapes += 1
				doubled = true
				break
	if special_workbench_3d != null:
		special_workbench_3d.set_drone_tape_state(_drone_crack_fixed)
		special_workbench_3d.trigger_drone_bump(idx)
	if AudioManager != null:
		AudioManager.play_sfx("tape_slap", 0.92 + float(_drone_tapes) * 0.10)
	if GameManager != null:
		GameManager.vibrate_ms(26)
	_show_feedback(Loc.t("fb_double_tape") if doubled else (Loc.t("fb_rip") if idx < 2 else Loc.t("fb_cod_safe")), Palette.ACCENT_GOLD if doubled else Palette.UI_EMERALD_DARK)
	_update_progress(_drone_tapes, DRONE_TARGET_TAPES)
	if _drone_tapes >= DRONE_TARGET_TAPES:
		_advance_stage()


func _ship_leak_screen_pos(idx: int) -> Vector2:
	if special_workbench_3d != null and special_workbench_3d.camera != null:
		return _map_vp_pos(special_workbench_3d.get_ship_leak_screen_pos(idx))
	return Vector2((0.26 + float(idx) * 0.24) * size.x, 0.50 * size.y)


func _handle_ship_tap(pos: Vector2) -> void:
	for i: int in 3:
		if _ship_leak_plugged[i]:
			continue
		if pos.distance_to(_ship_leak_screen_pos(i)) <= 66.0:
			_plug_ship_leak(i)
			return
	_register_mistake(Loc.t("fb_splash_miss"))


func _plug_ship_leak(idx: int) -> void:
	_ship_leak_plugged[idx] = true
	_ship_plugs += 1
	var doubled: bool = false
	if _ship_plugs < SHIP_TARGET_PLUGS and _roll_double_action():
		for j: int in 3:
			if not _ship_leak_plugged[j]:
				_ship_leak_plugged[j] = true
				_ship_plugs += 1
				doubled = true
				break
	if special_workbench_3d != null:
		special_workbench_3d.set_ship_leaks_state(_ship_leak_plugged)
		special_workbench_3d.trigger_ship_plug(idx)
	if AudioManager != null:
		AudioManager.play_sfx("water_plug", 0.92 + float(_ship_plugs) * 0.10)
	if GameManager != null:
		GameManager.vibrate_ms(28)
	_show_feedback(Loc.t("fb_double_plug") if doubled else Loc.t("fb_plop_plugged"), Palette.ACCENT_GOLD if doubled else Palette.UI_EMERALD_DARK)
	_update_progress(_ship_plugs, SHIP_TARGET_PLUGS)
	if _ship_plugs >= SHIP_TARGET_PLUGS:
		_advance_stage()


# =============================================================================
# V13..V17 UNIQUE TOUCH / DRAG / SWIPE / SCRUB / SPIN / SLINGSHOT / MEMORY
# =============================================================================

func _ext() -> Node3D:
	return special_workbench_3d.ext if special_workbench_3d != null else null


func _screen_to_wb_xz(pos: Vector2) -> Vector2:
	var w: float = maxf(10.0, size.x)
	var h: float = maxf(10.0, size.y)
	return Vector2(lerpf(-0.56, 0.56, clampf(pos.x / w, 0.0, 1.0)), lerpf(-0.28, 0.32, clampf(pos.y / h, 0.0, 1.0)))


func _route_ext_pointer_event(event: InputEvent) -> void:
	if event is InputEventScreenTouch:
		var st: InputEventScreenTouch = event as InputEventScreenTouch
		if st.pressed:
			_ext_pointer_down(st.position)
		else:
			_ext_pointer_up(st.position)
		_hit_layer.accept_event()
	elif event is InputEventScreenDrag:
		_ext_pointer_move((event as InputEventScreenDrag).position)
		_hit_layer.accept_event()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT:
			if mb.pressed:
				_ext_pointer_down(mb.position)
			else:
				_ext_pointer_up(mb.position)
			_hit_layer.accept_event()
	elif event is InputEventMouseMotion:
		_ext_pointer_move((event as InputEventMouseMotion).position)


func _ext_pointer_down(pos: Vector2) -> void:
	if _freeze_t > 0.0 or _ext() == null:
		return
	_ext_drag_pos = pos
	_ext_drag_start = pos
	match minigame_kind:
		"tank_belt":
			for i: int in 2:
				if _belt_placed[i]:
					continue
				var lp: Vector2 = _map_vp_pos(_ext().call("get_belt_link_screen_pos", i) as Vector2)
				if pos.distance_to(lp) <= 88.0:
					_belt_drag_idx = i
					return
		"tank_cork":
			var cp: Vector2 = _map_vp_pos(_ext().call("get_cork_screen_pos") as Vector2)
			if pos.distance_to(cp) <= 135.0 or pos.x >= size.x * 0.42:
				_cork_dragging = true
		"dozer_mud":
			_mud_scrubbing = true
			_scrub_mud_at(pos)
		"dozer_rocks":
			for i: int in 3:
				if _rocks_gone[i]:
					continue
				var rp: Vector2 = _map_vp_pos(_ext().call("get_rock_screen_pos", i) as Vector2)
				if pos.distance_to(rp) <= 86.0:
					_rock_drag_idx = i
					return
		"fork_crank":
			var ctr: Vector2 = _map_vp_pos(_ext().call("get_crank_center_screen_pos") as Vector2)
			if pos.distance_to(ctr) <= 165.0 or pos.x >= size.x * 0.42:
				_crank_dragging = true
				_crank_prev_ang = (pos - ctr).angle()
		"barrow_nails":
			for i: int in 3:
				if _nails_popped[i]:
					continue
				var np: Vector2 = _map_vp_pos(_ext().call("get_nail_screen_pos", i) as Vector2)
				if pos.distance_to(np) <= 82.0:
					_nail_drag_idx = i
					return
		"barrow_toss":
			_toss_aiming = true
			_toss_aim_vec = Vector2.ZERO
		"ufo_wires":
			for i: int in 2:
				if _wires_done[i]:
					continue
				var lp: Vector2 = _map_vp_pos(_ext().call("get_wire_left_screen_pos", i) as Vector2)
				if pos.distance_to(lp) <= 88.0:
					_wire_drag_idx = i
					return


func _ext_pointer_move(pos: Vector2) -> void:
	if _freeze_t > 0.0 or _ext() == null:
		return
	var comp_mult: float = GameManager.get_compressor_rate_multiplier() if GameManager != null else 1.0
	_ext_drag_pos = pos
	match minigame_kind:
		"tank_belt":
			if _belt_drag_idx >= 0:
				_ext().call("set_belt_state", _belt_placed, _belt_drag_idx, _screen_to_wb_xz(pos))
		"tank_cork":
			if _cork_dragging and not _cork_popped:
				var dx: float = maxf(0.0, pos.x - _ext_drag_start.x)
				_cork_pull = clampf((dx / 110.0) * comp_mult, 0.0, 1.0)
				_ext().call("set_cork_pull", _cork_pull, false)
				_update_progress(int(round(_cork_pull * 100.0)), 100)
				if _cork_pull >= 0.99:
					_pop_tank_cork()
		"dozer_mud":
			if _mud_scrubbing:
				_scrub_mud_at(pos)
		"dozer_rocks":
			if _rock_drag_idx >= 0:
				var dv: Vector2 = pos - _ext_drag_start
				if dv.length() >= 42.0:
					var r_idx: int = _rock_drag_idx
					_rock_drag_idx = -1
					_flick_rock(r_idx, dv)
		"fork_crank":
			if _crank_dragging:
				var ctr: Vector2 = _map_vp_pos(_ext().call("get_crank_center_screen_pos") as Vector2)
				var v: Vector2 = pos - ctr
				if v.length() >= 18.0:
					var cur_a: float = v.angle()
					var raw_da: float = angle_difference(_crank_prev_ang, cur_a)
					var da: float = absf(raw_da)
					_crank_prev_ang = cur_a
					_crank_angle -= raw_da
					_crank_pct = minf(1.0, _crank_pct + (da / (TAU * 1.15)) * comp_mult)
					_ext().call("set_crank_state", _crank_pct, _crank_angle)
					_update_progress(int(round(_crank_pct * 100.0)), 100)
					if _crank_pct >= 1.0:
						_crank_dragging = false
						if AudioManager != null:
							AudioManager.play_sfx("pump_tick", 1.2)
						_show_feedback(Loc.t("fb_wind"), Palette.UI_EMERALD_DARK)
						_advance_stage()
		"barrow_nails":
			if _nail_drag_idx >= 0:
				var dy_up: float = maxf(0.0, _ext_drag_start.y - pos.y)
				var p_val: float = clampf((dy_up / 75.0) * comp_mult, 0.0, 1.0)
				_nails_pull[_nail_drag_idx] = p_val
				_ext().call("set_nail_pull", _nail_drag_idx, p_val, false)
				if p_val >= 0.99:
					var n_i: int = _nail_drag_idx
					_nail_drag_idx = -1
					_pop_nail(n_i)
		"barrow_toss":
			if _toss_aiming:
				var pull: Vector2 = pos - _ext_drag_start
				_toss_aim_vec = Vector2(clampf(pull.x / 110.0, -1.0, 1.0), clampf(pull.y / 110.0, 0.0, 1.0))
				_ext().call("set_toss_state", _toss_tray_x, true, _toss_aim_vec)
		"ufo_wires":
			if _wire_drag_idx >= 0:
				_ext().call("set_wires_state", _wires_done, _wire_drag_idx, _screen_to_wb_xz(pos))


func _ext_pointer_up(pos: Vector2) -> void:
	if _ext() == null:
		reset_hold_state()
		return
	var patch_mult: float = GameManager.get_patch_zone_multiplier() if GameManager != null else 1.0
	match minigame_kind:
		"tank_belt":
			if _belt_drag_idx >= 0:
				var sp: Vector2 = _map_vp_pos(_ext().call("get_belt_slot_screen_pos", _belt_drag_idx) as Vector2)
				if pos.distance_to(sp) <= 92.0 * patch_mult:
					_snap_belt_link(_belt_drag_idx)
				else:
					_ext().call("set_belt_state", _belt_placed, -1, Vector2.ZERO)
				_belt_drag_idx = -1
		"tank_cork":
			_cork_dragging = false
			if not _cork_popped and _cork_pull < 0.99:
				_cork_pull = 0.0
				_ext().call("set_cork_pull", 0.0, false)
				_update_progress(0, 100)
		"dozer_mud":
			_mud_scrubbing = false
		"dozer_rocks":
			_rock_drag_idx = -1
		"fork_crank":
			_crank_dragging = false
		"barrow_nails":
			if _nail_drag_idx >= 0 and not _nails_popped[_nail_drag_idx]:
				_nails_pull[_nail_drag_idx] = 0.0
				_ext().call("set_nail_pull", _nail_drag_idx, 0.0, false)
			_nail_drag_idx = -1
		"barrow_toss":
			if _toss_aiming:
				_toss_aiming = false
				if _toss_aim_vec.y >= 0.22:
					_launch_cement_sack()
				else:
					_ext().call("set_toss_state", _toss_tray_x, false, Vector2.ZERO)
		"ufo_wires":
			if _wire_drag_idx >= 0:
				var rp: Vector2 = _map_vp_pos(_ext().call("get_wire_right_screen_pos", _wire_drag_idx) as Vector2)
				if pos.distance_to(rp) <= 88.0 * patch_mult:
					_snap_wire(_wire_drag_idx)
				else:
					_ext().call("set_wires_state", _wires_done, -1, Vector2.ZERO)
				_wire_drag_idx = -1


func _snap_belt_link(i: int) -> void:
	_belt_placed[i] = true
	if _ext() != null:
		_ext().call("trigger_belt_snap", i)
	if _roll_double_action():
		for j: int in 2:
			_belt_placed[j] = true
	if _ext() != null:
		_ext().call("set_belt_state", _belt_placed, -1, Vector2.ZERO)
	var cnt: int = int(_belt_placed[0]) + int(_belt_placed[1])
	_update_progress(cnt, 2)
	if AudioManager != null:
		AudioManager.play_sfx("metal_clang", 1.0 + float(cnt) * 0.14)
	_show_feedback(Loc.t("fb_snap"), Palette.UI_EMERALD_DARK)
	if cnt >= 2:
		_advance_stage()


func _pop_tank_cork() -> void:
	_cork_popped = true
	_cork_dragging = false
	if _ext() != null:
		_ext().call("set_cork_pull", 1.0, true)
	if AudioManager != null:
		AudioManager.play_sfx("tire_pop", 0.92)
	_show_feedback(Loc.t("fb_cork_pop"), Palette.ACCENT_GOLD)
	_advance_stage()


func _scrub_mud_at(pos: Vector2) -> void:
	var comp_mult: float = GameManager.get_compressor_rate_multiplier() if GameManager != null else 1.0
	var rad: float = 64.0 * comp_mult
	var any_new: bool = false
	for i: int in 5:
		if _mud_cleaned[i]:
			continue
		var mp: Vector2 = _map_vp_pos(_ext().call("get_mud_screen_pos", i) as Vector2)
		if pos.distance_to(mp) <= rad:
			_mud_cleaned[i] = true
			any_new = true
			if _roll_double_action():
				for j: int in 5:
					if not _mud_cleaned[j]:
						_mud_cleaned[j] = true
						break
	if _ext() != null:
		_ext().call("set_mud_state", _mud_cleaned, true, _screen_to_wb_xz(pos))
	var cnt: int = 0
	for c: bool in _mud_cleaned:
		if c:
			cnt += 1
	_update_progress(cnt, 5)
	if any_new:
		if AudioManager != null:
			AudioManager.play_sfx("tape_slap", 1.0 + float(cnt) * 0.08, -4.0)
		_show_feedback(Loc.t("fb_clean"), Palette.UI_EMERALD_DARK)
	if cnt >= 5:
		_advance_stage()


func _flick_rock(i: int, dir_2d: Vector2) -> void:
	if _rocks_gone[i]:
		return
	_rocks_gone[i] = true
	if _ext() != null:
		_ext().call("trigger_rock_flick", i, dir_2d)
	if _roll_double_action():
		for j: int in 3:
			if not _rocks_gone[j]:
				_rocks_gone[j] = true
				if _ext() != null:
					_ext().call("trigger_rock_flick", j, Vector2(1.0 if j == 2 else -1.0, -1.0))
				break
	var cnt: int = 0
	for g: bool in _rocks_gone:
		if g:
			cnt += 1
	_update_progress(cnt, 3)
	if AudioManager != null:
		AudioManager.play_sfx("metal_clang", 0.95 + float(cnt) * 0.14)
	_show_feedback(Loc.t("fb_yeet"), Palette.UI_EMERALD_DARK)
	if cnt >= 3:
		_advance_stage()


func _handle_fork_stack_tap() -> void:
	var patch_mult: float = GameManager.get_patch_zone_multiplier() if GameManager != null else 1.0
	var tol: float = clampf(0.145 * patch_mult, 0.145, 0.25)
	if absf(_stack_crate_x) <= tol:
		_stack_count += 1
		if _ext() != null:
			_ext().call("trigger_stack_drop", _stack_crate_x, true)
			_ext().call("set_stack_state", _stack_crate_x, _stack_count)
		_update_progress(_stack_count, 2)
		if AudioManager != null:
			AudioManager.play_sfx("patch_good", 0.95 + float(_stack_count) * 0.15)
		_show_feedback(Loc.t("fb_stacked"), Palette.UI_EMERALD_DARK)
		if _stack_count >= 2:
			_advance_stage()
	else:
		if _ext() != null:
			_ext().call("trigger_stack_drop", _stack_crate_x, false)
		_register_mistake(Loc.t("fb_miss"))


func _pop_nail(i: int) -> void:
	_nails_popped[i] = true
	if _ext() != null:
		_ext().call("set_nail_pull", i, 1.0, true)
	if _roll_double_action():
		for j: int in 3:
			if not _nails_popped[j]:
				_nails_popped[j] = true
				if _ext() != null:
					_ext().call("set_nail_pull", j, 1.0, true)
				break
	var cnt: int = 0
	for p: bool in _nails_popped:
		if p:
			cnt += 1
	_update_progress(cnt, 3)
	if AudioManager != null:
		AudioManager.play_sfx("wrench_tap", 1.05 + float(cnt) * 0.15)
	_show_feedback(Loc.t("fb_yank"), Palette.UI_EMERALD_DARK)
	if cnt >= 3:
		_advance_stage()


func _launch_cement_sack() -> void:
	var patch_mult: float = GameManager.get_patch_zone_multiplier() if GameManager != null else 1.0
	var tx: float = clampf(-_toss_aim_vec.x * 0.56, -0.44, 0.44)
	var tz: float = lerpf(0.04, -0.26, clampf(_toss_aim_vec.y, 0.0, 1.0))
	var hit: bool = absf(tx - _toss_tray_x) <= 0.24 * patch_mult and tz <= -0.02
	if _ext() != null:
		_ext().call("trigger_toss_launch", Vector2(tx, tz), hit)
	if hit:
		var gained: int = 2 if (_toss_hits == 0 and _roll_double_action()) else 1
		_toss_hits = mini(2, _toss_hits + gained)
		_update_progress(_toss_hits, 2)
		if AudioManager != null:
			AudioManager.play_sfx("water_plug", 1.0 + float(_toss_hits) * 0.15)
		_show_feedback(Loc.t("fb_goal"), Palette.ACCENT_GOLD)
		if _toss_hits >= 2:
			_advance_stage()
	else:
		_register_mistake(Loc.t("fb_miss"))


func _snap_wire(i: int) -> void:
	_wires_done[i] = true
	if _ext() != null:
		_ext().call("trigger_wire_snap", i)
	if _roll_double_action():
		for j: int in 2:
			_wires_done[j] = true
	if _ext() != null:
		_ext().call("set_wires_state", _wires_done, -1, Vector2.ZERO)
	var cnt: int = int(_wires_done[0]) + int(_wires_done[1])
	_update_progress(cnt, 2)
	if AudioManager != null:
		AudioManager.play_sfx("drone_buzz", 1.15, -3.5)
	_show_feedback(Loc.t("fb_connected"), Palette.UI_EMERALD_DARK)
	if cnt >= 2:
		_advance_stage()


func _start_simon_demo() -> void:
	_simon_demo_active = true
	_simon_play_idx = 0
	_simon_play_timer = 0.26
	_simon_input_idx = 0
	if _ext() != null:
		_ext().call("set_simon_progress", 0)


func _handle_ufo_simon_tap(pos: Vector2) -> void:
	if _simon_demo_active or _ext() == null:
		return
	var best_i: int = -1
	var best_d: float = 9999.0
	for i: int in 3:
		var dp: Vector2 = _map_vp_pos(_ext().call("get_simon_dome_screen_pos", i) as Vector2)
		var d: float = pos.distance_to(dp)
		if d < best_d:
			best_d = d
			best_i = i
	if best_i == -1 or best_d > 110.0:
		return
	_ext().call("trigger_simon_flash", best_i, 0.22)
	if best_i == _simon_seq[_simon_input_idx]:
		if AudioManager != null:
			AudioManager.play_sfx("wrench_tap", 0.90 + float(best_i) * 0.28, -2.5)
		_simon_input_idx += 1
		_ext().call("set_simon_progress", _simon_input_idx)
		_update_progress(_simon_input_idx, 3)
		_show_feedback(Loc.t("fb_beep"), Palette.UI_EMERALD_DARK)
		if _simon_input_idx >= 3:
			_advance_stage()
	else:
		_register_mistake(Loc.t("fb_watch"))
		_start_simon_demo()
		_update_progress(0, 3)
