class_name CameraRig3D
extends Node3D

## Rig kamera ortografis terkunci sesuai VISUAL_STYLE_GUIDE.md §2.
## - Yaw 45°, Pitch 35°, Roll 0°, KEEP_WIDTH, WIDTH_M = 6.8 m.
## - Membingkai dunia 3D tepat di ruang terbuka antara HUD atas dan panel mini-game bawah.
## - Memiliki dirty-check ketat (Android Guide §A.4.4) dan micro screen-shake trauma-based.

const YAW_DEG: float = 45.0
const PITCH_DEG: float = 35.0
const WIDTH_M: float = 6.8
const DISTANCE_M: float = 30.0
const NEAR_M: float = 0.05
const FAR_M: float = 200.0

var camera: Camera3D = null
var base_focus: Vector3 = Vector3(2.35, 0.45, 2.35)
var band_center_offset_px: float = -105.0 # Negatif = objek naik ke atas layar (di antara HUD atas & panel bawah)

var _trauma: float = 0.0
var _shake_time: float = 0.0
var _decay_rate: float = 3.2
var _max_shake_m: float = 0.09

var _last_applied_focus: Vector3 = Vector3(INF, INF, INF)
var _last_applied_offset_px: float = INF
var _last_viewport_size: Vector2 = Vector2(-1.0, -1.0)
var _last_shake_vec: Vector3 = Vector3(INF, INF, INF)


func _ready() -> void:
	_make_camera()
	_apply_aim_if_dirty()
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_on_viewport_size_changed):
		get_viewport().size_changed.connect(_on_viewport_size_changed)
	set_process(false)


func _on_viewport_size_changed() -> void:
	_apply_aim_if_dirty()


func _make_camera() -> void:
	camera = Camera3D.new()
	camera.name = "DioramaCamera"
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = WIDTH_M
	camera.near = NEAR_M
	camera.far = FAR_M
	add_child(camera)
	camera.current = true


func set_band_center_offset_px(offset_px: float) -> void:
	if is_equal_approx(band_center_offset_px, offset_px):
		return
	band_center_offset_px = offset_px
	_apply_aim_if_dirty()


func add_trauma(amount: float) -> void:
	if GameManager != null and GameManager.is_reduced_motion():
		return
	_trauma = clampf(_trauma + amount, 0.0, 1.0)
	if _trauma > 0.0:
		set_process(true)


func trigger_micro_shake(intensity: float = 0.55) -> void:
	add_trauma(intensity)


func get_screen_right_dir() -> Vector3:
	return Vector3(-1.0, 0.0, 1.0).normalized()


func _process(delta: float) -> void:
	var shake_vec: Vector3 = Vector3.ZERO
	if _trauma > 0.0:
		var real_dt: float = delta / maxf(Engine.time_scale, 0.0001)
		_trauma = maxf(_trauma - _decay_rate * real_dt, 0.0)
		var shake_amp: float = _trauma * _trauma * _max_shake_m
		_shake_time += real_dt * 38.0
		var right_v: Vector3 = get_screen_right_dir()
		var up_v: Vector3 = Vector3.UP
		shake_vec = right_v * (shake_amp * sin(_shake_time * 1.9)) + up_v * (shake_amp * 0.7 * sin(_shake_time * 2.7))
		if _trauma <= 0.0:
			shake_vec = Vector3.ZERO

	_apply_aim_if_dirty(shake_vec)
	if _trauma <= 0.0:
		set_process(false)


func _apply_aim_if_dirty(shake_vec: Vector3 = Vector3.ZERO) -> void:
	if camera == null:
		return
	var vp_size: Vector2 = get_viewport().get_visible_rect().size if get_viewport() != null else Vector2(540.0, 960.0)
	if vp_size.x <= 1.0:
		vp_size = Vector2(540.0, 960.0)

	if _last_applied_focus.is_equal_approx(base_focus) \
			and is_equal_approx(_last_applied_offset_px, band_center_offset_px) \
			and _last_viewport_size.is_equal_approx(vp_size) \
			and _last_shake_vec.is_equal_approx(shake_vec):
		return

	_last_applied_focus = base_focus
	_last_applied_offset_px = band_center_offset_px
	_last_viewport_size = vp_size
	_last_shake_vec = shake_vec

	var yaw: float = deg_to_rad(YAW_DEG)
	var pitch: float = deg_to_rad(PITCH_DEG)
	var offset_dir: Vector3 = Vector3(-sin(yaw) * cos(pitch), sin(pitch), -cos(yaw) * cos(pitch))
	var view_dir: Vector3 = -offset_dir.normalized()
	var cam_right: Vector3 = view_dir.cross(Vector3.UP).normalized()
	var cam_up: Vector3 = cam_right.cross(view_dir).normalized()

	# Konversi pergeseran HUD piksel -> meter di sepanjang sumbu Y lokal kamera (VISUAL_STYLE_GUIDE §2.4).
	var px_to_m: float = WIDTH_M / vp_size.x
	var effective_focus: Vector3 = base_focus + cam_up * (band_center_offset_px * px_to_m) + shake_vec

	var cam_pos: Vector3 = effective_focus + offset_dir * DISTANCE_M
	camera.look_at_from_position(cam_pos, effective_focus, Vector3.UP)
