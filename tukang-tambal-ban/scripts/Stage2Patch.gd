class_name Stage2Patch
extends Control

## Tahap 2: Simulasi Gosok, Lem & Alat Pres Karet Tambal Ban 3D.
## - Terhubung dengan Workbench3D yang merender penampang ban karet 3D di atas landasan
##   Alat Pres C-Clamp 3D, lubang bocor dengan gelembung udara 3D yang naik ke atas,
##   serta Kepala Pres & Karet Tambal 3D yang bergeser dan menekan ban secara fisik.

signal stage_completed(is_perfect: bool)
signal mistake_occurred(reason: String)

const BAR_MAX_WIDTH: float = 420.0
const BAR_HEIGHT: float = 28.0
const BASE_GREEN_FRACTION: float = 0.28
const GOLD_RATIO_OF_GREEN: float = 0.20
const FREEZE_PENALTY_SEC: float = 0.50

var workbench_3d: Workbench3D = null

var _cursor_norm: float = 0.15
var _cursor_dir: float = 1.0
var _speed_norm_per_sec: float = 0.85
var _green_half_norm: float = 0.14
var _gold_half_norm: float = 0.028
var _freeze_timer: float = 0.0

var _title_label: Label = null
var _hint_label: Label = null
var _tap_button: Button = null


func _ready() -> void:
	theme = Palette.ui_theme()
	_build_ui()
	visible = false
	set_process(false)


func _build_ui() -> void:
	_title_label = Label.new()
	_title_label.text = "Tambal Ban  —  Paskan Alat Pres di Atas Lubang Bocor"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_override("font", Palette.font_display())
	_title_label.add_theme_font_size_override("font_size", 17)
	_title_label.add_theme_color_override("font_color", Palette.UI_ESPRESSO)
	_title_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title_label.offset_top = 2.0
	_title_label.offset_bottom = 26.0
	add_child(_title_label)

	_hint_label = Label.new()
	_hint_label.text = "Tepat di Tengah Lubang (Emas) = Tip +25% & Angin Awal +25%"
	_hint_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_hint_label.add_theme_font_override("font", Palette.font_medium())
	_hint_label.add_theme_font_size_override("font_size", 12)
	_hint_label.add_theme_color_override("font_color", Palette.UI_MUTED_INK)
	_hint_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_hint_label.offset_top = 25.0
	_hint_label.offset_bottom = 44.0
	add_child(_hint_label)

	_tap_button = Button.new()
	_tap_button.name = "PatchTapButton"
	_tap_button.text = "Pres & Tempel Karet Sekarang"
	_tap_button.custom_minimum_size = Vector2(310.0, 58.0)
	_tap_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_tap_button.offset_left = -165.0
	_tap_button.offset_right = 165.0
	_tap_button.offset_top = -66.0
	_tap_button.offset_bottom = -8.0
	_tap_button.add_theme_font_override("font", Palette.font_display())
	_tap_button.add_theme_font_size_override("font_size", 18)
	_tap_button.add_theme_color_override("font_color", Palette.UI_ESPRESSO)
	_tap_button.add_theme_color_override("font_hover_color", Palette.UI_ESPRESSO)
	_tap_button.add_theme_color_override("font_pressed_color", Palette.UI_ESPRESSO)
	_tap_button.add_theme_color_override("font_focus_color", Palette.UI_ESPRESSO)

	var sb_n := StyleBoxFlat.new()
	sb_n.bg_color = Palette.UI_AMBER
	sb_n.border_color = Palette.UI_AMBER_DARK
	sb_n.set_border_width_all(2)
	sb_n.border_width_bottom = 6
	sb_n.set_corner_radius_all(18)
	sb_n.shadow_color = Color(0.20, 0.11, 0.04, 0.16)
	sb_n.shadow_size = 5
	sb_n.shadow_offset = Vector2(0, 2)

	var sb_h := sb_n.duplicate() as StyleBoxFlat
	sb_h.bg_color = Palette.UI_AMBER.lightened(0.05)

	var sb_p := sb_n.duplicate() as StyleBoxFlat
	sb_p.bg_color = Palette.UI_AMBER.darkened(0.08)
	sb_p.border_width_bottom = 3
	sb_p.shadow_size = 2

	_tap_button.add_theme_stylebox_override("normal", sb_n)
	_tap_button.add_theme_stylebox_override("hover", sb_h)
	_tap_button.add_theme_stylebox_override("focus", sb_n)
	_tap_button.add_theme_stylebox_override("pressed", sb_p)
	_tap_button.pressed.connect(_trigger_patch_tap)
	add_child(_tap_button)


func setup(base_bar_speed_px: float, day_speed_mult: float) -> void:
	var bar_w: float = _bar_rect().size.x
	var effective_px_speed: float = base_bar_speed_px * day_speed_mult
	_speed_norm_per_sec = effective_px_speed / maxf(180.0, bar_w)

	var zone_mult: float = GameManager.get_patch_zone_multiplier() if GameManager != null else 1.0
	var green_frac: float = clampf(BASE_GREEN_FRACTION * zone_mult, 0.14, 0.72)
	_green_half_norm = green_frac * 0.5
	_gold_half_norm = _green_half_norm * GOLD_RATIO_OF_GREEN

	_cursor_norm = 0.08
	_cursor_dir = 1.0
	_freeze_timer = 0.0
	if workbench_3d != null:
		workbench_3d.setup_stage2(_green_half_norm, _gold_half_norm)
		workbench_3d.update_stage2_state(_cursor_norm, false)
	visible = true
	set_process(true)
	queue_redraw()


func deactivate() -> void:
	visible = false
	set_process(false)


func _gui_input(event: InputEvent) -> void:
	if not visible:
		return
	if event is InputEventScreenTouch and (event as InputEventScreenTouch).pressed:
		accept_event()
		_trigger_patch_tap()
	elif event is InputEventMouseButton:
		var mb: InputEventMouseButton = event as InputEventMouseButton
		if mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
			accept_event()
			_trigger_patch_tap()


func _process(delta: float) -> void:
	if not visible:
		return
	if _freeze_timer > 0.0:
		_freeze_timer = maxf(0.0, _freeze_timer - delta)
		if workbench_3d != null:
			workbench_3d.update_stage2_state(_cursor_norm, _freeze_timer > 0.0)
		queue_redraw()
		return

	_cursor_norm += _cursor_dir * _speed_norm_per_sec * delta
	if _cursor_norm >= 1.0:
		_cursor_norm = 1.0 - (_cursor_norm - 1.0)
		_cursor_dir = -1.0
	elif _cursor_norm <= 0.0:
		_cursor_norm = -_cursor_norm
		_cursor_dir = 1.0

	if workbench_3d != null:
		workbench_3d.update_stage2_state(_cursor_norm, false)
	queue_redraw()


func _trigger_patch_tap() -> void:
	if not visible or _freeze_timer > 0.0:
		return

	var dist: float = absf(_cursor_norm - 0.5)
	if dist <= _gold_half_norm:
		if AudioManager != null:
			AudioManager.play_sfx("patch_perfect")
		if GameManager != null:
			GameManager.vibrate_ms(50)
		deactivate()
		stage_completed.emit(true)
	elif dist <= _green_half_norm:
		if AudioManager != null:
			AudioManager.play_sfx("patch_good")
		if GameManager != null:
			GameManager.vibrate_ms(30)
		deactivate()
		stage_completed.emit(false)
	else:
		_freeze_timer = FREEZE_PENALTY_SEC
		if workbench_3d != null:
			workbench_3d.update_stage2_state(_cursor_norm, true)
		if AudioManager != null:
			AudioManager.play_sfx("ui_click", 0.55, -1.0)
		if GameManager != null:
			GameManager.vibrate_ms(45)
		queue_redraw()
		mistake_occurred.emit("patch_miss")


func evaluate_cursor_zone(norm_pos: float) -> String:
	var dist: float = absf(norm_pos - 0.5)
	if dist <= _gold_half_norm:
		return "gold"
	if dist <= _green_half_norm:
		return "green"
	return "red"


func _bar_rect() -> Rect2:
	var panel_w: float = size.x if size.x > 100.0 else 516.0
	var panel_h: float = size.y if size.y > 100.0 else 360.0
	var bar_w: float = minf(BAR_MAX_WIDTH, panel_w - 36.0)
	var x0: float = (panel_w - bar_w) * 0.5
	var y0: float = panel_h - 104.0
	return Rect2(x0, y0, bar_w, BAR_HEIGHT)


func _draw() -> void:
	if workbench_3d != null:
		workbench_3d.update_stage2_state(_cursor_norm, _freeze_timer > 0.0)
