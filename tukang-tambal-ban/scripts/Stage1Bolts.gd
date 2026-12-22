class_name Stage1Bolts
extends Control

## Tahap 1: Simulasi Buka Baut Velg 3D & Kunci Roda Palang 3D (murni diegetik tanpa teks/tutor).
## - Pemain langsung mengetuk mur baut 3D yang sedang dicengkeram Kunci Roda Palang 3D (berkilau emas
##   dengan cincin target berputar) untuk memutar dan melepas mur ke nampan logam 3D.

signal stage_completed()
signal mistake_occurred(reason: String)
signal bolt_progress_feedback(text: String, color: Color)
signal bolt_unscrewed(bolt_idx: int, remaining_bolts: int)

const MAX_BOLTS: int = 6
const LOCK_PENALTY_SEC: float = 0.25

var workbench_3d: Workbench3D = null
var workbench_rect_control: Control = null

var _total_bolts: int = 4
var _next_bolt_idx: int = 0
var _lock_timer: float = 0.0
var _anim_time: float = 0.0
var _bolt_buttons: Array[Button] = []
var _bolt_removed: Array[bool] = []
var _bolt_angles: Array[float] = []
var _rng := RandomNumberGenerator.new()

var _style_transparent: StyleBoxEmpty = null


func _ready() -> void:
	theme = Palette.ui_theme()
	_rng.randomize()
	_style_transparent = StyleBoxEmpty.new()
	_build_ui_pool()
	visible = false
	set_process(false)


func _build_ui_pool() -> void:
	_bolt_removed.resize(MAX_BOLTS)
	_bolt_angles.resize(MAX_BOLTS)

	for i: int in MAX_BOLTS:
		var btn := Button.new()
		btn.name = "BoltBtn_%d" % i
		btn.custom_minimum_size = Vector2(68.0, 68.0)
		btn.size = Vector2(68.0, 68.0)
		btn.pivot_offset = Vector2(34.0, 34.0)
		btn.focus_mode = Control.FOCUS_ALL
		btn.flat = true
		btn.add_theme_stylebox_override("normal", _style_transparent)
		btn.add_theme_stylebox_override("hover", _style_transparent)
		btn.add_theme_stylebox_override("pressed", _style_transparent)
		btn.add_theme_stylebox_override("disabled", _style_transparent)
		btn.add_theme_stylebox_override("focus", _style_transparent)
		btn.pressed.connect(_on_bolt_pressed.bind(i))
		add_child(btn)
		_bolt_buttons.append(btn)
		_bolt_removed[i] = false
		_bolt_angles[i] = 0.0


func setup(bolt_count: int, vehicle_id: String = "V04") -> void:
	_total_bolts = clampi(bolt_count, 2, MAX_BOLTS)
	_next_bolt_idx = 0
	_lock_timer = 0.0
	_anim_time = 0.0

	for i: int in MAX_BOLTS:
		_bolt_removed[i] = (i >= _total_bolts)
		var btn: Button = _bolt_buttons[i]
		if i < _total_bolts:
			_bolt_angles[i] = -PI * 0.5 + TAU * float(i) / float(_total_bolts)
			btn.visible = true
			btn.disabled = false
			btn.text = ""
		else:
			btn.visible = false
			btn.disabled = true

	if workbench_3d != null:
		workbench_3d.setup_stage1(_total_bolts, vehicle_id)

	visible = true
	set_process(false)
	_layout_bolts()
	call_deferred("_layout_bolts")


func deactivate() -> void:
	visible = false
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible:
		_layout_bolts()


func _bolt_screen_pos(idx: int) -> Vector2:
	if workbench_3d != null and workbench_rect_control != null and workbench_3d.camera != null:
		var vp: Viewport = workbench_3d.get_viewport()
		if vp != null:
			var vp_size := Vector2(vp.size)
			if vp_size.x > 10.0 and vp_size.y > 10.0:
				var raw_p: Vector2 = workbench_3d.get_stage1_bolt_screen_pos(idx)
				var rect_pos: Vector2 = workbench_rect_control.position
				var rect_sz: Vector2 = workbench_rect_control.size
				return rect_pos + Vector2(raw_p.x / vp_size.x * rect_sz.x, raw_p.y / vp_size.y * rect_sz.y)
	var center := Vector2(size.x * 0.5, size.y * 0.5)
	var orbit_r: float = minf(size.x, size.y) * 0.22
	return center + Vector2(cos(_bolt_angles[idx]), sin(_bolt_angles[idx])) * orbit_r


func _layout_bolts() -> void:
	if _bolt_buttons.size() < _total_bolts or _bolt_angles.size() < _total_bolts:
		return
	for i: int in _total_bolts:
		var btn: Button = _bolt_buttons[i]
		var pos: Vector2 = _bolt_screen_pos(i)
		var px: float = clampf(pos.x - btn.size.x * 0.5, 0.0, maxf(0.0, size.x - btn.size.x))
		var py: float = clampf(pos.y - btn.size.y * 0.5, 0.0, maxf(0.0, size.y - btn.size.y))
		var target := Vector2(px, py)
		if not btn.position.is_equal_approx(target):
			btn.position = target


func _process(delta: float) -> void:
	if not visible:
		set_process(false)
		return
	if _lock_timer > 0.0:
		_lock_timer = maxf(0.0, _lock_timer - delta)
		if _lock_timer <= 0.0:
			set_process(false)
	else:
		set_process(false)


func _on_bolt_pressed(index: int) -> void:
	if not visible or _lock_timer > 0.0 or index >= _total_bolts:
		return
	if _bolt_removed[index]:
		return

	if index != _next_bolt_idx:
		_lock_timer = LOCK_PENALTY_SEC
		set_process(true)
		if workbench_3d != null:
			workbench_3d.trigger_stage1_error()
		if AudioManager != null:
			AudioManager.play_sfx("ui_click", 0.65, -2.0)
		if GameManager != null:
			GameManager.vibrate_ms(40)
		mistake_occurred.emit("wrong_bolt")
		return

	if AudioManager != null:
		AudioManager.play_wrench_tap(_next_bolt_idx)
	if GameManager != null:
		GameManager.vibrate_ms(25)

	var first_idx: int = _next_bolt_idx
	_mark_bolt_done(first_idx)
	_next_bolt_idx += 1

	var dbl_chance: float = GameManager.get_double_bolt_chance() if GameManager != null else 0.0
	var second_idx: int = -1
	if _next_bolt_idx < _total_bolts and dbl_chance > 0.0 and _rng.randf() < dbl_chance:
		second_idx = _next_bolt_idx
		_mark_bolt_done(second_idx)
		_next_bolt_idx += 1
		bolt_progress_feedback.emit(Loc.t("fb_double_bolt"), Palette.UI_AMBER)

	if workbench_3d != null:
		workbench_3d.trigger_stage1_unscrew(first_idx, _next_bolt_idx)
		if second_idx != -1:
			workbench_3d.trigger_stage1_unscrew(second_idx, _next_bolt_idx)

	bolt_unscrewed.emit(first_idx, maxi(0, _total_bolts - _next_bolt_idx))

	if _next_bolt_idx >= _total_bolts:
		deactivate()
		stage_completed.emit()


func _mark_bolt_done(idx: int) -> void:
	_bolt_removed[idx] = true
	var btn: Button = _bolt_buttons[idx]
	btn.disabled = true
	btn.visible = false
