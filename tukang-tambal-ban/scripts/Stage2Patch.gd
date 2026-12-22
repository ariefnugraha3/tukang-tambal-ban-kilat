class_name Stage2Patch
extends Control

## Tahap 2: Simulasi Alat Pres Karet Tambal Ban 3D (murni diegetik tanpa teks/tutor/tombol 2D).
## - Pemain mengetuk langsung area meja kerja 3D tepat saat kepala pres vulkanisir & karet tambal
##   berada di atas zona lem hijau/emas dan lubang paku bocor yang mengeluarkan gelembung udara 3D.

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


func _ready() -> void:
	theme = Palette.ui_theme()
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	set_process(false)


func setup(base_bar_speed_px: float, day_speed_mult: float, vehicle_id: String = "V04") -> void:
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
		workbench_3d.setup_stage2(_green_half_norm, _gold_half_norm, vehicle_id)
		workbench_3d.update_stage2_state(_cursor_norm, false)
	visible = true
	set_process(true)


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
