class_name Stage3Pump
extends Control

## Tahap 3: Simulasi Pompa Angin 3D Langsung (tanpa tombol 2D & tanpa teks/tutor!).
## - Pemain langsung mengetuk (atau menahan) badan & gagang Pompa Angin 3D di meja kerja
##   untuk memompa angin melalui selang ke ban kempes hingga mengembang bulat di zona hijau manometer 3D.

signal stage_completed()
signal overpressure_exploded()
signal pump_stroke(psi_norm: float)

const OVERPRESSURE_TOLERANCE_PSI: float = 1.5
const EXPLOSION_PENALTY_SEC: float = 1.5
const TICK_SOUND_INTERVAL: float = 0.11
const TAP_BURST_BASE_PSI: float = 4.8
const HOLD_CONTINUOUS_DELAY_SEC: float = 0.18

var workbench_3d: Workbench3D = null
var workbench_rect_control: Control = null

var current_psi: float = 0.0
var zone_min_psi: float = 30.0
var zone_max_psi: float = 36.0
var fill_rate_psi: float = 28.0

var _is_holding: bool = false
var _hold_elapsed: float = 0.0
var _penalty_timer: float = 0.0
var _tick_accum: float = 0.0

var _pump_hit_btn: Button = null
var _style_transparent: StyleBoxEmpty = null


func _ready() -> void:
	theme = Palette.ui_theme()
	_style_transparent = StyleBoxEmpty.new()
	_build_hit_area()
	visible = false
	set_process(false)


func _build_hit_area() -> void:
	# Area sentuh transparan yang diproyeksikan tepat menutupi objek Pompa Angin 3D (tanpa tombol UI terlihat!)
	_pump_hit_btn = Button.new()
	_pump_hit_btn.name = "Pump3DHitArea"
	_pump_hit_btn.text = ""
	_pump_hit_btn.custom_minimum_size = Vector2(180.0, 220.0)
	_pump_hit_btn.size = Vector2(180.0, 220.0)
	_pump_hit_btn.focus_mode = Control.FOCUS_ALL
	_pump_hit_btn.flat = true
	_pump_hit_btn.add_theme_stylebox_override("normal", _style_transparent)
	_pump_hit_btn.add_theme_stylebox_override("hover", _style_transparent)
	_pump_hit_btn.add_theme_stylebox_override("pressed", _style_transparent)
	_pump_hit_btn.add_theme_stylebox_override("disabled", _style_transparent)
	_pump_hit_btn.add_theme_stylebox_override("focus", _style_transparent)
	_pump_hit_btn.button_down.connect(_on_pump_down)
	_pump_hit_btn.button_up.connect(_on_pump_up)
	add_child(_pump_hit_btn)


func setup(vehicle_id: String, start_perfect_bonus: bool) -> void:
	var bounds: Vector2 = GameManager.get_pump_zone_bounds(vehicle_id) if GameManager != null else Vector2(30.0, 36.0)
	zone_min_psi = bounds.x
	zone_max_psi = bounds.y
	fill_rate_psi = GameManager.get_pump_fill_rate() if GameManager != null else 28.0

	current_psi = 12.5 if start_perfect_bonus else 0.0
	_is_holding = false
	_hold_elapsed = 0.0
	_penalty_timer = 0.0
	_tick_accum = 0.0
	_pump_hit_btn.disabled = false

	var max_psi: float = GameManager.MAX_PUMP_PSI if GameManager != null else 50.0
	if workbench_3d != null:
		workbench_3d.setup_stage3(((zone_min_psi + zone_max_psi) * 0.5) / max_psi, vehicle_id)
		workbench_3d.update_stage3_state(current_psi / max_psi, false, false)

	visible = true
	set_process(true)
	_layout_pump_hit_area()
	call_deferred("_layout_pump_hit_area")


func deactivate() -> void:
	reset_hold_state()
	visible = false
	set_process(false)


func reset_hold_state() -> void:
	_is_holding = false
	_hold_elapsed = 0.0


func get_psi_norm() -> float:
	var max_psi: float = GameManager.MAX_PUMP_PSI if GameManager != null else 50.0
	return clampf(current_psi / maxf(1.0, max_psi), 0.0, 1.0)


func is_actively_pumping() -> bool:
	return visible and _is_holding and _penalty_timer <= 0.0


func _notification(what: int) -> void:
	if what == NOTIFICATION_VISIBILITY_CHANGED and not visible:
		reset_hold_state()
	elif what == NOTIFICATION_WM_WINDOW_FOCUS_OUT:
		reset_hold_state()
	elif what == NOTIFICATION_RESIZED and visible:
		_layout_pump_hit_area()


func _pump_screen_pos() -> Vector2:
	if workbench_3d != null and workbench_rect_control != null and workbench_3d.camera != null:
		var vp: Viewport = workbench_3d.get_viewport()
		if vp != null:
			var vp_size := Vector2(vp.size)
			if vp_size.x > 10.0 and vp_size.y > 10.0:
				var raw_p: Vector2 = workbench_3d.get_stage3_pump_screen_pos()
				var rect_pos: Vector2 = workbench_rect_control.position
				var rect_sz: Vector2 = workbench_rect_control.size
				return rect_pos + Vector2(raw_p.x / vp_size.x * rect_sz.x, raw_p.y / vp_size.y * rect_sz.y)
	return Vector2(size.x * 0.72, size.y * 0.52)


func _layout_pump_hit_area() -> void:
	if _pump_hit_btn == null:
		return
	var p: Vector2 = _pump_screen_pos()
	var w: float = minf(190.0, maxf(64.0, size.x * 0.42))
	var h: float = minf(240.0, maxf(64.0, size.y * 0.62))
	var target_sz := Vector2(w, h)
	if not _pump_hit_btn.size.is_equal_approx(target_sz):
		_pump_hit_btn.size = target_sz
	var px: float = clampf(p.x - w * 0.5, 0.0, maxf(0.0, size.x - w))
	var py: float = clampf(p.y - h * 0.5, 0.0, maxf(0.0, size.y - h))
	var target_pos := Vector2(px, py)
	if not _pump_hit_btn.position.is_equal_approx(target_pos):
		_pump_hit_btn.position = target_pos


func _on_pump_down() -> void:
	if not visible or _penalty_timer > 0.0:
		return
	_is_holding = true
	_hold_elapsed = 0.0
	_tick_accum = 0.0

	# Setiap ketukan pada Pompa Angin 3D langsung menekan gagang & memompa 1 hembusan angin!
	var max_psi: float = GameManager.MAX_PUMP_PSI if GameManager != null else 50.0
	var rate_scale: float = clampf(fill_rate_psi / 28.0, 1.0, 1.25)
	var burst: float = minf(5.1, TAP_BURST_BASE_PSI * rate_scale)
	current_psi += burst

	if workbench_3d != null:
		workbench_3d.trigger_stage3_pump_stroke()
		workbench_3d.update_stage3_state(minf(current_psi, max_psi) / max_psi, true, false)
	if AudioManager != null:
		AudioManager.play_sfx("pump_tick", 0.90 + clampf(current_psi / max_psi, 0.0, 1.0) * 0.45, -3.5)
	if GameManager != null:
		GameManager.vibrate_ms(18)

	pump_stroke.emit(clampf(current_psi / maxf(1.0, max_psi), 0.0, 1.0))

	if current_psi > zone_max_psi + OVERPRESSURE_TOLERANCE_PSI:
		current_psi = max_psi
		_trigger_explosion()


func _on_pump_up() -> void:
	if not visible or not _is_holding:
		return
	_is_holding = false
	_hold_elapsed = 0.0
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


func _process(delta: float) -> void:
	if not visible:
		return
	var max_psi: float = GameManager.MAX_PUMP_PSI if GameManager != null else 50.0
	if _penalty_timer > 0.0:
		_penalty_timer = maxf(0.0, _penalty_timer - delta)
		if _penalty_timer <= 0.0:
			current_psi = 0.0
			_pump_hit_btn.disabled = false
		if workbench_3d != null:
			workbench_3d.update_stage3_state(current_psi / max_psi, false, _penalty_timer > 0.0)
		return

	if _is_holding:
		_hold_elapsed += delta
		if _hold_elapsed >= HOLD_CONTINUOUS_DELAY_SEC:
			current_psi += fill_rate_psi * delta
			_tick_accum += delta
			if _tick_accum >= TICK_SOUND_INTERVAL:
				_tick_accum = 0.0
				if AudioManager != null:
					AudioManager.play_sfx("pump_tick", 0.9 + (current_psi / max_psi) * 0.45, -4.0)
				pump_stroke.emit(clampf(current_psi / maxf(1.0, max_psi), 0.0, 1.0))
			if current_psi > zone_max_psi + OVERPRESSURE_TOLERANCE_PSI:
				current_psi = max_psi
				_trigger_explosion()
				return

	if workbench_3d != null:
		workbench_3d.update_stage3_state(current_psi / max_psi, _is_holding and _hold_elapsed >= HOLD_CONTINUOUS_DELAY_SEC, false)


func _trigger_explosion() -> void:
	_is_holding = false
	_hold_elapsed = 0.0
	_penalty_timer = EXPLOSION_PENALTY_SEC
	_pump_hit_btn.disabled = true
	var max_psi: float = GameManager.MAX_PUMP_PSI if GameManager != null else 50.0
	if workbench_3d != null:
		workbench_3d.update_stage3_state(current_psi / max_psi, false, true)
	if AudioManager != null:
		AudioManager.play_sfx("tire_pop")
	if GameManager != null:
		GameManager.vibrate_ms(180)
	overpressure_exploded.emit()
