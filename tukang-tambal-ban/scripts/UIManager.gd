class_name UIManager
extends Node

## UIManager: Mengelola seluruh antarmuka portrait 540x960 (CanvasLayer hierarchy),
## safe-area Android, tipografi Nunito (SIL OFL 1.1) yang hangat, estetik, cozy,
## dan mudah terbaca (tanpa outline kartun kasar atau kotak bertumpuk berlebihan).

signal start_shift_requested()
signal pause_requested()
signal resume_requested()
signal turbo_requested()
signal revive_accepted()
signal revive_declined()
signal overtime_accepted()
signal overtime_declined()
signal continue_to_shop_requested()
signal next_day_requested()
signal return_to_menu_requested()

const LAYER_HUD: int = 10
const LAYER_MENU: int = 15
const LAYER_MODAL: int = 20
const LAYER_SYSTEM: int = 30

const HEART_FULL: String = "♥"
const HEART_EMPTY: String = "♡"

var hud_layer: CanvasLayer = null
var menu_layer: CanvasLayer = null
var modal_layer: CanvasLayer = null
var system_layer: CanvasLayer = null

# Gameplay HUD references
var hud_root: Control = null
var safe_margin_top: MarginContainer = null
var stars_label: Label = null
var timer_label: Label = null
var money_label: Label = null
var day_hud_label: Label = null
var turbo_btn: Button = null
var pause_btn: Button = null
var stage_indicator_panels: Array[PanelContainer] = []
var stage_indicator_labels: Array[Label] = []
var _style_stage_active: StyleBoxFlat = null
var _style_stage_done: StyleBoxFlat = null
var _style_stage_idle: StyleBoxFlat = null

var stage_panel: PanelContainer = null
var stage_idle_label: Label = null
var workbench_frame: PanelContainer = null
var workbench_3d: Workbench3D = null
var stage_1: Stage1Bolts = null
var stage_2: Stage2Patch = null
var stage_3: Stage3Pump = null

# Pooled HUD feedback (floating patience cards & floating texts)
var _patience_cards: Array[PanelContainer] = []
var _patience_bars: Array[ProgressBar] = []
var _patience_fills: Array[StyleBoxFlat] = []
var _patience_labels: Array[Label] = []
var _floating_pool: Array[Label] = []
var _floating_cursor: int = 0

# Menu & Modal screens
var main_menu_panel: Control = null
var menu_day_label: Label = null
var menu_money_label: Label = null
var menu_status_label: Label = null
var menu_sultan_badge: Label = null

var recap_modal: Control = null
var recap_title_label: Label = null
var recap_earned_label: Label = null
var recap_served_label: Label = null
var recap_double_btn: Button = null
var recap_continue_btn: Button = null

var shop_modal: Control = null
var shop_money_label: Label = null
var shop_tabs: TabContainer = null
var shop_next_day_btn: Button = null
var _upgrade_rows: Dictionary[String, Dictionary] = {}
var _cosmetic_rows: Dictionary[String, Dictionary] = {}
var _iap_rows: Dictionary[String, Dictionary] = {}

var settings_modal: Control = null
var _sfx_toggle: Button = null
var _vib_toggle: Button = null
var _motion_toggle: Button = null
var _quality_opt: OptionButton = null

var pause_modal: Control = null
var revive_modal: Control = null
var overtime_modal: Control = null
var confirm_exit_modal: Control = null
var loading_overlay: Control = null
var loading_label: Label = null
var ad_overlay: Control = null
var ad_overlay_label: Label = null
var error_screen: Control = null
var error_msg_label: Label = null

var _modal_stack: Array[String] = []
var _last_safe_rect: Rect2i = Rect2i()
var _last_win_size: Vector2i = Vector2i()
var _last_timer_sec: int = -1
var _last_turbo_cd: int = -1
var _last_turbo_ready: bool = false
var _last_stage_idx: int = -1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_layers()
	_build_hud()
	_build_menus()
	_build_modals()
	_build_system_overlays()
	_connect_signals()
	_apply_safe_area_if_changed()
	_sync_initial_state()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back_request()


func _build_layers() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "HudLayer"
	hud_layer.layer = LAYER_HUD
	hud_layer.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(hud_layer)

	menu_layer = CanvasLayer.new()
	menu_layer.name = "MenuLayer"
	menu_layer.layer = LAYER_MENU
	menu_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(menu_layer)

	modal_layer = CanvasLayer.new()
	modal_layer.name = "ModalLayer"
	modal_layer.layer = LAYER_MODAL
	modal_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(modal_layer)

	system_layer = CanvasLayer.new()
	system_layer.name = "SystemLayer"
	system_layer.layer = LAYER_SYSTEM
	system_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(system_layer)


func _make_card_style(
	bg: Color,
	border: Color = Palette.UI_WALNUT_BORDER,
	radius: int = 20,
	border_w: int = 2,
	bottom_w: int = 5,
	margin: int = 12,
	shadow_sz: int = 8
) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.border_width_bottom = bottom_w if bottom_w >= 0 else border_w
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	if shadow_sz > 0:
		sb.shadow_color = Color(0.18, 0.10, 0.04, 0.16)
		sb.shadow_size = shadow_sz
		sb.shadow_offset = Vector2(0, 3)
	return sb


func _make_inset_style(bg: Color = Palette.UI_CREAM_INSET, radius: int = 14, margin: int = 10, border_col: Color = Palette.UI_INSET_BORDER) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	return sb


func _style_label(
	lbl: Label,
	font_sz: int,
	col: Color = Palette.UI_ESPRESSO,
	weight: String = "bold"
) -> void:
	match weight:
		"display":
			lbl.add_theme_font_override("font", Palette.font_display())
		"medium":
			lbl.add_theme_font_override("font", Palette.font_medium())
		_:
			lbl.add_theme_font_override("font", Palette.font_bold())
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_constant_override("outline_size", 0)


func _make_button(
	label_text: String,
	bg: Color,
	text_col: Color = Palette.UI_ESPRESSO,
	min_size: Vector2 = Vector2(48, 48),
	font_sz: int = 16
) -> Button:
	var btn := Button.new()
	btn.theme = Palette.ui_theme()
	btn.text = label_text
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_ALL

	var actual_bg: Color = bg
	var lip_col: Color = bg.darkened(0.22)
	var final_text_col: Color = text_col

	if bg == Palette.UI_AMBER or bg == Palette.ACCENT_GOLD:
		actual_bg = Palette.UI_AMBER
		lip_col = Palette.UI_AMBER_DARK
		final_text_col = Palette.UI_ESPRESSO
	elif bg == Palette.UI_EMERALD or bg == Palette.MINT:
		actual_bg = Palette.UI_EMERALD
		lip_col = Palette.UI_EMERALD_DARK
		final_text_col = Palette.FLOUR_WHITE
	elif bg == Palette.UI_CORAL:
		actual_bg = Palette.UI_CORAL
		lip_col = Palette.UI_CORAL_DARK
		final_text_col = Palette.FLOUR_WHITE
	else:
		actual_bg = Palette.UI_SAND_BTN
		lip_col = Palette.UI_SAND_LIP
		final_text_col = Palette.UI_ESPRESSO

	btn.add_theme_font_override("font", Palette.font_display())
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", final_text_col)
	btn.add_theme_color_override("font_hover_color", final_text_col)
	btn.add_theme_color_override("font_pressed_color", final_text_col)
	btn.add_theme_color_override("font_focus_color", final_text_col)
	btn.add_theme_color_override("font_disabled_color", Color("7A6048"))
	btn.add_theme_constant_override("outline_size", 0)

	var sb_n := _make_card_style(actual_bg, lip_col, 15, 2, 5, 8, 3)
	var sb_h := _make_card_style(actual_bg.lightened(0.04), lip_col, 15, 2, 5, 8, 3)
	var sb_p := _make_card_style(actual_bg.darkened(0.08), lip_col, 15, 2, 2, 8, 1)
	var sb_d := _make_card_style(Color("E5D7BF"), Color("C8B393"), 15, 1, 3, 8, 0)
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("focus", sb_n)
	btn.add_theme_stylebox_override("pressed", sb_p)
	btn.add_theme_stylebox_override("disabled", sb_d)

	btn.button_down.connect(func() -> void:
		if GameManager != null and GameManager.is_reduced_motion():
			return
		btn.pivot_offset = btn.size * 0.5
		btn.scale = Vector2(0.97, 0.97)
	)
	btn.button_up.connect(func() -> void:
		if GameManager != null and GameManager.is_reduced_motion():
			btn.scale = Vector2.ONE
			return
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	return btn


func _make_tier_badge(top_tag: String, main_val: String, bg_col: Color, border_col: Color) -> Dictionary:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(54, 54)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var is_dark_stamp: bool = bg_col.get_luminance() < 0.35
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(13)
	sb.set_content_margin_all(4)
	box.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", -2)
	box.add_child(vb)

	var cap := Label.new()
	cap.text = top_tag
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(cap, 9, Color("DEC3A4") if is_dark_stamp else Palette.UI_MUTED_INK, "bold")
	vb.add_child(cap)

	var val := Label.new()
	val.text = main_val
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(val, 18, Color("F8C668") if is_dark_stamp else Palette.UI_ESPRESSO, "display")
	vb.add_child(val)

	return {"box": box, "val_label": val}


func _make_divider() -> ColorRect:
	var div := ColorRect.new()
	div.color = Color("E2D2BA")
	div.custom_minimum_size = Vector2(0, 1)
	return div


func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.name = "HudRoot"
	hud_root.theme = Palette.ui_theme()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	hud_layer.add_child(hud_root)

	# Pooled 3D-projected patience cards (bersih, minimalis, cozy)
	var bar_holder := Control.new()
	bar_holder.name = "PatienceBarHolder"
	bar_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(bar_holder)

	for i: int in 3:
		var p_card := PanelContainer.new()
		p_card.name = "PatienceCard_%d" % i
		p_card.custom_minimum_size = Vector2(114.0, 36.0)
		p_card.size = Vector2(114.0, 36.0)
		p_card.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p_card.visible = false
		var card_sb := _make_card_style(Color(0.98, 0.96, 0.91, 0.95), Palette.UI_WALNUT_BORDER, 10, 1, 3, 4, 3)
		p_card.add_theme_stylebox_override("panel", card_sb)
		bar_holder.add_child(p_card)
		_patience_cards.append(p_card)

		var card_vb := VBoxContainer.new()
		card_vb.add_theme_constant_override("separation", 2)
		card_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p_card.add_child(card_vb)

		var tag_lbl := Label.new()
		tag_lbl.name = "PatienceTag_%d" % i
		tag_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_label(tag_lbl, 11, Palette.UI_ESPRESSO, "bold")
		tag_lbl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		card_vb.add_child(tag_lbl)
		_patience_labels.append(tag_lbl)

		var pb := ProgressBar.new()
		pb.name = "PatienceBar_%d" % i
		pb.min_value = 0.0
		pb.max_value = 1.0
		pb.value = 1.0
		pb.show_percentage = false
		pb.custom_minimum_size = Vector2(100.0, 7.0)
		pb.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var bg_sb := StyleBoxFlat.new()
		bg_sb.bg_color = Color("DECBB2")
		bg_sb.set_corner_radius_all(4)
		var fill_sb := StyleBoxFlat.new()
		fill_sb.bg_color = Palette.UI_EMERALD
		fill_sb.set_corner_radius_all(4)
		pb.add_theme_stylebox_override("background", bg_sb)
		pb.add_theme_stylebox_override("fill", fill_sb)
		card_vb.add_child(pb)
		_patience_bars.append(pb)
		_patience_fills.append(fill_sb)

	# Pooled floating text labels
	for f_i: int in 10:
		var fl := Label.new()
		fl.name = "FloatText_%d" % f_i
		fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_label(fl, 21, Palette.UI_ESPRESSO, "display")
		fl.size = Vector2(240.0, 34.0)
		fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fl.visible = false
		hud_root.add_child(fl)
		_floating_pool.append(fl)

	# Safe-Area Top Margin Container untuk HUD Atas
	safe_margin_top = MarginContainer.new()
	safe_margin_top.name = "SafeTopMargin"
	safe_margin_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	safe_margin_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(safe_margin_top)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 6)
	top_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_margin_top.add_child(top_vbox)

	var top_bar_panel := PanelContainer.new()
	top_bar_panel.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_WALNUT_BORDER, 18, 2, 4, 6, 5))
	top_vbox.add_child(top_bar_panel)

	var top_row := HBoxContainer.new()
	top_row.add_theme_constant_override("separation", 6)
	top_bar_panel.add_child(top_row)

	# Pill 1: Reputasi (Kiri)
	var rep_pill := PanelContainer.new()
	rep_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rep_pill.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CREAM_INSET, 12, 4))
	top_row.add_child(rep_pill)

	var rep_vb := VBoxContainer.new()
	rep_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	rep_vb.add_theme_constant_override("separation", -1)
	rep_pill.add_child(rep_vb)

	var rep_cap := Label.new()
	rep_cap.text = "Reputasi"
	rep_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(rep_cap, 10, Palette.UI_MUTED_INK, "medium")
	rep_vb.add_child(rep_cap)

	stars_label = Label.new()
	stars_label.name = "StarsLabel"
	stars_label.text = "♥ ♥ ♥"
	stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(stars_label, 18, Palette.UI_CORAL, "display")
	rep_vb.add_child(stars_label)

	# Pill 2: Hari & Timer Shift (Tengah)
	var time_pill := PanelContainer.new()
	time_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	time_pill.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_HONEY_TINT, 12, 4, Color("DFC18B")))
	top_row.add_child(time_pill)

	var time_vb := VBoxContainer.new()
	time_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	time_vb.add_theme_constant_override("separation", -2)
	time_pill.add_child(time_vb)

	day_hud_label = Label.new()
	day_hud_label.text = "Hari 1"
	day_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(day_hud_label, 10, Palette.UI_MUTED_INK, "bold")
	time_vb.add_child(day_hud_label)

	timer_label = Label.new()
	timer_label.name = "ShiftTimerLabel"
	timer_label.text = "01:00"
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(timer_label, 20, Palette.UI_ESPRESSO, "display")
	time_vb.add_child(timer_label)

	# Pill 3: Kas Bengkel (Kanan)
	var cash_pill := PanelContainer.new()
	cash_pill.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cash_pill.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_SAGE_TINT, 12, 4, Color("BFD6C5")))
	top_row.add_child(cash_pill)

	var cash_vb := VBoxContainer.new()
	cash_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cash_vb.add_theme_constant_override("separation", -1)
	cash_pill.add_child(cash_vb)

	var cash_cap := Label.new()
	cash_cap.text = "Kas Bengkel"
	cash_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(cash_cap, 10, Palette.UI_MUTED_INK, "medium")
	cash_vb.add_child(cash_cap)

	money_label = Label.new()
	money_label.name = "MoneyLabel"
	money_label.text = "Rp 0"
	money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(money_label, 16, Palette.UI_EMERALD_DARK, "display")
	cash_vb.add_child(money_label)

	pause_btn = _make_button("II", Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(50, 50), 17)
	pause_btn.name = "PauseButton"
	pause_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		pause_requested.emit()
	)
	top_row.add_child(pause_btn)

	# Baris sub-HUD kanan: Tombol Boost Turbo
	var sub_row := HBoxContainer.new()
	sub_row.alignment = BoxContainer.ALIGNMENT_END
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_child(sub_row)

	turbo_btn = _make_button("Turbo 2x (Iklan)", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(162, 48), 14)
	turbo_btn.name = "TurboButton"
	turbo_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		turbo_requested.emit()
	)
	sub_row.add_child(turbo_btn)

	# Area bawah ~47% layar: Indikator 3 Pill Tahap + Panel Mini-Game
	var bottom_dock := VBoxContainer.new()
	bottom_dock.name = "BottomThumbDock"
	bottom_dock.anchor_left = 0.0
	bottom_dock.anchor_top = 0.53
	bottom_dock.anchor_right = 1.0
	bottom_dock.anchor_bottom = 1.0
	bottom_dock.offset_left = 12.0
	bottom_dock.offset_right = -12.0
	bottom_dock.offset_top = 0.0
	bottom_dock.offset_bottom = -10.0
	bottom_dock.add_theme_constant_override("separation", 6)
	hud_root.add_child(bottom_dock)

	_style_stage_active = _make_card_style(Palette.UI_AMBER, Palette.UI_AMBER_DARK, 12, 2, 4, 4, 2)
	_style_stage_done = _make_card_style(Palette.UI_EMERALD, Palette.UI_EMERALD_DARK, 12, 2, 4, 4, 1)
	_style_stage_idle = _make_inset_style(Palette.UI_CREAM_INSET, 12, 4)

	var stage_hbox := HBoxContainer.new()
	stage_hbox.alignment = BoxContainer.ALIGNMENT_CENTER
	stage_hbox.add_theme_constant_override("separation", 6)
	bottom_dock.add_child(stage_hbox)

	for s_name: String in ["1. Baut", "2. Tambal", "3. Pompa"]:
		var sp := PanelContainer.new()
		sp.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sp.custom_minimum_size = Vector2(0, 38)
		sp.add_theme_stylebox_override("panel", _style_stage_idle)
		stage_hbox.add_child(sp)
		stage_indicator_panels.append(sp)

		var sl := Label.new()
		sl.text = s_name
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_style_label(sl, 14, Palette.UI_MUTED_INK, "bold")
		sp.add_child(sl)
		stage_indicator_labels.append(sl)

	stage_panel = PanelContainer.new()
	stage_panel.size_flags_vertical = Control.SIZE_EXPAND_FILL
	stage_panel.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_WALNUT_BORDER, 22, 2, 6, 12, 7))
	bottom_dock.add_child(stage_panel)

	var stage_stack := Control.new()
	stage_stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_panel.add_child(stage_stack)

	stage_idle_label = Label.new()
	stage_idle_label.text = "Menunggu pelanggan masuk ke Slot 1..."
	stage_idle_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	stage_idle_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(stage_idle_label, 17, Palette.UI_MUTED_INK, "medium")
	stage_idle_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_stack.add_child(stage_idle_label)

	# SubViewport tunggal Meja Kerja 3D Close-Up (msaa_3d = MSAA_DISABLED sesuai Android Guide §A.1.2)
	workbench_frame = PanelContainer.new()
	workbench_frame.name = "Workbench3DFrame"
	workbench_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	workbench_frame.offset_left = 4.0
	workbench_frame.offset_right = -4.0
	workbench_frame.offset_top = 30.0
	workbench_frame.offset_bottom = -28.0
	workbench_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	workbench_frame.visible = false
	workbench_frame.add_theme_stylebox_override("panel", _make_inset_style(Color("EFE2CC"), 14, 2, Palette.UI_WALNUT_BORDER))
	stage_stack.add_child(workbench_frame)

	var sv_container := SubViewportContainer.new()
	sv_container.name = "WorkbenchViewportContainer"
	sv_container.stretch = true
	sv_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	workbench_frame.add_child(sv_container)

	var sv := SubViewport.new()
	sv.name = "WorkbenchSubViewport"
	sv.size = Vector2i(480, 240)
	sv.msaa_3d = Viewport.MSAA_DISABLED
	sv.own_world_3d = true
	sv.handle_input_locally = false
	sv.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
	sv_container.add_child(sv)

	workbench_3d = Workbench3D.new()
	workbench_3d.name = "Workbench3D"
	sv.add_child(workbench_3d)

	stage_1 = Stage1Bolts.new()
	stage_1.name = "Stage1Bolts"
	stage_1.workbench_3d = workbench_3d
	stage_1.workbench_rect_control = workbench_frame
	stage_1.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_stack.add_child(stage_1)

	stage_2 = Stage2Patch.new()
	stage_2.name = "Stage2Patch"
	stage_2.workbench_3d = workbench_3d
	stage_2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_stack.add_child(stage_2)

	stage_3 = Stage3Pump.new()
	stage_3.name = "Stage3Pump"
	stage_3.workbench_3d = workbench_3d
	stage_3.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_stack.add_child(stage_3)


func _build_menus() -> void:
	main_menu_panel = Control.new()
	main_menu_panel.name = "MainMenu"
	main_menu_panel.theme = Palette.ui_theme()
	main_menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_layer.add_child(main_menu_panel)

	# 1. Kapsul Judul Atas yang Ringkas, Cozy, dan Estetik (tidak menutupi diorama 3D)
	var title_banner := PanelContainer.new()
	title_banner.anchor_left = 0.09
	title_banner.anchor_top = 0.014
	title_banner.anchor_right = 0.91
	title_banner.anchor_bottom = 0.114
	title_banner.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_WALNUT_BORDER, 22, 2, 5, 8, 6))
	main_menu_panel.add_child(title_banner)

	var t_vbox := VBoxContainer.new()
	t_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	t_vbox.add_theme_constant_override("separation", 3)
	title_banner.add_child(t_vbox)

	var game_title := Label.new()
	game_title.text = "Tukang Tambal Ban"
	game_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(game_title, 24, Palette.UI_ESPRESSO, "display")
	t_vbox.add_child(game_title)

	var sub_pill := PanelContainer.new()
	sub_pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	sub_pill.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CORAL, 8, 3, Palette.UI_CORAL_DARK))
	t_vbox.add_child(sub_pill)

	var sub_title := Label.new()
	sub_title.text = "   BENGKEL KILAT PINGGIR JALAN   "
	sub_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(sub_title, 11, Palette.FLOUR_WHITE, "display")
	sub_pill.add_child(sub_title)

	# 2. Kartu Menu Bawah yang Bersih & Hangat (tanpa kotak bertumpuk berlebihan)
	var card := PanelContainer.new()
	card.anchor_left = 0.055
	card.anchor_top = 0.672
	card.anchor_right = 0.945
	card.anchor_bottom = 0.958
	card.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_WALNUT_BORDER, 24, 2, 6, 14, 8))
	main_menu_panel.add_child(card)

	var m_vbox := VBoxContainer.new()
	m_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	m_vbox.add_theme_constant_override("separation", 9)
	card.add_child(m_vbox)

	# Satu panel ringkasan status hangat (Hari, Kas, dan Perlengkapan dalam satu kartu lembut)
	var summary_inset := PanelContainer.new()
	summary_inset.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CREAM_INSET, 14, 10))
	m_vbox.add_child(summary_inset)

	var sum_vb := VBoxContainer.new()
	sum_vb.add_theme_constant_override("separation", 5)
	summary_inset.add_child(sum_vb)

	var stat_row := HBoxContainer.new()
	stat_row.alignment = BoxContainer.ALIGNMENT_CENTER
	sum_vb.add_child(stat_row)

	var day_pill := PanelContainer.new()
	day_pill.add_theme_stylebox_override("panel", _make_inset_style(Color("5A3921"), 9, 4, Color("432916")))
	stat_row.add_child(day_pill)

	menu_day_label = Label.new()
	menu_day_label.text = "  Hari 1  "
	_style_label(menu_day_label, 15, Color("F8C668"), "display")
	day_pill.add_child(menu_day_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	stat_row.add_child(spacer)

	var money_pill := PanelContainer.new()
	money_pill.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_EMERALD_DARK, 9, 4, Color("2E573C")))
	stat_row.add_child(money_pill)

	menu_money_label = Label.new()
	menu_money_label.text = "  Rp 15.000  "
	menu_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_label(menu_money_label, 15, Palette.FLOUR_WHITE, "display")
	money_pill.add_child(menu_money_label)

	menu_status_label = Label.new()
	menu_status_label.text = "Tenda: Terpal Biru Standar  •  Hewan: Tidak Ada"
	_style_label(menu_status_label, 12, Palette.UI_MUTED_INK, "medium")
	sum_vb.add_child(menu_status_label)

	menu_sultan_badge = Label.new()
	menu_sultan_badge.text = "Paket Bengkel Sultan & Bebas Iklan Aktif"
	_style_label(menu_sultan_badge, 12, Palette.UI_AMBER_DARK, "bold")
	menu_sultan_badge.visible = false
	sum_vb.add_child(menu_sultan_badge)

	# Tombol Utama Mulai Shift
	var play_btn := _make_button("Buka Bengkel  —  Mulai Shift", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 58), 18)
	play_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		start_shift_requested.emit()
	)
	m_vbox.add_child(play_btn)

	# Baris 2 Tombol Sekunder
	var bottom_btn_row := HBoxContainer.new()
	bottom_btn_row.add_theme_constant_override("separation", 8)
	m_vbox.add_child(bottom_btn_row)

	var shop_btn := _make_button("Toko & Upgrade", Palette.UI_EMERALD, Palette.FLOUR_WHITE, Vector2(0, 50), 16)
	shop_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		open_shop(false)
	)
	bottom_btn_row.add_child(shop_btn)

	var opt_btn := _make_button("Pengaturan", Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(0, 50), 16)
	opt_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	opt_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		open_settings()
	)
	bottom_btn_row.add_child(opt_btn)

	_build_recap_modal()
	_build_shop_modal()
	_build_settings_modal()


func _make_blocking_backdrop(parent: Node, node_name: String) -> Control:
	var root := Control.new()
	root.name = node_name
	root.theme = Palette.ui_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.visible = false
	parent.add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.18, 0.11, 0.06, 0.56)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	return root


func _build_recap_modal() -> void:
	recap_modal = _make_blocking_backdrop(menu_layer, "DailyRecapModal")
	var panel := PanelContainer.new()
	panel.anchor_left = 0.065
	panel.anchor_top = 0.285
	panel.anchor_right = 0.935
	panel.anchor_bottom = 0.715
	panel.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_WALNUT_BORDER, 24, 2, 6, 16, 10))
	recap_modal.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	recap_title_label = Label.new()
	recap_title_label.text = "Laporan Harian Bengkel"
	recap_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(recap_title_label, 22, Palette.UI_ESPRESSO, "display")
	vb.add_child(recap_title_label)

	vb.add_child(_make_divider())

	var served_card := PanelContainer.new()
	served_card.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CREAM_INSET, 12, 8))
	vb.add_child(served_card)

	recap_served_label = Label.new()
	recap_served_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(recap_served_label, 15, Palette.UI_MUTED_INK, "bold")
	served_card.add_child(recap_served_label)

	var earn_box := PanelContainer.new()
	earn_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	earn_box.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_SAGE_TINT, 14, 12, Color("BFD6C5")))
	vb.add_child(earn_box)

	var earn_vb := VBoxContainer.new()
	earn_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	earn_vb.add_theme_constant_override("separation", 2)
	earn_box.add_child(earn_vb)

	var earn_cap := Label.new()
	earn_cap.text = "Total Pendapatan Shift Hari Ini"
	earn_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(earn_cap, 13, Palette.UI_MUTED_INK, "medium")
	earn_vb.add_child(earn_cap)

	recap_earned_label = Label.new()
	recap_earned_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(recap_earned_label, 30, Palette.UI_EMERALD_DARK, "display")
	earn_vb.add_child(recap_earned_label)

	recap_double_btn = _make_button("Klaim 2x Gaji (Tonton Iklan)", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 54), 16)
	recap_double_btn.pressed.connect(_on_recap_double_pressed)
	vb.add_child(recap_double_btn)

	recap_continue_btn = _make_button("Lanjut ke Toko & Hari Berikutnya", Palette.UI_EMERALD, Palette.FLOUR_WHITE, Vector2(0, 52), 16)
	recap_continue_btn.pressed.connect(_on_recap_continue_pressed)
	vb.add_child(recap_continue_btn)


func _build_shop_modal() -> void:
	shop_modal = _make_blocking_backdrop(menu_layer, "ShopModal")
	var panel := PanelContainer.new()
	panel.anchor_left = 0.04
	panel.anchor_top = 0.045
	panel.anchor_right = 0.96
	panel.anchor_bottom = 0.955
	panel.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_WALNUT_BORDER, 24, 2, 6, 14, 10))
	shop_modal.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	panel.add_child(vb)

	# Baris Header Bersih & Cozy: Judul di Kiri + Kapsul Saldo di Kanan
	var hdr_hb := HBoxContainer.new()
	hdr_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_child(hdr_hb)

	var hdr_lbl := Label.new()
	hdr_lbl.text = "Toko & Upgrade"
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_label(hdr_lbl, 22, Palette.UI_ESPRESSO, "display")
	hdr_hb.add_child(hdr_lbl)

	var wallet_pill := PanelContainer.new()
	wallet_pill.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_EMERALD_DARK, 12, 8, Color("2E573C")))
	hdr_hb.add_child(wallet_pill)

	shop_money_label = Label.new()
	shop_money_label.text = "Rp 0"
	_style_label(shop_money_label, 16, Palette.FLOUR_WHITE, "display")
	wallet_pill.add_child(shop_money_label)

	vb.add_child(_make_divider())

	shop_tabs = TabContainer.new()
	shop_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_tabs.add_theme_font_override("font", Palette.font_bold())
	shop_tabs.add_theme_font_size_override("font_size", 15)
	shop_tabs.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CREAM_CARD, 16, 6, Color("E5D5BC")))
	shop_tabs.add_theme_stylebox_override("tab_selected", _make_card_style(Palette.UI_AMBER, Palette.UI_AMBER_DARK, 11, 1, 3, 12, 0))
	shop_tabs.add_theme_stylebox_override("tab_hovered", _make_inset_style(Palette.UI_HONEY_TINT, 11, 12))
	shop_tabs.add_theme_stylebox_override("tab_unselected", _make_inset_style(Palette.UI_CREAM_INSET, 11, 10))
	shop_tabs.add_theme_color_override("font_selected_color", Palette.UI_ESPRESSO)
	shop_tabs.add_theme_color_override("font_hovered_color", Palette.UI_ESPRESSO)
	shop_tabs.add_theme_color_override("font_unselected_color", Palette.UI_MUTED_INK)
	vb.add_child(shop_tabs)

	# TAB 1: Peralatan (5 Upgrades dengan Badge Level Tipografi Bersih)
	var upg_scroll := ScrollContainer.new()
	upg_scroll.name = "Peralatan"
	upg_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_tabs.add_child(upg_scroll)
	var upg_list := VBoxContainer.new()
	upg_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upg_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upg_list.add_theme_constant_override("separation", 8)
	upg_scroll.add_child(upg_list)

	for upg_id: String in SaveManager.VALID_UPGRADE_IDS:
		var cfg: Dictionary = GameManager.UPGRADES_CONFIG[upg_id] as Dictionary
		var row_card := PanelContainer.new()
		row_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row_card.custom_minimum_size = Vector2(0, 88)
		row_card.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CREAM_INSET, 14, 10))
		upg_list.add_child(row_card)

		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 10)
		row_card.add_child(row_hb)

		var badge_dict: Dictionary = _make_tier_badge("LEVEL", "1", Color("5A3921"), Color("3E2614"))
		row_hb.add_child(badge_dict["box"] as Control)
		var badge_val_lbl: Label = badge_dict["val_label"] as Label

		var info_vb := VBoxContainer.new()
		info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 4)
		row_hb.add_child(info_vb)

		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 6)
		info_vb.add_child(top_line)

		var name_l := Label.new()
		name_l.text = str(cfg["name"])
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_style_label(name_l, 15, Palette.UI_ESPRESSO, "display")
		top_line.add_child(name_l)

		var lvl_l := Label.new()
		lvl_l.text = "Lv. 1 / 10"
		_style_label(lvl_l, 12, Palette.UI_MUTED_INK, "bold")
		top_line.add_child(lvl_l)

		var lvl_bar := ProgressBar.new()
		lvl_bar.min_value = 0.0
		lvl_bar.max_value = float(GameManager.MAX_UPGRADE_LEVEL)
		lvl_bar.value = 1.0
		lvl_bar.show_percentage = false
		lvl_bar.custom_minimum_size = Vector2(0, 6)
		var lb_bg := StyleBoxFlat.new()
		lb_bg.bg_color = Color("DECBB0")
		lb_bg.set_corner_radius_all(3)
		var lb_fg := StyleBoxFlat.new()
		lb_fg.bg_color = Palette.UI_AMBER
		lb_fg.set_corner_radius_all(3)
		lvl_bar.add_theme_stylebox_override("background", lb_bg)
		lvl_bar.add_theme_stylebox_override("fill", lb_fg)
		info_vb.add_child(lvl_bar)

		var desc_l := Label.new()
		desc_l.text = str(cfg["desc"])
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(desc_l, 12, Palette.UI_MUTED_INK, "medium")
		info_vb.add_child(desc_l)

		var buy_b := _make_button("Beli", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(114, 50), 14)
		buy_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy_b.pressed.connect(_on_buy_upgrade_pressed.bind(upg_id))
		row_hb.add_child(buy_b)

		_upgrade_rows[upg_id] = {
			"name": name_l,
			"lvl_label": lvl_l,
			"badge_val": badge_val_lbl,
			"lvl_bar": lvl_bar,
			"btn": buy_b,
		}

	# TAB 2: Dekorasi (Tenda & Hewan Peliharaan)
	var cos_scroll := ScrollContainer.new()
	cos_scroll.name = "Dekorasi"
	cos_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_tabs.add_child(cos_scroll)
	var cos_list := VBoxContainer.new()
	cos_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cos_list.add_theme_constant_override("separation", 8)
	cos_scroll.add_child(cos_list)

	for cat: String in ["tent", "pet"]:
		var sec_lbl := Label.new()
		sec_lbl.text = "Koleksi Tenda Bengkel" if cat == "tent" else "Hewan Peliharaan Bengkel"
		_style_label(sec_lbl, 15, Palette.UI_ESPRESSO, "display")
		cos_list.add_child(sec_lbl)

		var entries: Array = GameManager.COSMETICS_CONFIG[cat] as Array
		for idx_i: int in entries.size():
			var entry: Dictionary = entries[idx_i] as Dictionary
			var item_id: String = str(entry["id"])
			var row_card := PanelContainer.new()
			row_card.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CREAM_INSET, 14, 10))
			cos_list.add_child(row_card)

			var row_hb := HBoxContainer.new()
			row_hb.add_theme_constant_override("separation", 10)
			row_card.add_child(row_hb)

			var tag_cap: String = "TENDA" if cat == "tent" else "HEWAN"
			var tag_bg: Color = Palette.UI_HONEY_TINT if cat == "tent" else Palette.UI_SAGE_TINT
			var tag_bd: Color = Color("DFBE82") if cat == "tent" else Color("B6D1BE")
			var b_dict: Dictionary = _make_tier_badge(tag_cap, "0%d" % (idx_i + 1), tag_bg, tag_bd)
			row_hb.add_child(b_dict["box"] as Control)

			var info_vb := VBoxContainer.new()
			info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			info_vb.add_theme_constant_override("separation", 2)
			row_hb.add_child(info_vb)

			var name_l := Label.new()
			name_l.text = str(entry["name"])
			_style_label(name_l, 15, Palette.UI_ESPRESSO, "display")
			info_vb.add_child(name_l)

			var desc_l := Label.new()
			desc_l.text = str(entry["desc"])
			desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			_style_label(desc_l, 12, Palette.UI_MUTED_INK, "medium")
			info_vb.add_child(desc_l)

			var act_b := _make_button("Pasang", Palette.UI_EMERALD, Palette.FLOUR_WHITE, Vector2(114, 48), 14)
			act_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			act_b.pressed.connect(_on_cosmetic_pressed.bind(cat, item_id))
			row_hb.add_child(act_b)

			_cosmetic_rows[item_id] = {"cat": cat, "btn": act_b}

	# TAB 3: Paket IAP (Sultan & Remove Ads)
	var iap_scroll := ScrollContainer.new()
	iap_scroll.name = "Paket IAP"
	iap_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_tabs.add_child(iap_scroll)
	var iap_list := VBoxContainer.new()
	iap_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iap_list.add_theme_constant_override("separation", 10)
	iap_scroll.add_child(iap_list)

	for prod_id: String in ["remove_ads", "sultan_pack"]:
		var prod: Dictionary = GameManager.IAP_PRODUCTS[prod_id] as Dictionary
		var row_card := PanelContainer.new()
		row_card.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_HONEY_TINT, 14, 12, Color("DFBE82")))
		iap_list.add_child(row_card)

		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 10)
		row_card.add_child(row_hb)

		var b_dict: Dictionary = _make_tier_badge("PAKET", "VIP" if prod_id == "sultan_pack" else "PRO", Palette.UI_CREAM_CARD, Color("DFBE82"))
		row_hb.add_child(b_dict["box"] as Control)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		row_hb.add_child(info_vb)

		var name_l := Label.new()
		name_l.text = "%s (%s)" % [str(prod["name"]), str(prod["price_label"])]
		_style_label(name_l, 15, Palette.UI_ESPRESSO, "display")
		info_vb.add_child(name_l)

		var desc_l := Label.new()
		desc_l.text = str(prod["desc"])
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(desc_l, 12, Palette.UI_MUTED_INK, "medium")
		info_vb.add_child(desc_l)

		var iap_b := _make_button("Beli", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(114, 50), 14)
		iap_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		iap_b.pressed.connect(_on_buy_iap_pressed.bind(prod_id))
		row_hb.add_child(iap_b)

		_iap_rows[prod_id] = {"btn": iap_b}

	var foot_hb := HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 8)
	vb.add_child(foot_hb)

	var close_b := _make_button("Kembali", Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(126, 50), 15)
	close_b.pressed.connect(close_top_modal)
	foot_hb.add_child(close_b)

	shop_next_day_btn = _make_button("Mulai Hari Berikutnya", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 50), 16)
	shop_next_day_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_next_day_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		close_all_modals()
		next_day_requested.emit()
	)
	foot_hb.add_child(shop_next_day_btn)


func _make_setting_toggle_row(parent_vb: VBoxContainer, title_text: String, sub_text: String, setting_key: String) -> Button:
	var row_card := PanelContainer.new()
	row_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row_card.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CREAM_INSET, 14, 10))
	parent_vb.add_child(row_card)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	row_card.add_child(hb)

	var text_vb := VBoxContainer.new()
	text_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vb.add_theme_constant_override("separation", 0)
	hb.add_child(text_vb)

	var lbl := Label.new()
	lbl.text = title_text
	_style_label(lbl, 15, Palette.UI_ESPRESSO, "display")
	text_vb.add_child(lbl)

	var sub_l := Label.new()
	sub_l.text = sub_text
	_style_label(sub_l, 12, Palette.UI_MUTED_INK, "medium")
	text_vb.add_child(sub_l)

	var toggle_b := _make_button("Aktif", Palette.UI_EMERALD, Palette.FLOUR_WHITE, Vector2(108, 48), 14)
	toggle_b.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		var cur: bool = false
		match setting_key:
			"sfx_enabled": cur = GameManager.is_sfx_enabled()
			"vibration_enabled": cur = GameManager.is_vibration_enabled()
			"reduced_motion": cur = GameManager.is_reduced_motion()
		GameManager.set_setting(setting_key, not cur)
	)
	hb.add_child(toggle_b)
	return toggle_b


func _update_toggle_button_visual(btn: Button, is_on: bool) -> void:
	if btn == null:
		return
	btn.text = "Aktif" if is_on else "Mati"
	var bg_col: Color = Palette.UI_EMERALD if is_on else Palette.UI_SAND_BTN
	var lip_col: Color = Palette.UI_EMERALD_DARK if is_on else Palette.UI_SAND_LIP
	var txt_col: Color = Palette.FLOUR_WHITE if is_on else Palette.UI_MUTED_INK
	btn.add_theme_color_override("font_color", txt_col)
	btn.add_theme_color_override("font_hover_color", txt_col)
	btn.add_theme_color_override("font_pressed_color", txt_col)
	btn.add_theme_color_override("font_focus_color", txt_col)
	var sb_n := _make_card_style(bg_col, lip_col, 13, 2, 4, 6, 0)
	var sb_h := _make_card_style(bg_col.lightened(0.04), lip_col, 13, 2, 4, 6, 0)
	var sb_p := _make_card_style(bg_col.darkened(0.08), lip_col, 13, 2, 2, 6, 0)
	btn.add_theme_stylebox_override("normal", sb_n)
	btn.add_theme_stylebox_override("hover", sb_h)
	btn.add_theme_stylebox_override("focus", sb_n)
	btn.add_theme_stylebox_override("pressed", sb_p)


func _build_settings_modal() -> void:
	settings_modal = _make_blocking_backdrop(modal_layer, "SettingsModal")
	var panel := PanelContainer.new()
	panel.anchor_left = 0.065
	panel.anchor_top = 0.21
	panel.anchor_right = 0.935
	panel.anchor_bottom = 0.79
	panel.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_WALNUT_BORDER, 24, 2, 6, 16, 10))
	settings_modal.add_child(panel)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	panel.add_child(vb)

	var t_lbl := Label.new()
	t_lbl.text = "Pengaturan Bengkel"
	t_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(t_lbl, 22, Palette.UI_ESPRESSO, "display")
	vb.add_child(t_lbl)

	vb.add_child(_make_divider())

	_sfx_toggle = _make_setting_toggle_row(vb, "Efek Suara (SFX)", "Suara alat bengkel & antarmuka", "sfx_enabled")
	_vib_toggle = _make_setting_toggle_row(vb, "Getaran Haptic", "Umpan balik getar saat menambal", "vibration_enabled")
	_motion_toggle = _make_setting_toggle_row(vb, "Kurangi Efek Gerak", "Nonaktifkan guncangan kamera", "reduced_motion")

	var q_card := PanelContainer.new()
	q_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	q_card.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CREAM_INSET, 14, 10))
	vb.add_child(q_card)

	var q_row := HBoxContainer.new()
	q_row.alignment = BoxContainer.ALIGNMENT_CENTER
	q_row.add_theme_constant_override("separation", 10)
	q_card.add_child(q_row)

	var q_vb := VBoxContainer.new()
	q_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	q_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_vb.add_theme_constant_override("separation", 0)
	q_row.add_child(q_vb)

	var q_lbl := Label.new()
	q_lbl.text = "Kualitas Grafis 3D"
	_style_label(q_lbl, 15, Palette.UI_ESPRESSO, "display")
	q_vb.add_child(q_lbl)

	var q_sub := Label.new()
	q_sub.text = "Sesuaikan resolusi render diorama"
	_style_label(q_sub, 12, Palette.UI_MUTED_INK, "medium")
	q_vb.add_child(q_sub)

	_quality_opt = OptionButton.new()
	_quality_opt.custom_minimum_size = Vector2(142, 48)
	_quality_opt.add_theme_font_override("font", Palette.font_bold())
	_quality_opt.add_theme_font_size_override("font_size", 14)
	_quality_opt.add_theme_color_override("font_color", Palette.UI_ESPRESSO)
	_quality_opt.add_theme_color_override("font_hover_color", Palette.UI_ESPRESSO)
	_quality_opt.add_theme_color_override("font_pressed_color", Palette.UI_ESPRESSO)
	_quality_opt.add_theme_color_override("font_focus_color", Palette.UI_ESPRESSO)
	_quality_opt.add_theme_stylebox_override("normal", _make_card_style(Palette.UI_HONEY_TINT, Color("D5B272"), 12, 1, 3, 8, 0))
	_quality_opt.add_theme_stylebox_override("hover", _make_card_style(Palette.UI_AMBER, Palette.UI_AMBER_DARK, 12, 1, 3, 8, 0))
	_quality_opt.add_theme_stylebox_override("pressed", _make_card_style(Palette.UI_AMBER, Palette.UI_AMBER_DARK, 12, 1, 2, 8, 0))
	_quality_opt.add_item("Auto", 0)
	_quality_opt.add_item("Low (Hemat)", 1)
	_quality_opt.add_item("Medium", 2)
	_quality_opt.add_item("High", 3)
	_quality_opt.item_selected.connect(func(idx: int) -> void:
		var presets: Array[String] = ["auto", "low", "medium", "high"]
		GameManager.set_setting("quality_preset", presets[clampi(idx, 0, 3)])
	)
	q_row.add_child(_quality_opt)

	var close_b := _make_button("Simpan & Tutup", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 54), 16)
	close_b.pressed.connect(close_top_modal)
	vb.add_child(close_b)


func _build_modals() -> void:
	# 1. Pause Modal
	pause_modal = _make_blocking_backdrop(modal_layer, "PauseModal")
	var p_panel := PanelContainer.new()
	p_panel.anchor_left = 0.09
	p_panel.anchor_top = 0.26
	p_panel.anchor_right = 0.91
	p_panel.anchor_bottom = 0.74
	p_panel.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_WALNUT_BORDER, 24, 2, 6, 16, 10))
	pause_modal.add_child(p_panel)

	var p_vb := VBoxContainer.new()
	p_vb.add_theme_constant_override("separation", 10)
	p_panel.add_child(p_vb)

	var p_title := Label.new()
	p_title.text = "Bengkel Dijeda"
	p_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(p_title, 22, Palette.UI_ESPRESSO, "display")
	p_vb.add_child(p_title)

	p_vb.add_child(_make_divider())

	var p_box := PanelContainer.new()
	p_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	p_box.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CREAM_INSET, 14, 10))
	p_vb.add_child(p_box)

	var p_sub := Label.new()
	p_sub.text = "Istirahat sejenak, pelanggan tetap menunggu di bengkel."
	p_sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p_sub.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	p_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(p_sub, 14, Palette.UI_MUTED_INK, "medium")
	p_box.add_child(p_sub)

	var res_b := _make_button("Lanjutkan Kerja", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 54), 17)
	res_b.pressed.connect(func() -> void: resume_requested.emit())
	p_vb.add_child(res_b)

	var set_b := _make_button("Pengaturan", Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(0, 50), 15)
	set_b.pressed.connect(open_settings)
	p_vb.add_child(set_b)

	var menu_b := _make_button("Kembali ke Menu Utama", Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(0, 50), 15)
	menu_b.pressed.connect(func() -> void:
		close_all_modals()
		return_to_menu_requested.emit()
	)
	p_vb.add_child(menu_b)

	# 2. Revive Modal
	revive_modal = _make_blocking_backdrop(modal_layer, "ReviveModal")
	var r_panel := PanelContainer.new()
	r_panel.anchor_left = 0.08
	r_panel.anchor_top = 0.27
	r_panel.anchor_right = 0.92
	r_panel.anchor_bottom = 0.73
	r_panel.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_WALNUT_BORDER, 24, 2, 6, 16, 10))
	revive_modal.add_child(r_panel)

	var r_vb := VBoxContainer.new()
	r_vb.add_theme_constant_override("separation", 10)
	r_panel.add_child(r_vb)

	var r_title := Label.new()
	r_title.text = "Reputasi Bengkel Habis"
	r_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(r_title, 22, Palette.UI_CORAL, "display")
	r_vb.add_child(r_title)

	r_vb.add_child(_make_divider())

	var r_box := PanelContainer.new()
	r_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_box.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CREAM_INSET, 14, 12))
	r_vb.add_child(r_box)

	var r_desc := Label.new()
	r_desc.text = "Tonton iklan singkat untuk memulihkan 2 Hati Reputasi dan 100% kesabaran seluruh antrean."
	r_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(r_desc, 14, Palette.UI_ESPRESSO, "medium")
	r_box.add_child(r_desc)

	var r_yes := _make_button("Selamatkan Reputasi (Iklan)", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 54), 16)
	r_yes.pressed.connect(func() -> void:
		_pop_modal_entry("revive")
		revive_accepted.emit()
	)
	r_vb.add_child(r_yes)

	var r_no := _make_button("Tutup Bengkel Hari Ini", Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(0, 48), 15)
	r_no.pressed.connect(func() -> void:
		_pop_modal_entry("revive")
		revive_declined.emit()
	)
	r_vb.add_child(r_no)

	# 3. Overtime Modal
	overtime_modal = _make_blocking_backdrop(modal_layer, "OvertimeModal")
	var o_panel := PanelContainer.new()
	o_panel.anchor_left = 0.08
	o_panel.anchor_top = 0.27
	o_panel.anchor_right = 0.92
	o_panel.anchor_bottom = 0.73
	o_panel.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_WALNUT_BORDER, 24, 2, 6, 16, 10))
	overtime_modal.add_child(o_panel)

	var o_vb := VBoxContainer.new()
	o_vb.add_theme_constant_override("separation", 10)
	o_panel.add_child(o_vb)

	var o_title := Label.new()
	o_title.text = "Waktu Shift Habis"
	o_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(o_title, 22, Palette.UI_ESPRESSO, "display")
	o_vb.add_child(o_title)

	o_vb.add_child(_make_divider())

	var o_box := PanelContainer.new()
	o_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	o_box.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CREAM_INSET, 14, 12))
	o_vb.add_child(o_box)

	var o_desc := Label.new()
	o_desc.text = "Masih ada pelanggan menunggu di antrean. Tambah +20 Detik Waktu Lembur lewat iklan?"
	o_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	o_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	o_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(o_desc, 14, Palette.UI_ESPRESSO, "medium")
	o_box.add_child(o_desc)

	var o_yes := _make_button("Lembur +20 Detik (Iklan)", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 54), 16)
	o_yes.pressed.connect(func() -> void:
		_pop_modal_entry("overtime")
		overtime_accepted.emit()
	)
	o_vb.add_child(o_yes)

	var o_no := _make_button("Selesaikan Hari Ini", Palette.UI_EMERALD, Palette.FLOUR_WHITE, Vector2(0, 50), 15)
	o_no.pressed.connect(func() -> void:
		_pop_modal_entry("overtime")
		overtime_declined.emit()
	)
	o_vb.add_child(o_no)

	# 4. Confirm Exit Modal
	confirm_exit_modal = _make_blocking_backdrop(modal_layer, "ConfirmExitDialog")
	var c_panel := PanelContainer.new()
	c_panel.anchor_left = 0.09
	c_panel.anchor_top = 0.32
	c_panel.anchor_right = 0.91
	c_panel.anchor_bottom = 0.68
	c_panel.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_WALNUT_BORDER, 24, 2, 6, 16, 10))
	confirm_exit_modal.add_child(c_panel)

	var c_vb := VBoxContainer.new()
	c_vb.add_theme_constant_override("separation", 10)
	c_panel.add_child(c_vb)

	var c_title := Label.new()
	c_title.text = "Keluar dari Bengkel?"
	c_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(c_title, 22, Palette.UI_ESPRESSO, "display")
	c_vb.add_child(c_title)

	c_vb.add_child(_make_divider())

	var c_box := PanelContainer.new()
	c_box.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_box.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_CREAM_INSET, 14, 10))
	c_vb.add_child(c_box)

	var c_desc := Label.new()
	c_desc.text = "Seluruh progres dan kas bengkel akan disimpan otomatis sebelum keluar."
	c_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(c_desc, 14, Palette.UI_MUTED_INK, "medium")
	c_box.add_child(c_desc)

	var c_hb := HBoxContainer.new()
	c_hb.add_theme_constant_override("separation", 10)
	c_vb.add_child(c_hb)

	var c_no := _make_button("Batal", Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(0, 52), 16)
	c_no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_no.pressed.connect(close_top_modal)
	c_hb.add_child(c_no)

	var c_yes := _make_button("Ya, Keluar", Palette.UI_CORAL, Palette.FLOUR_WHITE, Vector2(0, 52), 16)
	c_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_yes.pressed.connect(_confirm_quit_app)
	c_hb.add_child(c_yes)


func _build_system_overlays() -> void:
	loading_overlay = Control.new()
	loading_overlay.name = "LoadingCurtain"
	loading_overlay.theme = Palette.ui_theme()
	loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	loading_overlay.visible = false
	system_layer.add_child(loading_overlay)

	var bg := ColorRect.new()
	bg.color = Palette.BG
	bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.add_child(bg)

	loading_label = Label.new()
	loading_label.text = "Menyiapkan Bengkel..."
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_label(loading_label, 20, Palette.UI_ESPRESSO, "display")
	loading_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.add_child(loading_label)

	ad_overlay = _make_blocking_backdrop(system_layer, "AdOverlay")
	var ad_panel := PanelContainer.new()
	ad_panel.anchor_left = 0.12
	ad_panel.anchor_top = 0.40
	ad_panel.anchor_right = 0.88
	ad_panel.anchor_bottom = 0.60
	ad_panel.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_WALNUT_BORDER, 20, 2, 5, 14, 10))
	ad_overlay.add_child(ad_panel)

	ad_overlay_label = Label.new()
	ad_overlay_label.text = "Memuat Iklan..."
	ad_overlay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ad_overlay_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ad_overlay_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(ad_overlay_label, 18, Palette.UI_ESPRESSO, "display")
	ad_panel.add_child(ad_overlay_label)

	error_screen = _make_blocking_backdrop(system_layer, "ErrorScreen")
	var e_panel := PanelContainer.new()
	e_panel.anchor_left = 0.08
	e_panel.anchor_top = 0.28
	e_panel.anchor_right = 0.92
	e_panel.anchor_bottom = 0.72
	e_panel.add_theme_stylebox_override("panel", _make_card_style(Palette.UI_CREAM_CARD, Palette.UI_CORAL_DARK, 24, 2, 6, 16, 10))
	error_screen.add_child(e_panel)

	var e_vb := VBoxContainer.new()
	e_vb.add_theme_constant_override("separation", 10)
	e_panel.add_child(e_vb)

	var e_title := Label.new()
	e_title.text = "Kendala Data Simpanan"
	e_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(e_title, 21, Palette.UI_CORAL, "display")
	e_vb.add_child(e_title)

	e_vb.add_child(_make_divider())

	error_msg_label = Label.new()
	error_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(error_msg_label, 14, Palette.UI_ESPRESSO, "medium")
	e_vb.add_child(error_msg_label)

	var e_retry := _make_button("Coba Muat Ulang", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 52), 16)
	e_retry.pressed.connect(func() -> void:
		if SaveManager.retry_load():
			error_screen.visible = false
			_sync_initial_state()
	)
	e_vb.add_child(e_retry)

	var e_new := _make_button("Mulai Bengkel Baru", Palette.UI_CORAL, Palette.FLOUR_WHITE, Vector2(0, 52), 16)
	e_new.pressed.connect(func() -> void:
		SaveManager.reset_to_new_game()
		error_screen.visible = false
		_sync_initial_state()
	)
	e_vb.add_child(e_new)


func _connect_signals() -> void:
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_apply_safe_area_if_changed):
		get_viewport().size_changed.connect(_apply_safe_area_if_changed)

	if GameManager != null:
		GameManager.money_changed.connect(_on_money_changed)
		GameManager.reputation_changed.connect(_on_reputation_changed)
		GameManager.day_started.connect(_on_day_started)
		GameManager.upgrade_purchased.connect(func(_id: String, _lvl: int) -> void: _refresh_shop_ui())
		GameManager.cosmetic_changed.connect(func(_c: String, _i: String) -> void:
			_refresh_shop_ui()
			_refresh_menu_status()
		)
		GameManager.iap_state_changed.connect(func() -> void:
			_refresh_shop_ui()
			_refresh_menu_status()
		)
		GameManager.settings_changed.connect(_refresh_settings_ui)

	if SaveManager != null:
		SaveManager.save_load_failed.connect(show_fatal_error)
		if SaveManager.has_corrupt_load_error:
			show_fatal_error(SaveManager.last_error_message)

	if AdsManager != null:
		AdsManager.ad_simulation_started.connect(func(_k: String, label: String) -> void:
			ad_overlay_label.text = label
			ad_overlay.visible = true
		)
		AdsManager.ad_simulation_finished.connect(func() -> void:
			ad_overlay.visible = false
		)


func _sync_initial_state() -> void:
	if GameManager == null:
		return
	_on_money_changed(GameManager.get_money())
	_on_reputation_changed(GameManager.current_reputation)
	menu_day_label.text = "Hari %d" % GameManager.get_current_day()
	_refresh_menu_status()
	_refresh_shop_ui()
	_refresh_settings_ui()


func _refresh_menu_status() -> void:
	if GameManager == null or menu_status_label == null:
		return
	var tent_id: String = GameManager.get_equipped_cosmetic("tent")
	var pet_id: String = GameManager.get_equipped_cosmetic("pet")
	var tent_name: String = "Terpal Biru"
	for entry: Dictionary in (GameManager.COSMETICS_CONFIG["tent"] as Array):
		if str(entry["id"]) == tent_id:
			tent_name = str(entry["name"])
			break
	var pet_name: String = "Tidak Ada"
	for entry: Dictionary in (GameManager.COSMETICS_CONFIG["pet"] as Array):
		if str(entry["id"]) == pet_id:
			pet_name = str(entry["name"])
			break
	menu_status_label.text = "Tenda: %s   •   Hewan: %s" % [tent_name, pet_name]
	menu_sultan_badge.visible = GameManager.is_ads_removed()


func _apply_safe_area_if_changed() -> void:
	if safe_margin_top == null or get_viewport() == null:
		return
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win: Vector2i = DisplayServer.window_get_size()
	if safe == _last_safe_rect and win == _last_win_size:
		return
	_last_safe_rect = safe
	_last_win_size = win

	var m_top: int = 8
	var m_left: int = 12
	var m_right: int = 12
	if win.x > 0 and win.y > 0 and safe.size.x > 0 and safe.size.y > 0:
		var vp_rect: Vector2 = get_viewport().get_visible_rect().size
		var scale_x: float = vp_rect.x / float(win.x)
		var scale_y: float = vp_rect.y / float(win.y)
		m_left = maxi(12, int(round(float(safe.position.x) * scale_x)) + 8)
		m_top = maxi(8, int(round(float(safe.position.y) * scale_y)) + 8)
		m_right = maxi(12, int(round(float(win.x - safe.end.x) * scale_x)) + 8)

	safe_margin_top.add_theme_constant_override("margin_left", m_left)
	safe_margin_top.add_theme_constant_override("margin_top", m_top)
	safe_margin_top.add_theme_constant_override("margin_right", m_right)


# --- Public View & Modal Controls ---

func show_loading_curtain(show: bool) -> void:
	loading_overlay.visible = show


func show_main_menu() -> void:
	close_all_modals()
	hud_root.visible = false
	main_menu_panel.visible = true
	for i: int in 3:
		_patience_cards[i].visible = false
	if GameManager != null:
		menu_day_label.text = "  Hari %d  " % GameManager.get_current_day()
		menu_money_label.text = "  " + GameManager.format_rp(GameManager.get_money()) + "  "
		_refresh_menu_status()


func show_gameplay_hud() -> void:
	close_all_modals()
	main_menu_panel.visible = false
	hud_root.visible = true
	set_active_stage(0)


func show_fatal_error(reason: String) -> void:
	error_msg_label.text = reason
	error_screen.visible = true


func open_shop(is_post_day: bool) -> void:
	_refresh_shop_ui()
	shop_next_day_btn.visible = is_post_day
	_push_modal("shop", shop_modal)


func open_settings() -> void:
	_refresh_settings_ui()
	_push_modal("settings", settings_modal)


func open_pause() -> void:
	_push_modal("pause", pause_modal)


func open_revive_prompt() -> void:
	_push_modal("revive", revive_modal)


func open_overtime_prompt() -> void:
	_push_modal("overtime", overtime_modal)


func open_daily_recap(day_num: int, earned: int, served: int, is_bankrupt: bool) -> void:
	recap_title_label.text = "Bengkel Tutup  —  Hari %d" % day_num if is_bankrupt else "Laporan Hari %d" % day_num
	recap_served_label.text = "Kendaraan Selesai Diperbaiki: %d Unit" % served
	recap_earned_label.text = GameManager.format_rp(earned)
	recap_double_btn.disabled = (earned <= 0)
	recap_double_btn.visible = true
	_push_modal("recap", recap_modal)


func open_confirm_exit() -> void:
	_push_modal("confirm_exit", confirm_exit_modal)


func hide_pause_modal() -> void:
	_pop_modal_entry("pause")


func close_top_modal() -> bool:
	if _modal_stack.is_empty():
		return false
	var top_id: String = _modal_stack.pop_back()
	var ctrl: Control = _modal_by_id(top_id)
	if ctrl != null:
		ctrl.visible = false
	if top_id == "pause":
		resume_requested.emit()
	elif top_id == "revive":
		revive_declined.emit()
	elif top_id == "overtime":
		overtime_declined.emit()
	return true


func close_all_modals() -> void:
	while not _modal_stack.is_empty():
		var top_id: String = _modal_stack.pop_back()
		var ctrl: Control = _modal_by_id(top_id)
		if ctrl != null:
			ctrl.visible = false


func has_open_modal() -> bool:
	return not _modal_stack.is_empty()


func get_top_modal_id() -> String:
	return _modal_stack.back() if not _modal_stack.is_empty() else ""


func handle_back_request() -> void:
	if loading_overlay.visible or ad_overlay.visible:
		return
	if error_screen.visible:
		return
	if not _modal_stack.is_empty():
		var top_id: String = get_top_modal_id()
		if top_id == "recap":
			return
		close_top_modal()
		return
	if hud_root.visible:
		pause_requested.emit()
		return
	if OS.has_feature("web"):
		open_settings()
	else:
		open_confirm_exit()


func _push_modal(id: String, ctrl: Control) -> void:
	if id in _modal_stack:
		ctrl.visible = true
		ctrl.move_to_front()
		return
	_modal_stack.append(id)
	ctrl.visible = true
	ctrl.move_to_front()


func _pop_modal_entry(id: String) -> void:
	_modal_stack.erase(id)
	var ctrl: Control = _modal_by_id(id)
	if ctrl != null:
		ctrl.visible = false


func _modal_by_id(id: String) -> Control:
	match id:
		"shop": return shop_modal
		"settings": return settings_modal
		"pause": return pause_modal
		"revive": return revive_modal
		"overtime": return overtime_modal
		"recap": return recap_modal
		"confirm_exit": return confirm_exit_modal
	return null


func _confirm_quit_app() -> void:
	if SaveManager != null:
		SaveManager.save_now()
	get_tree().quit()


# --- HUD State Updates ---

func update_shift_timer(seconds_left: float) -> void:
	var sec_int: int = maxi(0, int(ceil(seconds_left)))
	if sec_int == _last_timer_sec:
		return
	_last_timer_sec = sec_int
	var mins: int = sec_int / 60
	var secs: int = sec_int % 60
	timer_label.text = "%02d:%02d" % [mins, secs]
	timer_label.add_theme_color_override("font_color", Palette.UI_CORAL if sec_int <= 10 else Palette.UI_ESPRESSO)


func update_turbo_button(cooldown_left: float, is_busy: bool) -> void:
	var cd_int: int = maxi(0, int(ceil(cooldown_left)))
	var ready_now: bool = cd_int <= 0 and not is_busy
	if cd_int == _last_turbo_cd and ready_now == _last_turbo_ready:
		return
	_last_turbo_cd = cd_int
	_last_turbo_ready = ready_now
	if ready_now:
		turbo_btn.disabled = false
		turbo_btn.text = "Turbo 2x (Iklan)"
	elif cd_int > 0:
		turbo_btn.disabled = true
		turbo_btn.text = "Turbo (%ds)" % cd_int
	else:
		turbo_btn.disabled = true
		turbo_btn.text = "Turbo Aktif..."


func set_active_stage(stage_idx: int) -> void:
	_last_stage_idx = stage_idx
	stage_idle_label.visible = (stage_idx == 0)
	if workbench_frame != null and workbench_3d != null:
		workbench_frame.visible = (stage_idx >= 1 and stage_idx <= 3)
		workbench_3d.set_active_stage_3d(stage_idx)
		if stage_idx == 1:
			workbench_frame.offset_top = 30.0
			workbench_frame.offset_bottom = -28.0
		else:
			workbench_frame.offset_top = 46.0
			workbench_frame.offset_bottom = -72.0
	if stage_idx != 1:
		stage_1.deactivate()
	if stage_idx != 2:
		stage_2.deactivate()
	if stage_idx != 3:
		stage_3.deactivate()

	var base_names: Array[String] = ["1. Baut", "2. Tambal", "3. Pompa"]
	for i: int in stage_indicator_labels.size():
		var lbl: Label = stage_indicator_labels[i]
		var pnl: PanelContainer = stage_indicator_panels[i]
		var step_num: int = i + 1
		if stage_idx > step_num:
			pnl.add_theme_stylebox_override("panel", _style_stage_done)
			lbl.text = "✓  " + base_names[i]
			_style_label(lbl, 14, Palette.FLOUR_WHITE, "display")
		elif stage_idx == step_num:
			pnl.add_theme_stylebox_override("panel", _style_stage_active)
			lbl.text = base_names[i]
			_style_label(lbl, 14, Palette.UI_ESPRESSO, "display")
		else:
			pnl.add_theme_stylebox_override("panel", _style_stage_idle)
			lbl.text = base_names[i]
			_style_label(lbl, 14, Palette.UI_MUTED_INK, "bold")


func update_patience_bars(vehicles: Array[Vehicle3D], camera: Camera3D, time_sec: float) -> void:
	if not hud_root.visible or camera == null:
		return
	for i: int in 3:
		var card: PanelContainer = _patience_cards[i]
		var pb: ProgressBar = _patience_bars[i]
		var tag: Label = _patience_labels[i]
		var v: Vehicle3D = vehicles[i] if i < vehicles.size() else null
		if v == null or not v.is_active_in_queue or v.is_departing:
			if card.visible:
				card.visible = false
			continue

		var screen_pos: Vector2 = camera.unproject_position(v.get_label_world_pos())
		var qx: float = roundf(screen_pos.x * 2.0) * 0.5
		var qy: float = roundf(screen_pos.y * 2.0) * 0.5
		var target_pos := Vector2(qx - card.size.x * 0.5, qy - 34.0)
		if not card.visible:
			card.visible = true
		if not card.position.is_equal_approx(target_pos):
			card.position = target_pos

		var ratio: float = v.get_patience_ratio()
		if absf(pb.value - ratio) > 0.002:
			pb.value = ratio

		var fill_sb: StyleBoxFlat = _patience_fills[i]
		var target_col: Color
		if ratio > 0.50:
			target_col = Palette.UI_EMERALD
		elif ratio > 0.28:
			target_col = Palette.UI_AMBER
		else:
			target_col = Palette.UI_CORAL
		if fill_sb.bg_color != target_col:
			fill_sb.bg_color = target_col

		if v.vehicle_id == "V05" and ratio < 0.30:
			var blink_alpha: float = 0.40 if int(floor(time_sec * 8.0)) % 2 == 0 else 1.0
			card.modulate.a = blink_alpha
		elif card.modulate.a != 1.0:
			card.modulate.a = 1.0

		var v_name: String = str(v.config.get("name", ""))
		if tag.text != v_name:
			tag.text = v_name


func spawn_floating_text(text: String, world_pos: Vector3, camera: Camera3D, color: Color = Palette.UI_ESPRESSO) -> void:
	if camera == null or _floating_pool.is_empty():
		return
	var lbl: Label = _floating_pool[_floating_cursor % _floating_pool.size()]
	_floating_cursor = (_floating_cursor + 1) % _floating_pool.size()
	var sp: Vector2 = camera.unproject_position(world_pos)
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.position = Vector2(roundf(sp.x) - lbl.size.x * 0.5, roundf(sp.y) - 28.0)
	lbl.modulate.a = 1.0
	lbl.visible = true

	var tw: Tween = lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 46.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(func() -> void: lbl.visible = false)


# --- Signal Callbacks & Refresh ---

func _on_money_changed(new_amount: int) -> void:
	var txt: String = GameManager.format_rp(new_amount)
	money_label.text = txt
	menu_money_label.text = "  " + txt + "  "
	shop_money_label.text = "  " + txt + "  "


func _on_reputation_changed(new_rep: int) -> void:
	var parts: Array[String] = []
	for i: int in GameManager.MAX_REPUTATION:
		parts.append(HEART_FULL if i < new_rep else HEART_EMPTY)
	stars_label.text = " ".join(parts)


func _on_day_started(day_num: int) -> void:
	day_hud_label.text = "Hari %d" % day_num
	menu_day_label.text = "  Hari %d  " % day_num


func _refresh_shop_ui() -> void:
	if GameManager == null:
		return
	var cur_money: int = GameManager.get_money()
	shop_money_label.text = "  " + GameManager.format_rp(cur_money) + "  "
	_refresh_menu_status()

	for upg_id: String in _upgrade_rows.keys():
		var row: Dictionary = _upgrade_rows[upg_id] as Dictionary
		var cfg: Dictionary = GameManager.UPGRADES_CONFIG[upg_id] as Dictionary
		var lvl: int = GameManager.get_upgrade_level(upg_id)
		var cost: int = GameManager.get_upgrade_cost(upg_id)
		var name_l: Label = row["name"] as Label
		var lvl_l: Label = row["lvl_label"] as Label
		var badge_val: Label = row["badge_val"] as Label
		var lvl_bar: ProgressBar = row["lvl_bar"] as ProgressBar
		var btn: Button = row["btn"] as Button
		name_l.text = str(cfg["name"])
		lvl_l.text = "Lv. %d / %d" % [lvl, GameManager.MAX_UPGRADE_LEVEL]
		badge_val.text = str(lvl)
		lvl_bar.value = float(lvl)
		if lvl >= GameManager.MAX_UPGRADE_LEVEL:
			btn.text = "Maksimal"
			btn.disabled = true
		else:
			btn.text = GameManager.format_rp(cost)
			btn.disabled = cur_money < cost

	for item_id: String in _cosmetic_rows.keys():
		var row: Dictionary = _cosmetic_rows[item_id] as Dictionary
		var cat: String = str(row["cat"])
		var btn: Button = row["btn"] as Button
		var unlocked: bool = GameManager.is_cosmetic_unlocked(item_id)
		var equipped: bool = GameManager.get_equipped_cosmetic(cat) == item_id
		if equipped:
			btn.text = "Terpasang"
			btn.disabled = true
		elif unlocked:
			btn.text = "Pasang"
			btn.disabled = false
		else:
			var price: int = _cosmetic_price(cat, item_id)
			btn.text = GameManager.format_rp(price)
			btn.disabled = cur_money < price

	for prod_id: String in _iap_rows.keys():
		var row: Dictionary = _iap_rows[prod_id] as Dictionary
		var btn: Button = row["btn"] as Button
		var owned: bool = (prod_id == "remove_ads" and GameManager.is_ads_removed()) or (prod_id == "sultan_pack" and GameManager.has_sultan_pack())
		if owned:
			btn.text = "Aktif"
			btn.disabled = true
		else:
			var prod: Dictionary = GameManager.IAP_PRODUCTS[prod_id] as Dictionary
			btn.text = str(prod["price_label"])
			btn.disabled = false


func _cosmetic_price(cat: String, item_id: String) -> int:
	for entry: Dictionary in (GameManager.COSMETICS_CONFIG[cat] as Array):
		if str(entry["id"]) == item_id:
			return int(entry["price"])
	return 0


func _refresh_settings_ui() -> void:
	if GameManager == null:
		return
	_update_toggle_button_visual(_sfx_toggle, GameManager.is_sfx_enabled())
	_update_toggle_button_visual(_vib_toggle, GameManager.is_vibration_enabled())
	_update_toggle_button_visual(_motion_toggle, GameManager.is_reduced_motion())
	var preset: String = GameManager.get_quality_preset()
	var presets: Array[String] = ["auto", "low", "medium", "high"]
	var idx: int = presets.find(preset)
	_quality_opt.select(maxi(0, idx))


func _on_buy_upgrade_pressed(upgrade_id: String) -> void:
	if GameManager.buy_upgrade(upgrade_id):
		if AudioManager != null:
			AudioManager.play_sfx("cash_register")
	else:
		if AudioManager != null:
			AudioManager.play_sfx("ui_click", 0.7)


func _on_cosmetic_pressed(cat: String, item_id: String) -> void:
	if GameManager.buy_or_equip_cosmetic(cat, item_id):
		if AudioManager != null:
			AudioManager.play_sfx("cash_register")


func _on_buy_iap_pressed(prod_id: String) -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	AdsManager.purchase_iap(prod_id)


func _on_recap_double_pressed() -> void:
	recap_double_btn.disabled = true
	AdsManager.show_rewarded("double_salary")


func _on_recap_continue_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	_pop_modal_entry("recap")
	continue_to_shop_requested.emit()
