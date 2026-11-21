class_name Stage3Pump
extends Control

## Tahap 3: Simulasi Pompa Tekanan Angin Kompresor 3D & Ban 3D Mengembang Real-Time.
## - Terhubung dengan Workbench3D yang merender Ban Karet 3D yang awalnya kempes/gepeng
##   di atas meja kerja, mengembang bulat secara fisik saat dipompa melalui Selang Kompresor 3D
##   yang berdenyut, lengkap dengan Tiang Manometer Analog 3D berjarum putar & asap ledakan 3D.

signal stage_completed()
signal overpressure_exploded()

const OVERPRESSURE_TOLERANCE_PSI: float = 1.5
const EXPLOSION_PENALTY_SEC: float = 1.5
const TICK_SOUND_INTERVAL: float = 0.11

var workbench_3d: Workbench3D = null

var current_psi: float = 0.0
var zone_min_psi: float = 30.0
var zone_max_psi: float = 36.0
var fill_rate_psi: float = 28.0

var _is_holding: bool = false
var _penalty_timer: float = 0.0
var _tick_accum: float = 0.0

var _title_label: Label = null
var _psi_label: Label = null
var _pump_btn: Button = null


func _ready() -> void:
	theme = Palette.ui_theme()
	_build_ui()
	visible = false
	set_process(false)


func _build_ui() -> void:
	_title_label = Label.new()
	_title_label.text = "Pompa Ban  —  Tahan hingga Ban Mengembang Bulat"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_override("font", Palette.font_display())
	_title_label.add_theme_font_size_override("font_size", 17)
	_title_label.add_theme_color_override("font_color", Palette.UI_ESPRESSO)
	_title_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title_label.offset_top = 2.0
	_title_label.offset_bottom = 26.0
	add_child(_title_label)

	_psi_label = Label.new()
	_psi_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_psi_label.add_theme_font_override("font", Palette.font_bold())
	_psi_label.add_theme_font_size_override("font_size", 14)
	_psi_label.add_theme_color_override("font_color", Palette.UI_MUTED_INK)
	_psi_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_psi_label.offset_top = 25.0
	_psi_label.offset_bottom = 44.0
	add_child(_psi_label)

	_pump_btn = Button.new()
	_pump_btn.name = "HoldPumpButton"
	_pump_btn.text = "Tahan Pompa Angin"
	_pump_btn.custom_minimum_size = Vector2(310.0, 58.0)
	_pump_btn.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_pump_btn.offset_left = -165.0
	_pump_btn.offset_right = 165.0
	_pump_btn.offset_top = -66.0
	_pump_btn.offset_bottom = -8.0
	_pump_btn.add_theme_font_override("font", Palette.font_display())
	_pump_btn.add_theme_font_size_override("font_size", 18)
	_pump_btn.add_theme_color_override("font_color", Palette.FLOUR_WHITE)
	_pump_btn.add_theme_color_override("font_hover_color", Palette.FLOUR_WHITE)
	_pump_btn.add_theme_color_override("font_pressed_color", Palette.FLOUR_WHITE)
	_pump_btn.add_theme_color_override("font_focus_color", Palette.FLOUR_WHITE)
	_pump_btn.add_theme_color_override("font_disabled_color", Palette.FLOUR_WHITE)

	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Palette.UI_EMERALD
	sb_n.border_color = Palette.UI_EMERALD_DARK
	sb_n.set_border_width_all(2)
	sb_n.border_width_bottom = 6
	sb_n.set_corner_radius_all(18)
	sb_n.shadow_color = Color(0.20, 0.11, 0.04, 0.16)
	sb_n.shadow_size = 5
	sb_n.shadow_offset = Vector2(0, 2)

	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Palette.UI_EMERALD.lightened(0.05)

	var sb_p := sb_n.duplicate() as StyleBoxFlat
	sb_p.bg_color = Palette.UI_EMERALD_DARK
	sb_p.border_width_bottom = 3
	sb_p.shadow_size = 2

	var sb_d := sb_n.duplicate() as StyleBoxFlat
	sb_d.bg_color = Palette.UI_CORAL
	sb_d.border_color = Palette.UI_CORAL_DARK
	sb_d.border_width_bottom = 3

	_pump_btn.add_theme_stylebox_override("normal", sb_n)
	_pump_btn.add_theme_stylebox_override("hover", sb_h)
	_pump_btn.add_theme_stylebox_override("focus", sb_n)
	_pump_btn.add_theme_stylebox_override("pressed", sb_p)
	_pump_btn.add_theme_stylebox_override("disabled", sb_d)

	_pump_btn.button_down.connect(_on_pump_down)
	_pump_btn.button_up.connect(_on_pump_up)
	add_child(_pump_btn)


func setup(vehicle_id: String, start_perfect_bonus: bool) -> void:
	var bounds: Vector2 = GameManager.get_pump_zone_bounds(vehicle_id) if GameManager != null else Vector2(30.0, 36.0)
	zone_min_psi = bounds.x
	zone_max_psi = bounds.y
	fill_rate_psi = GameManager.get_pump_fill_rate() if GameManager != null else 28.0

	current_psi = 12.5 if start_perfect_bonus else 0.0
	_is_holding = false
	_penalty_timer = 0.0
	_tick_accum = 0.0
	_pump_btn.disabled = false
	_pump_btn.text = "Tahan Pompa Angin"

	var max_psi: float = GameManager.MAX_PUMP_PSI if GameManager != null else 50.0
	if workbench_3d != null:
		workbench_3d.setup_stage3(((zone_min_psi + zone_max_psi) * 0.5) / max_psi)
		workbench_3d.update_stage3_state(current_psi / max_psi, false, false)

	_update_psi_text()
	visible = true
	set_process(true)
	queue_redraw()


func deactivate() -> void:
	reset_hold_state()
	visible = false
	set_process(false)


func reset_hold_state() -> void:
	_is_holding = false


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		_is_holding = false
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		_is_holding = false


func _on_pump_down() -> void:
	if not visible or _penalty_timer > 0.0:
		return
	_is_holding = true
	_tick_accum = TICK_SOUND_INTERVAL


func _on_pump_up() -> void:
	if not visible or not _is_holding:
		return
	_is_holding = false
	if _penalty_timer > 0.0:
		return

	if current_psi >= zone_min_psi and current_psi <= zone_max_psi + OVERPRESSURE_TOLERANCE_PSI:
		if AudioManager != null:
			AudioManager.play_sfx("patch_good", 1.15)
		if GameManager != null:
			GameManager.vibrate_ms(35)
		deactivate()
		stage_completed.emit()
	elif current_psi > zone_max_psi + OVERPRESSURE_TOLERANCE_PSI:
		_trigger_explosion()
	else:
		if AudioManager != null:
			AudioManager.play_sfx("pump_tick", 0.78, -5.0)
		_update_psi_text()
		queue_redraw()


func _process(delta: float) -> void:
	if not visible:
		return
	var max_psi: float = GameManager.MAX_PUMP_PSI if GameManager != null else 50.0
	if _penalty_timer > 0.0:
		_penalty_timer = maxf(0.0, _penalty_timer - delta)
		_pump_btn.text = "Ban Meledak! (%.1fd)" % _penalty_timer
		if _penalty_timer <= 0.0:
			current_psi = 0.0
			_pump_btn.disabled = false
			_pump_btn.text = "Tahan Pompa Angin"
			_update_psi_text()
		if workbench_3d != null:
			workbench_3d.update_stage3_state(current_psi / max_psi, false, _penalty_timer > 0.0)
		queue_redraw()
		return

	if _is_holding:
		current_psi += fill_rate_psi * delta
		_tick_accum += delta
		if _tick_accum >= TICK_SOUND_INTERVAL:
			_tick_accum = 0.0
			if AudioManager != null:
				AudioManager.play_sfx("pump_tick", 0.9 + (current_psi / max_psi) * 0.45, -4.0)

		if current_psi > zone_max_psi + OVERPRESSURE_TOLERANCE_PSI:
			current_psi = max_psi
			_trigger_explosion()
			return
		_update_psi_text()

	if workbench_3d != null:
		workbench_3d.update_stage3_state(current_psi / max_psi, _is_holding, false)
	queue_redraw()


func _trigger_explosion() -> void:
	_is_holding = false
	_penalty_timer = EXPLOSION_PENALTY_SEC
	_pump_btn.disabled = true
	_pump_btn.text = "Ban Meledak! (1.5d)"
	var max_psi: float = GameManager.MAX_PUMP_PSI if GameManager != null else 50.0
	if workbench_3d != null:
		workbench_3d.update_stage3_state(current_psi / max_psi, false, true)
	if AudioManager != null:
		AudioManager.play_sfx("tire_pop")
	if GameManager != null:
		GameManager.vibrate_ms(180)
	_update_psi_text()
	queue_redraw()
	overpressure_exploded.emit()


func _update_psi_text() -> void:
	var status_tag: String = "KEMPES"
	if _penalty_timer > 0.0:
		status_tag = "MELEDAK!"
	elif current_psi >= zone_min_psi and current_psi <= zone_max_psi + OVERPRESSURE_TOLERANCE_PSI:
		status_tag = "PAS & SIAP LEPAS!"
	elif current_psi > zone_max_psi + OVERPRESSURE_TOLERANCE_PSI:
		status_tag = "TERLALU KERAS!"
	var txt: String = "Tekanan: %.0f PSI (%s)   •   Ideal: %.0f – %.0f PSI" % [current_psi, status_tag, zone_min_psi, zone_max_psi]
	if _psi_label.text != txt:
		_psi_label.text = txt


func _gauge_rect() -> Rect2:
	var panel_w: float = size.x if size.x > 100.0 else 516.0
	var panel_h: float = size.y if size.y > 100.0 else 360.0
	var bar_w: float = minf(420.0, panel_w - 36.0)
	var x0: float = (panel_w - bar_w) * 0.5
	var y0: float = panel_h - 104.0
	return Rect2(x0, y0, bar_w, 28.0)


func _draw() -> void:
	var max_psi: float = GameManager.MAX_PUMP_PSI if GameManager != null else 50.0
	if workbench_3d != null:
		workbench_3d.update_stage3_state(current_psi / max_psi, _is_holding, _penalty_timer > 0.0)
