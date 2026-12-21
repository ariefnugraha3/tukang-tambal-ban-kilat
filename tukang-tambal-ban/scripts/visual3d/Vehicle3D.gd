class_name Vehicle3D
extends Node3D

## Representasi kendaraan 3D low-poly prosedural (V01-V07) untuk Object Pooling.
## - Mengikuti VISUAL_STYLE_GUIDE.md §4 (montok, bulat empuk, 500..2.000 segitiga per objek).
## - V01-V03 dilengkapi pengendara chibi low-poly agar hidup dan siluetnya langsung terbaca.
## - V04-V07 memiliki kabin solid dengan panel kaca inset, spion, grille, lampu depan & belakang.

const WHEEL_RADIUS_BY_TYPE: Dictionary = {
	"V01": 0.19,
	"V02": 0.175,
	"V03": 0.175,
	"V04": 0.17,
	"V05": 0.17,
	"V06": 0.21,
	"V07": 0.17,
}

var vehicle_id: String = "V02"
var slot_index: int = -1
var config: Dictionary = {}

var patience_max: float = 15.0
var patience_remaining: float = 15.0
var is_active_in_queue: bool = false
var is_departing: bool = false
var has_started_service: bool = false
var is_working_stage: int = 1
var stage2_perfect: bool = false
var last_projected_pos: Vector2 = Vector2(-9999.0, -9999.0)

var _body_pivot: Node3D = null
var _body_mesh: MeshInstance3D = null
var _glass_mesh: MeshInstance3D = null
var _shadow_mesh: MeshInstance3D = null
var _wheels_mm_inst: MultiMeshInstance3D = null
var _wheels_mm: MultiMesh = null
var _special_rig: SpecialVehicle3D = null
var _is_special_vehicle: bool = false
var _wheel_positions: Array[Vector3] = []
var _wheel_spin_rad: float = 0.0
var _wheel_radius: float = 0.175
var _body_bob_active: bool = false
var _idle_bob_t: float = 0.0
var _label_anchor: Node3D = null

var _move_tween: Tween = null
var _bounce_tween: Tween = null
var _prev_world_pos: Vector3 = Vector3.ZERO


static func prewarm_vehicle_type(vid: String) -> void:
	if GameManager.is_special_vehicle(vid):
		SpecialVehicle3D.prewarm_all()
		return
	_build_body_mesh(vid)
	_build_glass_mesh(vid)
	var wheel_r: float = float(WHEEL_RADIUS_BY_TYPE.get(vid, 0.16))
	var thick: float = _wheel_thickness_for_type(vid)
	_build_wheel_mesh(vid, wheel_r, thick)
	var shadow_r: float = 0.74
	match vid:
		"V01", "V02", "V03":
			shadow_r = 0.48
		"V06":
			shadow_r = 0.88
	MeshFactory.get_shadow_disc(24, shadow_r, 0.42)


static func _wheel_thickness_for_type(vid: String) -> float:
	match vid:
		"V01":
			return 0.045
		"V02", "V03":
			return 0.092
		"V06":
			return 0.12
		_:
			return 0.10


func _ready() -> void:
	_ensure_structure()
	visible = false
	set_process(false)


func _ensure_structure() -> void:
	if _body_pivot != null:
		return

	_shadow_mesh = MeshInstance3D.new()
	_shadow_mesh.name = "ShadowBlob"
	_shadow_mesh.material_override = Palette.mat_unshaded_alpha()
	_shadow_mesh.position = Vector3(0.0, 0.006, 0.0)
	add_child(_shadow_mesh)

	_body_pivot = Node3D.new()
	_body_pivot.name = "BodyPivot"
	add_child(_body_pivot)

	_body_mesh = MeshInstance3D.new()
	_body_mesh.name = "BodyMesh"
	_body_mesh.material_override = Palette.mat_matte()
	_body_pivot.add_child(_body_mesh)

	_glass_mesh = MeshInstance3D.new()
	_glass_mesh.name = "GlassMesh"
	_glass_mesh.material_override = Palette.mat_unshaded_alpha()
	_body_pivot.add_child(_glass_mesh)

	_wheels_mm = MultiMesh.new()
	_wheels_mm.transform_format = MultiMesh.TRANSFORM_3D
	_wheels_mm_inst = MultiMeshInstance3D.new()
	_wheels_mm_inst.name = "WheelsMultiMesh"
	_wheels_mm_inst.multimesh = _wheels_mm
	_wheels_mm_inst.material_override = Palette.mat_matte()
	_body_pivot.add_child(_wheels_mm_inst)

	_special_rig = SpecialVehicle3D.new()
	_special_rig.name = "SpecialVisualRig"
	_special_rig.visible = false
	_body_pivot.add_child(_special_rig)

	_label_anchor = Node3D.new()
	_label_anchor.name = "LabelAnchor"
	_label_anchor.position = Vector3(0.0, 1.0, 0.0)
	_body_pivot.add_child(_label_anchor)


func activate_from_pool(cfg: Dictionary, spawn_pos: Vector3, facing_dir: Vector3) -> void:
	_ensure_structure()
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()

	config = cfg
	vehicle_id = str(cfg["id"])
	_wheel_radius = float(WHEEL_RADIUS_BY_TYPE.get(vehicle_id, 0.16))
	_wheel_spin_rad = 0.0
	_idle_bob_t = 0.0
	_body_bob_active = false
	patience_max = float(cfg["base_patience"])
	patience_remaining = patience_max
	is_active_in_queue = true
	is_departing = false
	has_started_service = false
	is_working_stage = 2 if vehicle_id == "V01" else 1
	stage2_perfect = false
	last_projected_pos = Vector2(-9999.0, -9999.0)

	_apply_vehicle_meshes(vehicle_id)

	position = spawn_pos
	_prev_world_pos = spawn_pos
	rotation.y = atan2(facing_dir.x, facing_dir.z)
	_body_pivot.scale = Vector3.ONE
	_body_pivot.position = Vector3.ZERO
	_body_pivot.rotation = Vector3.ZERO
	visible = true
	set_process(true)


func deactivate_to_pool() -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	is_active_in_queue = false
	is_departing = false
	has_started_service = false
	slot_index = -1
	if _special_rig != null:
		_special_rig.deactivate()
	visible = false
	set_process(false)


func move_to_world_pos(target_pos: Vector3, duration: float = 0.45, on_done: Callable = Callable()) -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	_move_tween = create_tween()
	_move_tween.tween_property(self, "position", target_pos, duration) \
		.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	if on_done.is_valid():
		_move_tween.tween_callback(on_done)


func play_squash_pop(intensity: float = 1.0) -> void:
	if GameManager != null and GameManager.is_reduced_motion():
		return
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	_body_pivot.scale = Vector3(1.0 + 0.18 * intensity, 1.0 - 0.18 * intensity, 1.0 + 0.14 * intensity)
	_bounce_tween = create_tween()
	_bounce_tween.tween_property(_body_pivot, "scale", Vector3.ONE, 0.24) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func play_angry_shake() -> void:
	if GameManager != null and GameManager.is_reduced_motion():
		return
	if _bounce_tween != null and _bounce_tween.is_valid():
		_bounce_tween.kill()
	_bounce_tween = create_tween()
	_bounce_tween.tween_property(_body_pivot, "rotation:z", 0.08, 0.06)
	_bounce_tween.tween_property(_body_pivot, "rotation:z", -0.08, 0.06)
	_bounce_tween.tween_property(_body_pivot, "rotation:z", 0.05, 0.05)
	_bounce_tween.tween_property(_body_pivot, "rotation:z", 0.0, 0.05)


func get_label_world_pos() -> Vector3:
	if _label_anchor != null:
		return _label_anchor.global_position
	return global_position + Vector3(0.0, 1.0, 0.0)


func get_patience_ratio() -> float:
	if patience_max <= 0.0:
		return 0.0
	return clampf(patience_remaining / patience_max, 0.0, 1.0)


func _process(delta: float) -> void:
	if not visible:
		return
	var moved_sq: float = position.distance_squared_to(_prev_world_pos)
	if _is_special_vehicle:
		if _special_rig != null:
			_special_rig.is_moving_queue = (moved_sq > 0.00000025)
		if moved_sq > 0.00000025:
			_prev_world_pos = position
		return
	if moved_sq > 0.00000025 and _wheel_radius > 0.01:
		var moved_dist: float = sqrt(moved_sq)
		_prev_world_pos = position
		_wheel_spin_rad = wrapf(_wheel_spin_rad + moved_dist / _wheel_radius, 0.0, TAU)
		_sync_wheel_transforms()
	elif is_active_in_queue and not is_departing and slot_index == 0 and not (GameManager != null and GameManager.is_reduced_motion()):
		_idle_bob_t += delta * 18.0
		_body_pivot.position.y = sin(_idle_bob_t) * 0.007
		_body_bob_active = true
	elif _body_bob_active:
		_body_pivot.position.y = 0.0
		_body_bob_active = false


func set_water_leak_visible(show: bool) -> void:
	if _special_rig != null:
		_special_rig.set_water_leak_visible(show)


func _apply_vehicle_meshes(vid: String) -> void:
	_is_special_vehicle = GameManager.is_special_vehicle(vid)
	if _is_special_vehicle:
		_body_mesh.visible = false
		_glass_mesh.visible = false
		_wheels_mm_inst.visible = false
		_special_rig.setup_embedded(vid)

		var sp_shadow_r: float = 0.72
		match vid:
			"V10":
				sp_shadow_r = 0.44
			"V09":
				sp_shadow_r = 0.64
			"V11":
				sp_shadow_r = 0.68
			"V08":
				sp_shadow_r = 0.74
			"V13", "V14":
				sp_shadow_r = 0.78
			"V15":
				sp_shadow_r = 0.64
			"V16":
				sp_shadow_r = 0.56
			"V17":
				sp_shadow_r = 0.68
		_shadow_mesh.visible = (vid != "V12")
		if _shadow_mesh.visible:
			_shadow_mesh.mesh = MeshFactory.get_shadow_disc(24, sp_shadow_r, 0.36)

		var sp_label_h: float = 1.10
		match vid:
			"V08":
				sp_label_h = 1.04
			"V09":
				sp_label_h = 1.38
			"V10":
				sp_label_h = 1.24
			"V11":
				sp_label_h = 0.96
			"V12":
				# Tepat di bawah lambung kapal (atas tepi atap tenda) agar tak terpotong HUD atas!
				sp_label_h = -0.36
			"V13":
				sp_label_h = 1.18
			"V14":
				sp_label_h = 1.24
			"V15":
				sp_label_h = 1.32
			"V16":
				sp_label_h = 1.05
			"V17":
				sp_label_h = 1.38
		_label_anchor.position = Vector3(0.0, sp_label_h, 0.0)
		return

	_special_rig.deactivate()
	_body_mesh.visible = true
	_wheels_mm_inst.visible = true
	_shadow_mesh.visible = true

	_body_mesh.mesh = _build_body_mesh(vid)
	var g_mesh: ArrayMesh = _build_glass_mesh(vid)
	_glass_mesh.mesh = g_mesh
	_glass_mesh.visible = g_mesh != null

	var shadow_r: float = 0.54
	match vid:
		"V01", "V02", "V03":
			shadow_r = 0.48
		"V06":
			shadow_r = 0.88
		_:
			shadow_r = 0.74
	_shadow_mesh.mesh = MeshFactory.get_shadow_disc(24, shadow_r, 0.42)

	var label_h: float = 0.96
	match vid:
		"V01":
			label_h = 0.98
		"V02", "V03":
			label_h = 1.06
		"V04", "V07":
			label_h = 0.94
		"V05":
			label_h = 1.06
		"V06":
			label_h = 1.16
	_label_anchor.position = Vector3(0.0, label_h, 0.0)

	_rebuild_wheels_for_type(vid)


func _rebuild_wheels_for_type(vid: String) -> void:
	var positions: Array[Vector3] = []
	var wheel_r: float = float(WHEEL_RADIUS_BY_TYPE.get(vid, 0.16))
	var thick: float = _wheel_thickness_for_type(vid)
	match vid:
		"V01":
			positions = [Vector3(0.0, wheel_r, 0.33), Vector3(0.0, wheel_r, -0.33)]
		"V02", "V03":
			positions = [Vector3(0.0, wheel_r, 0.39), Vector3(0.0, wheel_r, -0.35)]
		"V04", "V07":
			positions = [
				Vector3(-0.31, wheel_r, 0.39), Vector3(0.31, wheel_r, 0.39),
				Vector3(-0.31, wheel_r, -0.39), Vector3(0.31, wheel_r, -0.39),
			]
		"V05":
			positions = [
				Vector3(-0.31, wheel_r, 0.41), Vector3(0.31, wheel_r, 0.41),
				Vector3(-0.31, wheel_r, -0.41), Vector3(0.31, wheel_r, -0.41),
			]
		"V06":
			positions = [
				Vector3(-0.35, wheel_r, 0.50), Vector3(0.35, wheel_r, 0.50),
				Vector3(-0.35, wheel_r, -0.46), Vector3(0.35, wheel_r, -0.46),
			]

	_wheel_positions = positions
	_wheel_spin_rad = 0.0
	var wheel_mesh: ArrayMesh = _build_wheel_mesh(vid, wheel_r, thick)
	_wheels_mm.mesh = wheel_mesh
	if _wheels_mm.instance_count != positions.size():
		_wheels_mm.instance_count = positions.size()
	_sync_wheel_transforms()


func _sync_wheel_transforms() -> void:
	if _wheels_mm == null:
		return
	var rot_basis := Basis(Vector3.RIGHT, _wheel_spin_rad)
	for i: int in _wheel_positions.size():
		_wheels_mm.set_instance_transform(i, Transform3D(rot_basis, _wheel_positions[i]))


static func _build_wheel_mesh(vid: String, radius: float, thick: float) -> ArrayMesh:
	var key: String = "wheel_v2_%s" % vid
	return MeshFactory.get_or_build(key, func(b: MeshFactory.MeshBuilder) -> void:
		var rot_z := Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3.ZERO)
		if vid == "V02" or vid == "V03":
			# Ban motor matic montok yang benar-benar menapak aspal (outer_r = radius)
			b.add_torus(rot_z, radius * 0.52, radius, Palette.RUBBER_DARK)
			var moto_rim_col: Color = Palette.CHROME_WARM if vid == "V02" else Color("605A55")
			b.add_cylinder(rot_z, radius * 0.58, radius * 0.58, thick * 0.72, moto_rim_col, 10)
			b.add_cylinder(rot_z, radius * 0.25, radius * 0.25, thick * 0.96, Palette.STEEL_GRAY, 8)
			return
		var tire_r: float = radius * 0.72
		var tube_r: float = radius * 0.28
		b.add_torus(rot_z, maxf(0.02, tire_r - tube_r * 0.4), tire_r + tube_r * 0.4, Palette.RUBBER_DARK)
		var rim_col: Color = Palette.ACCENT_GOLD if vid == "V07" else Palette.CHROME_WARM
		b.add_cylinder(rot_z, radius * 0.54, radius * 0.54, thick * 0.84, rim_col, 10)
		b.add_cylinder(rot_z, radius * 0.22, radius * 0.22, thick * 1.06, Palette.CARAMEL, 10)
	)


static func _make_segment_xform(p_start: Vector3, p_end: Vector3) -> Dictionary:
	var diff: Vector3 = p_end - p_start
	var length: float = diff.length()
	if length < 0.0001:
		return {"xform": Transform3D(Basis.IDENTITY, p_start), "len": 0.01}
	var y_axis: Vector3 = diff / length
	var ref_v: Vector3 = Vector3.RIGHT if absf(y_axis.dot(Vector3.RIGHT)) < 0.92 else Vector3.FORWARD
	var z_axis: Vector3 = ref_v.cross(y_axis).normalized()
	var x_axis: Vector3 = y_axis.cross(z_axis).normalized()
	return {
		"xform": Transform3D(Basis(x_axis, y_axis, z_axis), (p_start + p_end) * 0.5),
		"len": length,
	}


static func _add_seated_chibi_rider(
	b: MeshFactory.MeshBuilder,
	seat_pos: Vector3,
	shirt_col: Color,
	helmet_col: Color,
	has_cap_brim: bool,
	pants_col: Color = Palette.DENIM_BLUE,
	shoe_col: Color = Palette.RUBBER_DARK,
	grip_target: Vector3 = Vector3(0.155, 0.605, 0.165),
	foot_target: Vector3 = Vector3(0.088, 0.238, 0.055),
	is_ojol: bool = false
) -> void:
	# Pengendara chibi lengkap dengan celana, kaki menapak dek, & tangan memegang setang (+Z = depan)
	# 1. Pinggul, paha, betis, & sepatu menapak di dek kaki (atau pedal)
	for side_s: float in [-1.0, 1.0]:
		var hip_p: Vector3 = seat_pos + Vector3(side_s * 0.068, 0.00, 0.01)
		var knee_p: Vector3 = Vector3(side_s * foot_target.x, seat_pos.y - 0.065, foot_target.z + 0.025)
		var ankle_p: Vector3 = Vector3(side_s * foot_target.x, foot_target.y + 0.025, foot_target.z)
		var thigh_seg: Dictionary = _make_segment_xform(hip_p, knee_p)
		b.add_cylinder(thigh_seg["xform"] as Transform3D, 0.044, 0.048, float(thigh_seg["len"]) + 0.02, pants_col, 6)
		var shin_seg: Dictionary = _make_segment_xform(knee_p, ankle_p)
		b.add_cylinder(shin_seg["xform"] as Transform3D, 0.038, 0.042, float(shin_seg["len"]) + 0.01, pants_col, 6)
		b.add_box(Transform3D(Basis.IDENTITY, knee_p), Vector3(0.072, 0.072, 0.072), pants_col)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * foot_target.x, foot_target.y, foot_target.z + 0.022)), Vector3(0.070, 0.048, 0.115), shoe_col)

	# 2. Badan condong santai ke depan (jaket/baju)
	var torso_xform := Transform3D(Basis(Vector3.RIGHT, 0.18), seat_pos + Vector3(0.0, 0.125, 0.02))
	b.add_rounded_slab(torso_xform, Vector3(0.20, 0.22, 0.15), 0.045, shirt_col)
	if is_ojol:
		# Aksen bahu & dada gelap khas jaket ojol Indonesia
		b.add_box(Transform3D(Basis(Vector3.RIGHT, 0.18), seat_pos + Vector3(0.0, 0.165, 0.028)), Vector3(0.208, 0.085, 0.154), Palette.RUBBER_DARK)
		b.add_box(Transform3D(Basis(Vector3.RIGHT, 0.18), seat_pos + Vector3(0.0, 0.115, 0.098)), Vector3(0.045, 0.14, 0.012), Palette.ACCENT_GOLD)

	# 3. Lengan & telapak tangan tersambung akurat dari bahu ke handgrip setang
	for side_s: float in [-1.0, 1.0]:
		var shoulder_p: Vector3 = seat_pos + Vector3(side_s * 0.108, 0.190, 0.042)
		var hand_p := Vector3(side_s * grip_target.x, grip_target.y, grip_target.z)
		var arm_seg: Dictionary = _make_segment_xform(shoulder_p, hand_p)
		b.add_cylinder(arm_seg["xform"] as Transform3D, 0.032, 0.036, float(arm_seg["len"]), shirt_col, 6)
		b.add_box(Transform3D(Basis.IDENTITY, hand_p), Vector3(0.052, 0.048, 0.052), Palette.SKIN_WARM)

	# 4. Kepala & helm half-face empuk menghadap +Z
	var head_p: Vector3 = seat_pos + Vector3(0.0, 0.325, 0.050)
	b.add_sphere(Transform3D(Basis.IDENTITY, head_p), Vector3(0.132, 0.126, 0.132), Palette.SKIN_WARM)
	b.add_sphere(Transform3D(Basis.IDENTITY, head_p + Vector3(0.0, 0.032, -0.014)), Vector3(0.146, 0.122, 0.146), helmet_col)
	# Lis karet helm & kaca visor depan yang memeluk dahi helm rapi
	b.add_box(Transform3D(Basis(Vector3.RIGHT, -0.14), head_p + Vector3(0.0, 0.042, 0.104)), Vector3(0.162, 0.042, 0.036), Palette.DARK_BROWN)
	if has_cap_brim:
		var brim_col: Color = Palette.ACCENT_GOLD if is_ojol else Palette.CARAMEL
		b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(0.0, 0.068, 0.108)), Vector3(0.164, 0.022, 0.080), brim_col)
	if is_ojol:
		b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(0.0, 0.138, -0.01)), Vector3(0.048, 0.032, 0.21), Palette.RUBBER_DARK)
	# Mata manik + kilau putih & pipi merona
	b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(-0.046, -0.014, 0.122)), Vector3(0.026, 0.032, 0.016), Palette.DARK_BROWN)
	b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(0.046, -0.014, 0.122)), Vector3(0.026, 0.032, 0.016), Palette.DARK_BROWN)
	b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(-0.040, -0.004, 0.132)), Vector3(0.009, 0.011, 0.008), Palette.FLOUR_WHITE)
	b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(0.052, -0.004, 0.132)), Vector3(0.009, 0.011, 0.008), Palette.FLOUR_WHITE)
	b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(-0.075, -0.034, 0.112)), Vector3(0.036, 0.022, 0.014), Palette.CHEEK)
	b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(0.075, -0.034, 0.112)), Vector3(0.036, 0.022, 0.014), Palette.CHEEK)


static func _add_scooter_chassis(
	b: MeshFactory.MeshBuilder,
	body_col: Color,
	inner_col: Color,
	stripe_col: Color,
	seat_col: Color,
	shock_col: Color,
	is_sporty_ojol: bool
) -> void:
	# Rangka & bodi skuter matic proporsional: roda depan (+0.39) & belakang (-0.35) terekspos jelas,
	# dek pijakan rendah di tengah, tameng depan & batok kepala menyatu, spion kembar, & knalpot di sisi kanan (-X menghadap kamera)!

	# 1. Garpu teleskopik depan (shock depan) miring -21 deg + as roda depan
	for side_s: float in [-1.0, 1.0]:
		var fork_seg: Dictionary = _make_segment_xform(
			Vector3(side_s * 0.068, 0.175, 0.39),
			Vector3(side_s * 0.068, 0.450, 0.275)
		)
		b.add_cylinder(fork_seg["xform"] as Transform3D, 0.021, 0.024, float(fork_seg["len"]), Palette.STEEL_GRAY, 6)
	b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.175, 0.39)), 0.016, 0.016, 0.155, Palette.CHROME_WARM, 6)

	# 2. Spakbor depan melengkung rapi di atas ban depan (ban depan 100% terlihat!)
	b.add_rounded_slab(Transform3D(Basis(Vector3.RIGHT, 0.14), Vector3(0.0, 0.365, 0.382)), Vector3(0.132, 0.044, 0.20), 0.018, body_col)
	b.add_box(Transform3D(Basis(Vector3.RIGHT, 0.66), Vector3(0.0, 0.326, 0.486)), Vector3(0.124, 0.034, 0.112), body_col)

	# 3. Tameng depan (leg shield) miring aerodinamis + dasi + pelat nomor + lampu sein
	var rake := Basis(Vector3.RIGHT, -0.30)
	b.add_rounded_slab(Transform3D(rake, Vector3(0.0, 0.415, 0.248)), Vector3(0.24, 0.30, 0.128), 0.042, body_col)
	b.add_box(Transform3D(rake, Vector3(0.0, 0.255, 0.242)), Vector3(0.220, 0.125, 0.092), inner_col)
	b.add_box(Transform3D(rake, Vector3(0.0, 0.395, 0.200)), Vector3(0.205, 0.27, 0.042), inner_col)
	b.add_box(Transform3D(rake, Vector3(0.0, 0.425, 0.312)), Vector3(0.095, 0.135, 0.022), stripe_col)
	# Pelat nomor depan hitam-putih
	b.add_box(Transform3D(rake, Vector3(0.0, 0.345, 0.335)), Vector3(0.115, 0.046, 0.014), Palette.RUBBER_DARK)
	b.add_box(Transform3D(rake, Vector3(0.0, 0.345, 0.343)), Vector3(0.085, 0.014, 0.006), Palette.FLOUR_WHITE)
	# Lampu sein depan kiri-kanan
	for side_s: float in [-1.0, 1.0]:
		b.add_box(Transform3D(rake, Vector3(side_s * 0.092, 0.455, 0.300)), Vector3(0.042, 0.032, 0.022), Palette.ACCENT_GOLD)

	# 4. Leher setang, batok kepala, lampu depan, setang + handgrip, & spion kembar
	b.add_cylinder(Transform3D(rake, Vector3(0.0, 0.562, 0.195)), 0.036, 0.042, 0.095, inner_col, 6)
	b.add_rounded_slab(Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3(0.0, 0.605, 0.185)), Vector3(0.22, 0.094, 0.13), 0.036, body_col)
	if is_sporty_ojol:
		# Lampu depan ganda sporty di tameng + visor kaca gelap di batok kepala
		b.add_box(Transform3D(rake, Vector3(0.0, 0.455, 0.315)), Vector3(0.145, 0.056, 0.022), Palette.RUBBER_DARK)
		b.add_box(Transform3D(rake, Vector3(-0.038, 0.455, 0.326)), Vector3(0.055, 0.038, 0.014), Palette.BUTTER)
		b.add_box(Transform3D(rake, Vector3(0.038, 0.455, 0.326)), Vector3(0.055, 0.038, 0.014), Palette.BUTTER)
		b.add_box(Transform3D(Basis(Vector3.RIGHT, -0.46), Vector3(0.0, 0.665, 0.215)), Vector3(0.155, 0.088, 0.020), Palette.RUBBER_DARK)
	else:
		# Lampu depan bulat retro berbingkai krom di batok kepala (gaya Scoopy/Vespa!)
		var hl_rot := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.605, 0.252))
		b.add_cylinder(hl_rot, 0.056, 0.056, 0.032, Palette.CHROME_WARM, 8)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.605, 0.266)), 0.044, 0.044, 0.018, Palette.BUTTER, 8)
		# Topi speedometer krom mungil
		b.add_box(Transform3D(Basis(Vector3.RIGHT, -0.14), Vector3(0.0, 0.654, 0.185)), Vector3(0.14, 0.020, 0.09), Palette.FLOUR_WHITE)

	# Handgrip setang kiri & kanan + tuas rem
	for side_s: float in [-1.0, 1.0]:
		var grip_basis := Basis(Vector3.UP, side_s * -0.16) * Basis(Vector3.FORWARD, PI * 0.5)
		b.add_cylinder(Transform3D(grip_basis, Vector3(side_s * 0.155, 0.605, 0.165)), 0.021, 0.021, 0.125, Palette.RUBBER_DARK, 6)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.158, 0.594, 0.198)), Vector3(0.078, 0.012, 0.016), Palette.CHROME_WARM)
		# Spion kembar kiri-kanan (langsung terbaca sebagai sepeda motor!)
		var mir_seg: Dictionary = _make_segment_xform(
			Vector3(side_s * 0.092, 0.648, 0.185),
			Vector3(side_s * 0.148, 0.728, 0.182)
		)
		b.add_cylinder(mir_seg["xform"] as Transform3D, 0.008, 0.009, float(mir_seg["len"]), Palette.STEEL_GRAY, 6)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.162, 0.736, 0.178)), Vector3(0.068, 0.042, 0.024), Palette.RUBBER_DARK)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.162, 0.736, 0.165)), Vector3(0.054, 0.030, 0.008), Palette.CHROME_WARM)

	# 5. Dek pijakan kaki rendah (step-through) tepat DI ANTARA roda depan & belakang!
	b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.178, 0.055)), Vector3(0.245, 0.062, 0.36), 0.020, body_col)
	b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.145, 0.055)), Vector3(0.21, 0.020, 0.32), Palette.RUBBER_DARK)
	b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.211, 0.060)), Vector3(0.215, 0.014, 0.30), Palette.RUBBER_DARK)

	# 6. Bodi belakang melengkung terangkat di atas ban belakang + ruang mesin/CVT
	b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.195, -0.21)), Vector3(0.155, 0.105, 0.25), Palette.RUBBER_HIGHLIGHT)
	b.add_box(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0.0, 0.322, -0.125)), Vector3(0.220, 0.225, 0.126), inner_col)
	var rear_tilt := Basis(Vector3.RIGHT, 0.13)
	b.add_rounded_slab(Transform3D(rear_tilt, Vector3(0.0, 0.398, -0.275)), Vector3(0.245, 0.162, 0.42), 0.054, body_col)
	# Lis garis samping kiri & kanan pada bodi belakang
	for side_s: float in [-1.0, 1.0]:
		b.add_box(Transform3D(rear_tilt, Vector3(side_s * 0.124, 0.408, -0.275)), Vector3(0.012, 0.032, 0.31), stripe_col)

	# 7. Jok motor empuk berkontur
	b.add_rounded_slab(Transform3D(Basis(Vector3.RIGHT, 0.07), Vector3(0.0, 0.495, -0.225)), Vector3(0.21, 0.074, 0.39), 0.030, seat_col)

	# 8. Knalpot + tameng krom sejajar & per shock belakang di sisi kanan motor (-X menghadap kamera!)
	var muff_seg: Dictionary = _make_segment_xform(
		Vector3(-0.135, 0.175, -0.18),
		Vector3(-0.150, 0.268, -0.44)
	)
	b.add_cylinder(muff_seg["xform"] as Transform3D, 0.042, 0.030, float(muff_seg["len"]), Palette.RUBBER_DARK, 6)
	b.add_box(Transform3D(Basis(Vector3.RIGHT, 0.34), Vector3(-0.182, 0.222, -0.31)), Vector3(0.014, 0.046, 0.185), Palette.CHROME_WARM)
	b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5 + 0.34), Vector3(-0.152, 0.272, -0.452)), 0.022, 0.026, 0.036, Palette.CHROME_WARM, 6)
	var shock_seg: Dictionary = _make_segment_xform(
		Vector3(-0.105, 0.195, -0.345),
		Vector3(-0.105, 0.345, -0.285)
	)
	b.add_cylinder(shock_seg["xform"] as Transform3D, 0.021, 0.021, float(shock_seg["len"]), shock_col, 6)

	# 9. Lampu belakang merah, lampu sein belakang, & spakbor belakang miring ke belakang
	b.add_box(Transform3D(rear_tilt, Vector3(0.0, 0.425, -0.482)), Vector3(0.13, 0.052, 0.028), Palette.TENT_BAJA_RED)
	for side_s: float in [-1.0, 1.0]:
		b.add_box(Transform3D(rear_tilt, Vector3(side_s * 0.082, 0.425, -0.476)), Vector3(0.030, 0.034, 0.022), Palette.ACCENT_GOLD)
	b.add_box(Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0.0, 0.312, -0.495)), Vector3(0.108, 0.155, 0.022), Palette.RUBBER_DARK)
	b.add_box(Transform3D(Basis(Vector3.RIGHT, 0.42), Vector3(0.0, 0.320, -0.508)), Vector3(0.076, 0.038, 0.008), Palette.FLOUR_WHITE)


static func _build_body_mesh(vid: String) -> ArrayMesh:
	var key: String = "vehicle_body_%s" % vid
	return MeshFactory.get_or_build(key, func(b: MeshFactory.MeshBuilder) -> void:
		match vid:
			"V01":
				# Sepeda Onthel klasik + boncengan belakang + spakbor + pengendara chibi bertopi
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.0, 0.36, -0.10)), 0.024, 0.024, 0.42, Palette.DARK_BROWN, 8)
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.42, 0.06)), 0.024, 0.024, 0.44, Palette.DARK_BROWN, 8)
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, -0.30), Vector3(0.0, 0.40, 0.24)), 0.024, 0.024, 0.42, Palette.DARK_BROWN, 8)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.58, 0.23)), 0.018, 0.018, 0.36, Palette.CHROME_WARM, 8)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.40, -0.34)), Vector3(0.11, 0.025, 0.22), Palette.CHROME_WARM)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.39, 0.33)), Vector3(0.08, 0.025, 0.16), Palette.DARK_BROWN)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.49, -0.11)), Vector3(0.15, 0.06, 0.20), 0.025, Palette.CARAMEL)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.34)), Vector3(0.20, 0.14, 0.15), 0.025, Palette.PINE)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.49, 0.43)), Vector3(0.05, 0.05, 0.05), Palette.ACCENT_GOLD)
				_add_seated_chibi_rider(
					b,
					Vector3(0.0, 0.50, -0.10),
					Palette.CUSTARD,
					Palette.CARAMEL,
					true,
					Palette.DARK_BROWN,
					Palette.RUBBER_DARK,
					Vector3(0.16, 0.58, 0.23),
					Vector3(0.075, 0.23, 0.02),
					false
				)
			"V02":
				# Motor Matic retro-pastel (Scoopy/Vespa chibi): bodi mint-krem, jok kulit karamel, lampu bulat krom, behel belakang, & pengendara berjaket koral
				_add_scooter_chassis(
					b,
					Palette.TENT_RETRO_MINT,
					Palette.FLOUR_WHITE,
					Palette.FLOUR_WHITE,
					Palette.CARAMEL,
					Palette.TENT_BAJA_RED,
					false
				)
				# Behel pegangan belakang krom
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.515, -0.455)), Vector3(0.205, 0.024, 0.026), Palette.CHROME_WARM)
				for side_s: float in [-1.0, 1.0]:
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.095, 0.505, -0.415)), Vector3(0.024, 0.024, 0.095), Palette.CHROME_WARM)
				_add_seated_chibi_rider(
					b,
					Vector3(0.0, 0.525, -0.155),
					Palette.TENT_RETRO_CORAL,
					Palette.FLOUR_WHITE,
					false,
					Palette.DENIM_BLUE,
					Palette.FLOUR_WHITE,
					Vector3(0.155, 0.605, 0.165),
					Vector3(0.085, 0.238, 0.055),
					false
				)
			"V03":
				# Motor Ojol sporty hijau-hitam + box kurir di rak belakang + pengendara berjaket & helm ojol
				_add_scooter_chassis(
					b,
					Palette.OJOL_GREEN,
					Palette.RUBBER_HIGHLIGHT,
					Palette.ACCENT_GOLD,
					Palette.RUBBER_DARK,
					Palette.ACCENT_GOLD,
					true
				)
				# Rak besi & box kurir ojol khas Indonesia duduk rapat di bagian belakang jok
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.515, -0.375)), Vector3(0.24, 0.026, 0.21), Palette.RUBBER_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.620, -0.375)), Vector3(0.27, 0.21, 0.22), 0.034, Palette.OJOL_GREEN)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.722, -0.375)), Vector3(0.278, 0.038, 0.228), Palette.ACCENT_GOLD)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.620, -0.375)), Vector3(0.282, 0.032, 0.15), Palette.FLOUR_WHITE)
				_add_seated_chibi_rider(
					b,
					Vector3(0.0, 0.525, -0.130),
					Palette.OJOL_GREEN,
					Palette.OJOL_GREEN,
					true,
					Palette.RUBBER_DARK,
					Palette.RUBBER_DARK,
					Vector3(0.155, 0.605, 0.165),
					Vector3(0.085, 0.238, 0.060),
					true
				)
			"V04":
				# Mobil Keluarga (MPV empuk mint-krem + spion + handel pintu + pelat nomor + rak koper atap)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.27, 0.0)), Vector3(0.68, 0.26, 1.18), 0.07, Palette.MINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.18, 0.0)), Vector3(0.70, 0.05, 0.56), Palette.RUBBER_HIGHLIGHT)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.49, -0.06)), Vector3(0.60, 0.24, 0.76), 0.06, Palette.FLOUR_WHITE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.64, -0.08)), Vector3(0.38, 0.09, 0.48), 0.03, Palette.CARAMEL)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.61, -0.08)), Vector3(0.46, 0.02, 0.54), Palette.DARK_BROWN)
				# Spion & gagang pintu krom di sisi kiri & kanan
				for side_s: float in [-1.0, 1.0]:
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.36, 0.42, 0.24)), Vector3(0.08, 0.05, 0.05), Palette.MINT)
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.345, 0.31, 0.08)), Vector3(0.02, 0.022, 0.08), Palette.CHROME_WARM)
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.345, 0.31, -0.18)), Vector3(0.02, 0.022, 0.08), Palette.CHROME_WARM)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.17, 0.59)), Vector3(0.64, 0.08, 0.07), 0.02, Palette.CHROME_WARM)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.17, -0.59)), Vector3(0.64, 0.08, 0.07), 0.02, Palette.CHROME_WARM)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.27, 0.595)), Vector3(0.28, 0.09, 0.03), 0.01, Palette.DARK_BROWN)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.18, 0.625)), Vector3(0.18, 0.05, 0.015), Palette.DARK_BROWN)
				for sx: float in [-0.21, 0.21]:
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 0.29, 0.59)), Vector3(0.06, 0.055, 0.03), Palette.BUTTER)
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 0.29, -0.59)), Vector3(0.055, 0.045, 0.025), Palette.TENT_BAJA_RED)
			"V05":
				# Angkot biru cerah + sabuk kuning + spion + tiang jendela + papan trayek oranye + pelat nomor
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.31, 0.0)), Vector3(0.68, 0.30, 1.22), 0.07, Palette.ANGKOT_BLUE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.24, 0.0)), Vector3(0.70, 0.07, 1.18), 0.02, Palette.BUTTER)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.55, -0.04)), Vector3(0.62, 0.24, 0.94), 0.06, Palette.FLOUR_WHITE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.71, 0.24)), Vector3(0.34, 0.09, 0.14), 0.025, Palette.TENT_PECEL_ORANGE)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.71, 0.312)), Vector3(0.24, 0.04, 0.012), Palette.BUTTER)
				for side_s: float in [-1.0, 1.0]:
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.36, 0.45, 0.42)), Vector3(0.08, 0.06, 0.05), Palette.DARK_BROWN)
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.345, 0.33, 0.16)), Vector3(0.02, 0.024, 0.09), Palette.CHROME_WARM)
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.345, 0.33, -0.22)), Vector3(0.02, 0.024, 0.09), Palette.CHROME_WARM)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.17, 0.61)), Vector3(0.64, 0.08, 0.07), 0.02, Palette.CHROME_WARM)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.18, 0.648)), Vector3(0.18, 0.05, 0.015), Palette.ACCENT_GOLD)
				for sx: float in [-0.21, 0.21]:
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 0.30, 0.61)), Vector3(0.06, 0.055, 0.03), Palette.BUTTER)
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 0.30, -0.61)), Vector3(0.055, 0.045, 0.025), Palette.TENT_BAJA_RED)
			"V06":
				# Truk Engkel: sasis gelap, kabin kuning + spion + knalpot, bak kayu berrusuk + muatan peti & karung!
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.21, 0.0)), Vector3(0.68, 0.10, 1.38), 0.03, Palette.RUBBER_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.46, 0.38)), Vector3(0.70, 0.44, 0.50), 0.07, Palette.TRUK_YELLOW)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.69, 0.52)), Vector3(0.62, 0.05, 0.18), 0.015, Palette.GOLD_CRUST)
				# Bak kayu karamel dengan tiang rusuk & muatan kardus/karung beras!
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, -0.30)), Vector3(0.74, 0.34, 0.80), 0.05, Palette.CARAMEL)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.62, -0.30)), Vector3(0.70, 0.08, 0.76), 0.02, Palette.PINE)
				for rz: float in [-0.58, -0.30, -0.02]:
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.44, rz)), Vector3(0.77, 0.32, 0.04), Palette.DARK_BROWN)
				# Muatan logistik di atas bak truk (peti kayu, kotak koral, & karung terpal krem)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.72, -0.44)), Vector3(0.32, 0.22, 0.32), 0.03, Palette.PINE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.16, 0.70, -0.18)), Vector3(0.28, 0.18, 0.30), 0.03, Palette.TENT_RETRO_CORAL)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.68, -0.12)), Vector3(0.28, 0.16, 0.26), 0.04, Palette.FLOUR_WHITE)
				# Spion truk & handle pintu kabin
				for side_s: float in [-1.0, 1.0]:
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.39, 0.50, 0.52)), Vector3(0.08, 0.12, 0.04), Palette.DARK_BROWN)
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.355, 0.37, 0.34)), Vector3(0.02, 0.026, 0.08), Palette.CHROME_WARM)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.22, 0.65)), Vector3(0.68, 0.09, 0.08), 0.02, Palette.CHROME_WARM)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.35, 0.635)), Vector3(0.36, 0.11, 0.03), 0.01, Palette.DARK_BROWN)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.22, 0.692)), Vector3(0.20, 0.055, 0.015), Palette.ACCENT_GOLD)
				for sx: float in [-0.22, 0.22]:
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 0.35, 0.64)), Vector3(0.06, 0.06, 0.03), Palette.BUTTER)
			"V07":
				# Mobil VIP: sedan mewah gelap hangat + sabuk emas + spion + handel emas + emblem mahkota
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.27, 0.0)), Vector3(0.72, 0.24, 1.28), 0.07, Palette.VIP_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, -0.06)), Vector3(0.58, 0.20, 0.72), 0.06, Palette.VIP_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.31, 0.0)), Vector3(0.74, 0.045, 1.24), 0.015, Palette.ACCENT_GOLD)
				for side_s: float in [-1.0, 1.0]:
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.37, 0.40, 0.20)), Vector3(0.07, 0.045, 0.05), Palette.VIP_DARK)
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.365, 0.33, 0.06)), Vector3(0.02, 0.022, 0.08), Palette.ACCENT_GOLD)
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(side_s * 0.365, 0.33, -0.20)), Vector3(0.02, 0.022, 0.08), Palette.ACCENT_GOLD)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.26, 0.64)), Vector3(0.28, 0.13, 0.04), 0.015, Palette.ACCENT_GOLD)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.41, 0.56)), Vector3(0.04, 0.04, 0.04), Palette.ACCENT_GOLD)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.17, 0.64)), Vector3(0.68, 0.07, 0.07), 0.02, Palette.CHROME_WARM)
				for sx: float in [-0.24, 0.24]:
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 0.29, 0.64)), Vector3(0.06, 0.05, 0.03), Palette.FLOUR_WHITE)
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 0.29, -0.64)), Vector3(0.055, 0.045, 0.025), Palette.TENT_BAJA_RED)
	)


static func _build_glass_mesh(vid: String) -> ArrayMesh:
	if vid in ["V01", "V02", "V03"]:
		return null
	var key: String = "vehicle_glass_v2_%s" % vid
	return MeshFactory.get_or_build(key, func(b: MeshFactory.MeshBuilder) -> void:
		# Panel jendela gelap-berkilau flush dengan kabin + kilau pantulan langit tipis!
		match vid:
			"V04":
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.50, 0.325)), Vector3(0.46, 0.13, 0.02), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.305, 0.50, -0.06)), Vector3(0.02, 0.12, 0.54), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.305, 0.50, -0.06)), Vector3(0.02, 0.12, 0.54), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.316, 0.53, -0.06)), Vector3(0.008, 0.024, 0.46), Palette.GLASS_GLARE)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.316, 0.53, -0.06)), Vector3(0.008, 0.024, 0.46), Palette.GLASS_GLARE)
			"V05":
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.56, 0.435)), Vector3(0.50, 0.14, 0.02), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.315, 0.56, -0.04)), Vector3(0.02, 0.13, 0.70), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.315, 0.56, -0.04)), Vector3(0.02, 0.13, 0.70), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.326, 0.59, -0.04)), Vector3(0.008, 0.026, 0.62), Palette.GLASS_GLARE)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.326, 0.59, -0.04)), Vector3(0.008, 0.026, 0.62), Palette.GLASS_GLARE)
			"V06":
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, 0.635)), Vector3(0.56, 0.16, 0.02), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.355, 0.52, 0.42)), Vector3(0.02, 0.15, 0.28), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.355, 0.52, 0.42)), Vector3(0.02, 0.15, 0.28), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.366, 0.56, 0.42)), Vector3(0.008, 0.028, 0.22), Palette.GLASS_GLARE)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.366, 0.56, 0.42)), Vector3(0.008, 0.028, 0.22), Palette.GLASS_GLARE)
			"V07":
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.48, 0.305)), Vector3(0.46, 0.11, 0.02), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.295, 0.48, -0.06)), Vector3(0.02, 0.10, 0.50), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.295, 0.48, -0.06)), Vector3(0.02, 0.10, 0.50), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.306, 0.51, -0.06)), Vector3(0.008, 0.022, 0.42), Palette.GLASS_GLARE)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.306, 0.51, -0.06)), Vector3(0.008, 0.022, 0.42), Palette.GLASS_GLARE)
	)
