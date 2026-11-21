class_name Stage1Bolts
extends Control

## Tahap 1: Simulasi Buka Baut Velg 3D & Kunci Roda Palang 3D.
## - Terhubung langsung dengan Workbench3D untuk merender roda 3D, cakram rem 3D,
##   drat baut baja 3D, mur segi enam 3D yang berputar lepas ke nampan logam 3D,
##   serta Kunci Roda Palang Empat 3D yang berputar 360 derajat membuka mur.

signal stage_completed()
signal mistake_occurred(reason: String)
signal bolt_progress_feedback(text: String, color: Color)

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

var _title_label: Label = null
var _double_chance_label: Label = null
var _style_transparent: StyleBoxEmpty = null
var _last_size: Vector2 = Vector2.ZERO


func _ready() -> void:
	theme = Palette.ui_theme()
	_rng.randomize()
	_style_transparent = StyleBoxEmpty.new()
	_build_ui_pool()
	visible = false
	set_process(false)


func _build_ui_pool() -> void:
	_title_label = Label.new()
	_title_label.text = "Lepas Baut Velg (0 / 4)"
	_title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_title_label.add_theme_font_override("font", Palette.font_display())
	_title_label.add_theme_font_size_override("font_size", 18)
	_title_label.add_theme_color_override("font_color", Palette.UI_ESPRESSO)
	_title_label.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	_title_label.offset_top = 2.0
	_title_label.offset_bottom = 28.0
	add_child(_title_label)

	_double_chance_label = Label.new()
	_double_chance_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_double_chance_label.add_theme_font_override("font", Palette.font_medium())
	_double_chance_label.add_theme_font_size_override("font_size", 13)
	_double_chance_label.add_theme_color_override("font_color", Palette.UI_MUTED_INK)
	_double_chance_label.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_double_chance_label.offset_top = -26.0
	_double_chance_label.offset_bottom = -4.0
	add_child(_double_chance_label)

	_bolt_removed.resize(MAX_BOLTS)
	_bolt_angles.resize(MAX_BOLTS)

	for i: int in MAX_BOLTS:
		var btn := Button.new()
		btn.name = "BoltBtn_%d" % i
		btn.custom_minimum_size = Vector2(58.0, 58.0)
		btn.size = Vector2(58.0, 58.0)
		btn.pivot_offset = Vector2(29.0, 29.0)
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


func setup(bolt_count: int) -> void:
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
		workbench_3d.setup_stage1(_total_bolts)

	_update_header_text()
	visible = true
	set_process(true)
	_layout_bolts()
	queue_redraw()


func _update_header_text() -> void:
	_title_label.text = "Lepas Baut Velg (%d / %d)" % [_next_bolt_idx, _total_bolts]
	var dbl_pct: int = int(round((GameManager.get_double_bolt_chance() if GameManager != null else 0.0) * 100.0))
	if dbl_pct > 0:
		_double_chance_label.text = "Kunci Pas Elektrik aktif  •  Peluang 2x baut %d%%" % dbl_pct
	else:
		_double_chance_label.text = "Ketuk mur baut nomor %d untuk memutar kunci roda palang" % mini(_next_bolt_idx + 1, _total_bolts)


func deactivate() -> void:
	visible = false
	set_process(false)


func _notification(what: int) -> void:
	if what == NOTIFICATION_RESIZED and visible:
		_layout_bolts()
		queue_redraw()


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
		btn.position = pos - btn.size * 0.5
	_last_size = size


func _process(delta: float) -> void:
	if not visible:
		return
	_anim_time += delta
	_layout_bolts()

	if _lock_timer > 0.0:
		_lock_timer = maxf(0.0, _lock_timer - delta)

	queue_redraw()


func _on_bolt_pressed(index: int) -> void:
	if not visible or _lock_timer > 0.0 or index >= _total_bolts:
		return
	if _bolt_removed[index]:
		return

	if index != _next_bolt_idx:
		_lock_timer = LOCK_PENALTY_SEC
		if workbench_3d != null:
			workbench_3d.trigger_stage1_error()
		if AudioManager != null:
			AudioManager.play_sfx("ui_click", 0.65, -2.0)
		if GameManager != null:
			GameManager.vibrate_ms(40)
		queue_redraw()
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
		bolt_progress_feedback.emit("2x Baut!", Palette.UI_AMBER)

	if workbench_3d != null:
		workbench_3d.trigger_stage1_unscrew(first_idx, _next_bolt_idx)
		if second_idx != -1:
			workbench_3d.trigger_stage1_unscrew(second_idx, _next_bolt_idx)

	_update_header_text()
	queue_redraw()

	if _next_bolt_idx >= _total_bolts:
		deactivate()
		stage_completed.emit()


func _mark_bolt_done(idx: int) -> void:
	_bolt_removed[idx] = true
	var btn: Button = _bolt_buttons[idx]
	btn.disabled = true


func _draw() -> void:
	var font_disp: Font = Palette.font_display()
	if font_disp == null:
		return

	# Gambar badge nomor baut mengambang tepat di atas mur baut 3D yang belum dilepas
	for i: int in _total_bolts:
		if _bolt_removed[i]:
			continue
		var p: Vector2 = _bolt_screen_pos(i)
		var is_target: bool = (i == _next_bolt_idx)
		var is_err: bool = is_target and (_lock_timer > 0.0)
		var badge_offset := Vector2(0.0, 26.0 if p.y > size.y * 0.5 else -26.0)
		var badge_p: Vector2 = p + badge_offset
		var bg_col: Color = Palette.UI_CORAL if is_err else (Palette.UI_AMBER if is_target else Color(0.98, 0.96, 0.91, 0.92))
		var rim_col: Color = Palette.UI_CORAL_DARK if is_err else (Palette.UI_AMBER_DARK if is_target else Palette.UI_WALNUT_BORDER)
		var txt_col: Color = Palette.FLOUR_WHITE if is_err else Palette.UI_ESPRESSO
		var rad: float = 15.0 if is_target else 13.0

		draw_circle(badge_p, rad + 2.0, rim_col, true, -1.0, true)
		draw_circle(badge_p, rad, bg_col, true, -1.0, true)
		draw_string(font_disp, badge_p + Vector2(-12.0, 6.0), str(i + 1), HORIZONTAL_ALIGNMENT_CENTER, 24.0, 16, txt_col)
