class_name Vehicle3D
extends Node3D

## Representasi kendaraan 3D low-poly prosedural (V01-V07) untuk Object Pooling.
## - Mengikuti VISUAL_STYLE_GUIDE.md §4 (montok, bulat empuk, 500..2.000 segitiga per objek).
## - V01-V03 dilengkapi pengendara chibi low-poly agar hidup dan siluetnya langsung terbaca.
## - V04-V07 memiliki kabin solid dengan panel kaca inset, spion, grille, lampu depan & belakang.

const WHEEL_RADIUS_BY_TYPE: Dictionary = {
	"V01": 0.19,
	"V02": 0.14,
	"V03": 0.14,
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
var is_working_stage: int = 1
var stage2_perfect: bool = false
var last_projected_pos: Vector2 = Vector2(-9999.0, -9999.0)

var _body_pivot: Node3D = null
var _body_mesh: MeshInstance3D = null
var _glass_mesh: MeshInstance3D = null
var _shadow_mesh: MeshInstance3D = null
var _wheel_nodes: Array[Node3D] = []
var _label_anchor: Node3D = null

var _move_tween: Tween = null
var _bounce_tween: Tween = null
var _prev_world_pos: Vector3 = Vector3.ZERO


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
	patience_max = float(cfg["base_patience"])
	patience_remaining = patience_max
	is_active_in_queue = true
	is_departing = false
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
	slot_index = -1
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
	var moved_dist: float = position.distance_to(_prev_world_pos)
	_prev_world_pos = position
	var r: float = float(WHEEL_RADIUS_BY_TYPE.get(vehicle_id, 0.16))
	if moved_dist > 0.0005 and r > 0.01:
		var angle_step: float = moved_dist / r
		for w: Node3D in _wheel_nodes:
			w.rotate_x(angle_step)
	elif is_active_in_queue and not is_departing and slot_index == 0 and not (GameManager != null and GameManager.is_reduced_motion()):
		var idle_t: float = float(Time.get_ticks_msec()) * 0.018
		_body_pivot.position.y = sin(idle_t) * 0.007
	else:
		_body_pivot.position.y = 0.0
	var _unused: float = delta


func _apply_vehicle_meshes(vid: String) -> void:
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
			label_h = 1.00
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
	var thick: float = 0.09
	match vid:
		"V01":
			thick = 0.045
			positions = [Vector3(0.0, wheel_r, 0.33), Vector3(0.0, wheel_r, -0.33)]
		"V02", "V03":
			thick = 0.08
			positions = [Vector3(0.0, wheel_r, 0.31), Vector3(0.0, wheel_r, -0.31)]
		"V04", "V07":
			thick = 0.10
			positions = [
				Vector3(-0.31, wheel_r, 0.39), Vector3(0.31, wheel_r, 0.39),
				Vector3(-0.31, wheel_r, -0.39), Vector3(0.31, wheel_r, -0.39),
			]
		"V05":
			thick = 0.10
			positions = [
				Vector3(-0.31, wheel_r, 0.41), Vector3(0.31, wheel_r, 0.41),
				Vector3(-0.31, wheel_r, -0.41), Vector3(0.31, wheel_r, -0.41),
			]
		"V06":
			thick = 0.12
			positions = [
				Vector3(-0.35, wheel_r, 0.50), Vector3(0.35, wheel_r, 0.50),
				Vector3(-0.35, wheel_r, -0.46), Vector3(0.35, wheel_r, -0.46),
			]

	var wheel_mesh: ArrayMesh = _build_wheel_mesh(vid, wheel_r, thick)
	while _wheel_nodes.size() < positions.size():
		var w_inst := MeshInstance3D.new()
		w_inst.name = "Wheel_%d" % _wheel_nodes.size()
		w_inst.material_override = Palette.mat_matte()
		_body_pivot.add_child(w_inst)
		_wheel_nodes.append(w_inst)

	for i: int in _wheel_nodes.size():
		var wn: MeshInstance3D = _wheel_nodes[i] as MeshInstance3D
		if i < positions.size():
			wn.visible = true
			wn.position = positions[i]
			wn.rotation = Vector3.ZERO
			wn.mesh = wheel_mesh
		else:
			wn.visible = false


static func _build_wheel_mesh(vid: String, radius: float, thick: float) -> ArrayMesh:
	var key: String = "wheel_%s" % vid
	return MeshFactory.get_or_build(key, func(b: MeshFactory.MeshBuilder) -> void:
		var rot_z := Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3.ZERO)
		var tire_r: float = radius * 0.72
		var tube_r: float = radius * 0.28
		b.add_torus(rot_z, maxf(0.02, tire_r - tube_r * 0.4), tire_r + tube_r * 0.4, Palette.RUBBER_DARK)
		var rim_col: Color = Palette.ACCENT_GOLD if vid == "V07" else Palette.CHROME_WARM
		b.add_cylinder(rot_z, radius * 0.54, radius * 0.54, thick * 0.84, rim_col, 10)
		b.add_cylinder(rot_z, radius * 0.22, radius * 0.22, thick * 1.06, Palette.CARAMEL, 10)
	)


static func _add_seated_chibi_rider(
	b: MeshFactory.MeshBuilder,
	seat_pos: Vector3,
	shirt_col: Color,
	helmet_col: Color,
	has_cap_brim: bool
) -> void:
	# Pengendara chibi menghadap +Z (arah maju kendaraan), hemat poligon (< 500 tris)
	b.add_rounded_slab(Transform3D(Basis.IDENTITY, seat_pos + Vector3(0.0, 0.11, 0.0)), Vector3(0.20, 0.22, 0.16), 0.05, shirt_col)
	# Lengan memegang setang di depan
	b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, 0.75), seat_pos + Vector3(-0.11, 0.14, 0.12)), 0.034, 0.036, 0.18, shirt_col, 6)
	b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, 0.75), seat_pos + Vector3(0.11, 0.14, 0.12)), 0.034, 0.036, 0.18, shirt_col, 6)
	# Kepala & helm bulat empuk
	var head_p: Vector3 = seat_pos + Vector3(0.0, 0.32, 0.02)
	b.add_sphere(Transform3D(Basis.IDENTITY, head_p), Vector3(0.135, 0.13, 0.135), Palette.SKIN_WARM)
	b.add_sphere(Transform3D(Basis.IDENTITY, head_p + Vector3(0.0, 0.035, -0.01)), Vector3(0.148, 0.12, 0.148), helmet_col)
	if has_cap_brim:
		b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(0.0, 0.04, 0.12)), Vector3(0.16, 0.025, 0.09), Palette.ACCENT_GOLD)
	# Mata manik & pipi merona menghadap +Z
	b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(-0.048, -0.01, 0.125)), Vector3(0.028, 0.034, 0.018), Palette.DARK_BROWN)
	b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(0.048, -0.01, 0.125)), Vector3(0.028, 0.034, 0.018), Palette.DARK_BROWN)
	b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(-0.078, -0.03, 0.115)), Vector3(0.038, 0.024, 0.016), Palette.CHEEK)
	b.add_box(Transform3D(Basis.IDENTITY, head_p + Vector3(0.078, -0.03, 0.115)), Vector3(0.038, 0.024, 0.016), Palette.CHEEK)


static func _build_body_mesh(vid: String) -> ArrayMesh:
	var key: String = "vehicle_body_%s" % vid
	return MeshFactory.get_or_build(key, func(b: MeshFactory.MeshBuilder) -> void:
		match vid:
			"V01":
				# Sepeda Onthel klasik + pengendara chibi bertopi
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.0, 0.36, -0.10)), 0.024, 0.024, 0.42, Palette.DARK_BROWN, 8)
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.42, 0.06)), 0.024, 0.024, 0.44, Palette.DARK_BROWN, 8)
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, -0.30), Vector3(0.0, 0.40, 0.24)), 0.024, 0.024, 0.42, Palette.DARK_BROWN, 8)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.58, 0.23)), 0.018, 0.018, 0.36, Palette.CHROME_WARM, 8)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.49, -0.11)), Vector3(0.15, 0.06, 0.20), 0.025, Palette.CARAMEL)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, 0.34)), Vector3(0.20, 0.14, 0.15), 0.025, Palette.PINE)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.49, 0.43)), Vector3(0.05, 0.05, 0.05), Palette.ACCENT_GOLD)
				_add_seated_chibi_rider(b, Vector3(0.0, 0.50, -0.10), Palette.CUSTARD, Palette.CARAMEL, true)
			"V02":
				# Motor Matic mint-krem + pengendara berhelm pastel
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.23, 0.0)), Vector3(0.28, 0.15, 0.70), 0.05, Palette.MINT)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.34, -0.14)), Vector3(0.26, 0.14, 0.36), 0.05, Palette.MINT)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.43, -0.12)), Vector3(0.22, 0.07, 0.32), 0.03, Palette.CARAMEL)
				b.add_rounded_slab(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0.0, 0.40, 0.23)), Vector3(0.24, 0.32, 0.16), 0.05, Palette.FLOUR_WHITE)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.58, 0.20)), 0.022, 0.022, 0.40, Palette.RUBBER_DARK, 8)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.50, 0.31)), Vector3(0.06, 0.06, 0.04), Palette.BUTTER)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.38, -0.34)), Vector3(0.05, 0.035, 0.03), Palette.TENT_BAJA_RED)
				_add_seated_chibi_rider(b, Vector3(0.0, 0.45, -0.08), Palette.STRAWBERRY, Palette.FLOUR_WHITE, false)
			"V03":
				# Motor Ojol hijau + box kurir kuning-hijau + pengendara jaket & helm ojol
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.23, 0.0)), Vector3(0.28, 0.15, 0.72), 0.05, Palette.OJOL_GREEN)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.34, -0.12)), Vector3(0.26, 0.14, 0.38), 0.05, Palette.OJOL_GREEN)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.43, -0.05)), Vector3(0.22, 0.07, 0.26), 0.03, Palette.RUBBER_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.56, -0.28)), Vector3(0.28, 0.22, 0.22), 0.04, Palette.OJOL_GREEN)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.65, -0.28)), Vector3(0.29, 0.05, 0.23), 0.02, Palette.ACCENT_GOLD)
				b.add_rounded_slab(Transform3D(Basis(Vector3.RIGHT, -0.22), Vector3(0.0, 0.40, 0.23)), Vector3(0.24, 0.32, 0.16), 0.05, Palette.FLOUR_WHITE)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.58, 0.20)), 0.022, 0.022, 0.40, Palette.RUBBER_DARK, 8)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.50, 0.31)), Vector3(0.06, 0.06, 0.04), Palette.BUTTER)
				_add_seated_chibi_rider(b, Vector3(0.0, 0.45, -0.03), Palette.OJOL_GREEN, Palette.OJOL_GREEN, true)
			"V04":
				# Mobil Keluarga (MPV empuk mint-krem dengan kabin solid, rak koper atap, lampu & grille)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.27, 0.0)), Vector3(0.68, 0.26, 1.18), 0.07, Palette.MINT)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.49, -0.06)), Vector3(0.60, 0.24, 0.76), 0.06, Palette.FLOUR_WHITE)
				# Roof box koper liburan di atap
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.64, -0.08)), Vector3(0.38, 0.09, 0.48), 0.03, Palette.CARAMEL)
				# Bemper & grille depan-belakang
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.17, 0.59)), Vector3(0.64, 0.08, 0.07), 0.02, Palette.CHROME_WARM)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.17, -0.59)), Vector3(0.64, 0.08, 0.07), 0.02, Palette.CHROME_WARM)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.27, 0.595)), Vector3(0.28, 0.09, 0.03), 0.01, Palette.DARK_BROWN)
				for sx: float in [-0.21, 0.21]:
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 0.29, 0.59)), Vector3(0.06, 0.055, 0.03), Palette.BUTTER)
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 0.29, -0.59)), Vector3(0.055, 0.045, 0.025), Palette.TENT_BAJA_RED)
			"V05":
				# Angkot biru cerah + sabuk kuning + atap putih + papan trayek oranye
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.31, 0.0)), Vector3(0.68, 0.30, 1.22), 0.07, Palette.ANGKOT_BLUE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.24, 0.0)), Vector3(0.70, 0.07, 1.18), 0.02, Palette.BUTTER)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.55, -0.04)), Vector3(0.62, 0.24, 0.94), 0.06, Palette.FLOUR_WHITE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.71, 0.24)), Vector3(0.34, 0.09, 0.14), 0.025, Palette.TENT_PECEL_ORANGE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.17, 0.61)), Vector3(0.64, 0.08, 0.07), 0.02, Palette.CHROME_WARM)
				for sx: float in [-0.21, 0.21]:
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 0.30, 0.61)), Vector3(0.06, 0.055, 0.03), Palette.BUTTER)
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 0.30, -0.61)), Vector3(0.055, 0.045, 0.025), Palette.TENT_BAJA_RED)
			"V06":
				# Truk Engkel: sasis gelap, kabin kuning montok + visor, bak kayu karamel + pagar pinus
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.21, 0.0)), Vector3(0.68, 0.10, 1.38), 0.03, Palette.RUBBER_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.46, 0.38)), Vector3(0.70, 0.44, 0.50), 0.07, Palette.TRUK_YELLOW)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.69, 0.52)), Vector3(0.62, 0.05, 0.18), 0.015, Palette.GOLD_CRUST)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.42, -0.30)), Vector3(0.74, 0.34, 0.80), 0.05, Palette.CARAMEL)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.62, -0.30)), Vector3(0.70, 0.08, 0.76), 0.02, Palette.PINE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.22, 0.65)), Vector3(0.68, 0.09, 0.08), 0.02, Palette.CHROME_WARM)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.35, 0.635)), Vector3(0.36, 0.11, 0.03), 0.01, Palette.DARK_BROWN)
				for sx: float in [-0.22, 0.22]:
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 0.35, 0.64)), Vector3(0.06, 0.06, 0.03), Palette.BUTTER)
			"V07":
				# Mobil VIP: sedan mewah gelap hangat + sabuk emas + emblem mahkota emas di kap depan
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.27, 0.0)), Vector3(0.72, 0.24, 1.28), 0.07, Palette.VIP_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.47, -0.06)), Vector3(0.58, 0.20, 0.72), 0.06, Palette.VIP_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.31, 0.0)), Vector3(0.74, 0.045, 1.24), 0.015, Palette.ACCENT_GOLD)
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
	var key: String = "vehicle_glass_%s" % vid
	return MeshFactory.get_or_build(key, func(b: MeshFactory.MeshBuilder) -> void:
		# Panel jendela tipis flush di permukaan luar kabin (tidak menonjol keluar bodi)
		match vid:
			"V04":
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.50, 0.325)), Vector3(0.46, 0.13, 0.02), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.305, 0.50, -0.06)), Vector3(0.02, 0.12, 0.52), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.305, 0.50, -0.06)), Vector3(0.02, 0.12, 0.52), Palette.GLASS_TINT)
			"V05":
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.56, 0.435)), Vector3(0.50, 0.14, 0.02), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.315, 0.56, -0.04)), Vector3(0.02, 0.13, 0.68), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.315, 0.56, -0.04)), Vector3(0.02, 0.13, 0.68), Palette.GLASS_TINT)
			"V06":
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, 0.635)), Vector3(0.56, 0.16, 0.02), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.355, 0.52, 0.42)), Vector3(0.02, 0.15, 0.28), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.355, 0.52, 0.42)), Vector3(0.02, 0.15, 0.28), Palette.GLASS_TINT)
			"V07":
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.48, 0.305)), Vector3(0.46, 0.11, 0.02), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.295, 0.48, -0.06)), Vector3(0.02, 0.10, 0.48), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.295, 0.48, -0.06)), Vector3(0.02, 0.10, 0.48), Palette.GLASS_TINT)
	)
