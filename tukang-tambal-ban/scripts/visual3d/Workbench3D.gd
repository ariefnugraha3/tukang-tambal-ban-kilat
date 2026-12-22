class_name Workbench3D
extends Node3D

## Workbench3D: Simulasi Meja Kerja 3D Close-Up untuk 3 Tahap Tambal Ban.
## - Tahap 1 (Baut): Roda 3D di atas meja kerja dengan cakram rem 3D, drat baut baja 3D,
##   mur segi enam 3D yang berputar lepas dari drat menuju nampan logam 3D, serta Kunci Roda Palang 3D
##   yang mencengkeram dan berputar 360 derajat saat membuka baut.
## - Tahap 2 (Tambal): Penampang ban karet 3D di atas landasan Alat Pres C-Clamp 3D,
##   lubang paku bocor dengan gelembung udara 3D yang naik ke atas, zona lem karet 3D,
##   serta kepala pres & karet tambal 3D yang bergeser dan menekan ban saat ditempel.
## - Tahap 3 (Pompa): Ban karet 3D yang awalnya kempes/gepeng di bagian bawah (sementara velg logam
##   tetap bulat kaku), terangkat dan mengembang bulat secara fisik saat dipompa melalui
##   Selang Kompresor 3D yang berdenyut mengalirkan angin dari Tiang Manometer Analog 3D.

const MAX_BOLTS: int = 6
const BUBBLE_COUNT: int = 8
const HOSE_SEGMENTS: int = 10
const SMOKE_PUFF_COUNT: int = 8

var camera: Camera3D = null

var _stage1_group: Node3D = null
var _stage2_group: Node3D = null
var _stage3_group: Node3D = null
var _active_stage: int = 0

# --- Stage 1 (Buka Baut 3D) ---
var _s1_wheel_pivot: Node3D = null
var _s1_wheel_variants: Dictionary = {}
var _s1_studs_mm_inst: MultiMeshInstance3D = null
var _s1_studs_mm: MultiMesh = null
var _s1_stud_local_pos: Array[Vector3] = []
var _s1_nut_nodes: Array[MeshInstance3D] = []
var _s1_ring_nodes: Array[MeshInstance3D] = []
var _s1_wrench_pivot: Node3D = null
var _s1_wrench_mesh: MeshInstance3D = null
var _s1_mesh_nut_gold: ArrayMesh = null
var _s1_mesh_nut_chrome: ArrayMesh = null
var _s1_mesh_nut_error: ArrayMesh = null
var _s1_total_bolts: int = 4
var _s1_next_idx: int = 0
var _s1_wrench_target_pos: Vector3 = Vector3.ZERO
var _s1_wrench_spin_vel: float = 0.0
var _s1_wrench_lift: float = 0.0
var _s1_wheel_jolt: float = 0.0
var _s1_error_shake: float = 0.0
var _s1_nut_flying: Array[bool] = []
var _s1_nut_fly_t: Array[float] = []
var _s1_nut_start_pos: Array[Vector3] = []
var _s1_any_nut_flying: bool = false

# --- Stage 2 (Tambal Ban & Alat Pres 3D) ---
var _s2_tire_root: Node3D = null
var _s2_tire_variants: Dictionary = {}
var _s2_green_zone_mesh: MeshInstance3D = null
var _s2_gold_zone_mesh: MeshInstance3D = null
var _s2_press_carriage: Node3D = null
var _s2_press_plunger: Node3D = null
var _s2_press_wingnut: MeshInstance3D = null
var _s2_patch_mesh: MeshInstance3D = null
var _s2_bubbles_mm_inst: MultiMeshInstance3D = null
var _s2_bubbles_mm: MultiMesh = null
var _s2_cursor_norm: float = 0.5
var _s2_green_half: float = 0.14
var _s2_gold_half: float = 0.028
var _s2_press_down_amount: float = 0.0
var _s2_is_frozen: bool = false

# --- Stage 3 (Pompa Angin 3D Interaktif & Ban Mengembang 3D) ---
var _s3_wheel_root: Node3D = null
var _s3_tire_deform_pivot: Node3D = null
var _s3_rim_rigid_pivot: Node3D = null
var _s3_tire_variants: Dictionary = {}
var _s3_rim_variants: Dictionary = {}
var _s3_valve_anchor: Node3D = null
var _s3_pump_root: Node3D = null
var _s3_pump_handle_pivot: Node3D = null
var _s3_hose_mm_inst: MultiMeshInstance3D = null
var _s3_hose_mm: MultiMesh = null
var _s3_last_hose_end: Vector3 = Vector3(INF, INF, INF)
var _s3_hose_had_wave: bool = true
var _s3_gauge_needle: Node3D = null
var _s3_gauge_green_arc: MeshInstance3D = null
var _s3_smoke_mm_inst: MultiMeshInstance3D = null
var _s3_smoke_mm: MultiMesh = null
var _s3_psi_ratio: float = 0.0
var _s3_ideal_ratio: float = 0.66
var _s3_is_pumping: bool = false
var _s3_is_exploded: bool = false
var _s3_explode_t: float = 0.0
var _s3_stroke_impulse: float = 0.0
var _s3_hose_wave_energy: float = 0.0

var _active_tire_kind: String = "car"
var _anim_t: float = 0.0


static func tire_kind_for_vehicle(vehicle_id: String) -> String:
	match vehicle_id:
		"V01":
			return "bike"
		"V02", "V03":
			return "moto"
		"V06":
			return "truck"
		_:
			return "car"


func _ready() -> void:
	_build_lighting_and_camera()
	_build_workbench_table()
	_build_stage1_rig()
	_build_stage2_rig()
	_build_stage3_rig()
	set_active_stage_3d(0)


func _build_lighting_and_camera() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color("E4E8EC")
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color("F4F7FA")
	env.ambient_light_energy = 0.40
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.28

	var we := WorldEnvironment.new()
	we.name = "WorkbenchEnv"
	we.environment = env
	add_child(we)

	# Pencahayaan studio bengkel netral agar velg alloy & mur krom tampil natural tanpa warna kuning
	var key_light := DirectionalLight3D.new()
	key_light.name = "KeyLight"
	key_light.light_color = Color("FFFFFF")
	key_light.light_energy = 0.94
	key_light.shadow_enabled = false
	key_light.rotation_degrees = Vector3(-48.0, 38.0, 0.0)
	add_child(key_light)

	var fill_light := DirectionalLight3D.new()
	fill_light.name = "FillLight"
	fill_light.light_color = Color("DDE8F7")
	fill_light.light_energy = 0.36
	fill_light.shadow_enabled = false
	fill_light.rotation_degrees = Vector3(-26.0, -142.0, 0.0)
	add_child(fill_light)

	camera = Camera3D.new()
	camera.name = "WorkbenchCamera"
	camera.projection = Camera3D.PROJECTION_PERSPECTIVE
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.fov = 49.0
	camera.near = 0.1
	camera.far = 10.0
	camera.current = true
	add_child(camera)
	camera.look_at_from_position(Vector3(0.0, 1.38, 1.12), Vector3(0.0, 0.04, 0.14), Vector3.UP)


func _build_workbench_table() -> void:
	var table_mesh := MeshInstance3D.new()
	table_mesh.name = "WorkbenchTableMesh"
	table_mesh.mesh = MeshFactory.get_or_build("wb_table_base_v3", func(b: MeshFactory.MeshBuilder) -> void:
		# Papan meja kayu natural netral (7 papan rapat agar bebas celah)
		var plank_cols: Array[Color] = [
			Color("C2B5A6"),
			Color("B8AA9B"),
			Color("C7BBA9"),
			Color("B4A696"),
			Color("C0B3A3"),
			Color("BAAc9D"),
			Color("C4B7A7"),
		]
		for p_i: int in plank_cols.size():
			var pz: float = -0.56 + float(p_i) * 0.28
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.055, pz)), Vector3(2.56, 0.095, 0.272), 0.008, plank_cols[p_i])
		# Dinding latar bengkel netral di tepi belakang meja kerja + lis rak
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.26, -0.74)), Vector3(2.60, 0.72, 0.08), 0.02, Color("CFD5DB"))
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.06, -0.68)), Vector3(2.56, 0.14, 0.08), 0.018, Color("7B6552"))
		# Properti latar meja kerja: kaleng oli merah, lap kain oranye, & kotak tambal di pojok belakang
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.74, 0.11, -0.55)), 0.055, 0.058, 0.19, Palette.TENT_BAJA_RED, 10)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.74, 0.22, -0.55)), 0.022, 0.026, 0.04, Palette.CHROME_WARM, 8)
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, 0.22), Vector3(0.74, 0.028, -0.52)), Vector3(0.24, 0.045, 0.18), 0.015, Palette.TENT_PECEL_ORANGE)
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, -0.15), Vector3(0.54, 0.055, -0.55)), Vector3(0.16, 0.10, 0.12), 0.015, Palette.TENT_BLUE)
		# Alas kerja karet anti-selip netral di tengah meja
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.04, 0.002, 0.04)), Vector3(1.34, 0.016, 0.96), 0.008, Color("282C30"))
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.04, 0.008, 0.04)), Vector3(1.26, 0.010, 0.88), 0.005, Color("3A3F45"))
	)
	table_mesh.material_override = Palette.mat_matte()
	add_child(table_mesh)


# =============================================================================
# STAGE 1: 3D BUKA BAUT VELG & KUNCI RODA PALANG
# =============================================================================

func _build_stage1_rig() -> void:
	_stage1_group = Node3D.new()
	_stage1_group.name = "Stage1Group3D"
	add_child(_stage1_group)

	# Nampan Baut Logam 3D di sisi kanan meja
	var tray_mi := MeshInstance3D.new()
	tray_mi.name = "PartsTray3D"
	tray_mi.mesh = MeshFactory.get_or_build("wb_s1_tray", func(b: MeshFactory.MeshBuilder) -> void:
		var t_pos := Vector3(0.42, 0.024, 0.14)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, t_pos), Vector3(0.28, 0.036, 0.36), 0.012, Palette.STEEL_GRAY)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, t_pos + Vector3(0.0, 0.014, 0.0)), Vector3(0.23, 0.020, 0.31), 0.008, Color("7D766E"))
		# Magnet bulat di dasar nampan
		b.add_cylinder(Transform3D(Basis.IDENTITY, t_pos + Vector3(0.0, 0.022, -0.07)), 0.06, 0.06, 0.008, Palette.DARK_BROWN, 12)
		b.add_cylinder(Transform3D(Basis.IDENTITY, t_pos + Vector3(0.0, 0.022, 0.07)), 0.06, 0.06, 0.008, Palette.DARK_BROWN, 12)
	)
	tray_mi.material_override = Palette.mat_metal()
	_stage1_group.add_child(tray_mi)

	# Bayangan kontak halus di bawah roda & nampan baut pada meja kerja (digabung 1 draw call)
	var s1_shadows := MeshInstance3D.new()
	s1_shadows.name = "Stage1StaticShadows"
	s1_shadows.mesh = MeshFactory.get_or_build("wb_s1_shadows_batched", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(-0.10, 0.016, 0.03)), 20, 0.48, 0.45)
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.42, 0.015, 0.15)), 16, 0.22, 0.36)
	)
	s1_shadows.material_override = Palette.mat_unshaded_alpha()
	_stage1_group.add_child(s1_shadows)

	# Pivot Roda 3D (sedikit miring menghadap kamera agar kedalaman 3D velg & ban sangat jelas)
	_s1_wheel_pivot = Node3D.new()
	_s1_wheel_pivot.name = "WheelPivot3D"
	_s1_wheel_pivot.position = Vector3(-0.10, 0.09, 0.02)
	_s1_wheel_pivot.rotation_degrees = Vector3(14.0, 0.0, 0.0)
	_stage1_group.add_child(_s1_wheel_pivot)

	# Prebuild varian mobil sebagai default agar startup ringan; sepeda/motor/truk dibuat lazy saat dibutuhkan.
	_ensure_s1_variant("car")
	_select_s1_tire_kind("car")

	# Mesh Drat Baut Baja, Mur Segi Enam Emas (Target), Krom (Idle), dan Merah (Error)
	var stud_mesh: ArrayMesh = MeshFactory.get_or_build("wb_s1_stud", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.004, 0.0)), 0.030, 0.032, 0.008, Palette.DARK_BROWN, 10)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.024, 0.0)), 0.014, 0.014, 0.042, Palette.STEEL_GRAY, 8)
		# Cincin ulir drat
		for r_i: int in 3:
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.014 + float(r_i) * 0.011, 0.0)), 0.017, 0.017, 0.004, Palette.DARK_BROWN, 8)
	)

	_s1_mesh_nut_gold = _build_hex_nut_mesh("wb_s1_nut_gold", Palette.ACCENT_GOLD, Palette.GOLD_CRUST)
	_s1_mesh_nut_chrome = _build_hex_nut_mesh("wb_s1_nut_chrome", Palette.CHROME_WARM, Palette.STEEL_GRAY)
	_s1_mesh_nut_error = _build_hex_nut_mesh("wb_s1_nut_error", Palette.UI_CORAL, Palette.UI_CORAL_DARK)

	var ring_mesh: ArrayMesh = MeshFactory.get_or_build("wb_s1_target_ring", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_torus(Transform3D.IDENTITY, 0.038, 0.050, Palette.ACCENT_GOLD)
	)

	_s1_stud_local_pos.resize(MAX_BOLTS)
	_s1_nut_flying.resize(MAX_BOLTS)
	_s1_nut_fly_t.resize(MAX_BOLTS)
	_s1_nut_start_pos.resize(MAX_BOLTS)

	# 1 MultiMeshInstance3D untuk seluruh drat baut baja (menghemat hingga 5 draw call!)
	_s1_studs_mm = MultiMesh.new()
	_s1_studs_mm.transform_format = MultiMesh.TRANSFORM_3D
	_s1_studs_mm.mesh = stud_mesh
	_s1_studs_mm.instance_count = MAX_BOLTS
	_s1_studs_mm.visible_instance_count = 0
	_s1_studs_mm_inst = MultiMeshInstance3D.new()
	_s1_studs_mm_inst.name = "StudsMultiMesh3D"
	_s1_studs_mm_inst.multimesh = _s1_studs_mm
	_s1_studs_mm_inst.material_override = Palette.mat_metal()
	_s1_wheel_pivot.add_child(_s1_studs_mm_inst)

	for i: int in MAX_BOLTS:
		_s1_stud_local_pos[i] = Vector3.ZERO

		var ring_mi := MeshInstance3D.new()
		ring_mi.name = "TargetRing3D_%d" % i
		ring_mi.mesh = ring_mesh
		ring_mi.material_override = Palette.mat_lamp()
		ring_mi.visible = false
		_s1_wheel_pivot.add_child(ring_mi)
		_s1_ring_nodes.append(ring_mi)

		var nut_mi := MeshInstance3D.new()
		nut_mi.name = "HexNut3D_%d" % i
		nut_mi.mesh = _s1_mesh_nut_chrome
		nut_mi.material_override = Palette.mat_metal()
		_s1_wheel_pivot.add_child(nut_mi)
		_s1_nut_nodes.append(nut_mi)

		_s1_nut_flying[i] = false
		_s1_nut_fly_t[i] = 0.0
		_s1_nut_start_pos[i] = Vector3.ZERO

	# Kunci Roda Palang Empat 3D (4-Way Cross Lug Wrench)
	_s1_wrench_pivot = Node3D.new()
	_s1_wrench_pivot.name = "CrossWrenchPivot3D"
	_s1_wheel_pivot.add_child(_s1_wrench_pivot)

	_s1_wrench_mesh = MeshInstance3D.new()
	_s1_wrench_mesh.name = "CrossWrenchMesh3D"
	_s1_wrench_mesh.mesh = MeshFactory.get_or_build("wb_s1_cross_wrench", func(b: MeshFactory.MeshBuilder) -> void:
		# Kepala soket vertikal yang mencengkeram mur baut
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.045, 0.0)), 0.036, 0.040, 0.075, Palette.CHROME_WARM, 10)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.115, 0.0)), 0.020, 0.024, 0.095, Palette.STEEL_GRAY, 8)
		# Palang horizontal 1 (dengan gagang karet merah & kuning)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.155, 0.0)), 0.015, 0.015, 0.34, Palette.CHROME_WARM, 8)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.11, 0.155, 0.0)), 0.022, 0.022, 0.11, Palette.UI_CORAL, 8)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.11, 0.155, 0.0)), 0.022, 0.022, 0.11, Palette.ACCENT_GOLD, 8)
		# Palang horizontal 2 (menyilang 90 derajat)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.155, 0.0)), 0.014, 0.014, 0.28, Palette.STEEL_GRAY, 8)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.155, 0.0)), Vector3(0.028, 0.026, 0.028), Palette.DARK_BROWN)
	)
	_s1_wrench_mesh.material_override = Palette.mat_metal()
	_s1_wrench_pivot.add_child(_s1_wrench_mesh)


static func _append_realistic_tire_lathe(
	b: MeshFactory.MeshBuilder,
	xform: Transform3D,
	r_in: float,
	r_out: float,
	half_w: float,
	segs: int,
	col_main: Color,
	col_sheen: Color,
	col_groove: Color
) -> void:
	var dr: float = r_out - r_in
	var gd: float = clampf(dr * 0.085, 0.009, 0.014)
	# Profil searah: bead bawah -> dinding bawah -> bahu & 3 alur hujan (+Y) -> dinding atas -> bead atas -> dalam (-Y)
	var prof := PackedVector2Array([
		Vector2(r_in, -half_w * 0.72),
		Vector2(r_in + dr * 0.14, -half_w * 0.86),
		Vector2(r_in + dr * 0.44, -half_w * 1.00),
		Vector2(r_in + dr * 0.68, -half_w * 0.96),
		Vector2(r_in + dr * 0.72, -half_w * 0.99),
		Vector2(r_in + dr * 0.86, -half_w * 0.91),
		Vector2(r_out - 0.008, -half_w * 0.77),
		Vector2(r_out, -half_w * 0.60),
		Vector2(r_out, -half_w * 0.36),
		Vector2(r_out - gd, -half_w * 0.33),
		Vector2(r_out - gd, -half_w * 0.25),
		Vector2(r_out, -half_w * 0.22),
		Vector2(r_out, -half_w * 0.055),
		Vector2(r_out - gd, -half_w * 0.032),
		Vector2(r_out - gd, half_w * 0.032),
		Vector2(r_out, half_w * 0.055),
		Vector2(r_out, half_w * 0.22),
		Vector2(r_out - gd, half_w * 0.25),
		Vector2(r_out - gd, half_w * 0.33),
		Vector2(r_out, half_w * 0.36),
		Vector2(r_out, half_w * 0.60),
		Vector2(r_out - 0.008, half_w * 0.77),
		Vector2(r_in + dr * 0.86, half_w * 0.91),
		Vector2(r_in + dr * 0.72, half_w * 0.99),
		Vector2(r_in + dr * 0.68, half_w * 0.96),
		Vector2(r_in + dr * 0.44, half_w * 1.00),
		Vector2(r_in + dr * 0.14, half_w * 0.86),
		Vector2(r_in, half_w * 0.72),
		Vector2(r_in, -half_w * 0.72),
	])
	var cols := PackedColorArray([
		col_main, col_sheen, col_sheen, col_main, col_sheen, col_main, col_main,
		col_main,
		col_groove, col_groove, col_groove,
		col_main,
		col_groove, col_groove, col_groove,
		col_main,
		col_groove, col_groove, col_groove,
		col_main,
		col_main, col_sheen, col_main, col_sheen, col_sheen, col_main, col_main,
		col_groove,
	])
	b.add_lathe(xform, prof, cols, segs)


static func _append_alloy_rim_lathe(
	b: MeshFactory.MeshBuilder,
	xform: Transform3D,
	r_barrel: float,
	r_lip: float,
	half_w: float,
	segs: int,
	col_lip: Color,
	col_barrel: Color
) -> void:
	var r_mid: float = lerpf(r_barrel, r_lip, 0.45)
	# Penampang bibir & barrel velg alloy melengkung halus (tanpa celah terhadap bead ban)
	var prof := PackedVector2Array([
		Vector2(r_barrel, -half_w * 0.85),
		Vector2(r_lip, -half_w * 0.85),
		Vector2(r_lip, -half_w * 0.62),
		Vector2(r_mid, -half_w * 0.56),
		Vector2(r_barrel, -half_w * 0.44),
		Vector2(r_barrel, half_w * 0.42),
		Vector2(r_mid, half_w * 0.56),
		Vector2(r_lip, half_w * 0.64),
		Vector2(r_lip, half_w * 0.88),
		Vector2(r_mid + (r_lip - r_mid) * 0.45, half_w * 0.96),
		Vector2(r_barrel + (r_mid - r_barrel) * 0.55, half_w * 0.94),
		Vector2(r_barrel, half_w * 0.72),
		Vector2(r_barrel, -half_w * 0.85),
	])
	var cols := PackedColorArray([
		col_barrel, col_barrel, col_lip, col_barrel, col_barrel, col_barrel,
		col_lip, col_lip, col_lip, col_lip, col_barrel, col_barrel,
	])
	b.add_lathe(xform, prof, cols, segs)


static func _append_extruded_tire_x(
	b: MeshFactory.MeshBuilder,
	x_min: float,
	x_max: float,
	prof_zy: PackedVector2Array,
	seg_colors: PackedColorArray,
	cap_col: Color,
	liner_col: Color
) -> void:
	var n_pts: int = prof_zy.size()
	if n_pts < 3:
		return
	var seg_normals: Array[Vector2] = []
	for i: int in n_pts - 1:
		var dp: Vector2 = prof_zy[i + 1] - prof_zy[i]
		# Profil berjalan kiri (-Z) -> atas (+Y) -> kanan (+Z) sehingga normal luar = (-dp.y, dp.x)
		var n2 := Vector2(-dp.y, dp.x)
		n2 = Vector2.UP if n2.length_squared() < 1e-8 else n2.normalized()
		seg_normals.append(n2)

	for i: int in n_pts - 1:
		var p0: Vector2 = prof_zy[i]
		var p1: Vector2 = prof_zy[i + 1]
		var n_s: Vector2 = seg_normals[i]
		var n_a: Vector2 = n_s
		var n_b: Vector2 = n_s
		if i > 0 and absf(seg_normals[i - 1].angle_to(n_s)) < deg_to_rad(38.0):
			n_a = (seg_normals[i - 1] + n_s).normalized()
		if i < n_pts - 2 and absf(n_s.angle_to(seg_normals[i + 1])) < deg_to_rad(38.0):
			n_b = (n_s + seg_normals[i + 1]).normalized()
		var col: Color = seg_colors[mini(i, seg_colors.size() - 1)]
		var na3 := Vector3(0.0, n_a.y, n_a.x)
		var nb3 := Vector3(0.0, n_b.y, n_b.x)
		b.add_quad(
			Vector3(x_min, p0.y, p0.x), Vector3(x_max, p0.y, p0.x),
			Vector3(x_max, p1.y, p1.x), Vector3(x_min, p1.y, p1.x),
			na3, na3, nb3, nb3, col
		)

	# Tutup potongan samping kiri & kanan + lapisan liner tipis bagian dalam ban
	var z_center: float = (prof_zy[0].x + prof_zy[n_pts - 1].x) * 0.5
	var y_base: float = prof_zy[0].y
	for side: float in [-1.0, 1.0]:
		var x_pos: float = x_min if side < 0.0 else x_max
		var n_cap := Vector3(side, 0.0, 0.0)
		var c_pt := Vector3(x_pos, y_base, z_center)
		for i: int in n_pts - 1:
			var a := Vector3(x_pos, prof_zy[i].y, prof_zy[i].x)
			var c_v := Vector3(x_pos, prof_zy[i + 1].y, prof_zy[i + 1].x)
			b.add_tri(c_pt, a, c_v, n_cap, n_cap, n_cap, cap_col)
		# Liner dalam mengikuti lebar penampang ban agar tidak mencuat pada ban sepeda/motor yang ramping
		var liner_d: float = maxf(0.06, absf(prof_zy[n_pts - 1].x - prof_zy[0].x) * 0.72)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(x_pos + side * 0.002, y_base + 0.012, z_center)), Vector3(0.004, 0.016, liner_d), liner_col)


static func _append_bike_tire_lathe(
	b: MeshFactory.MeshBuilder,
	xform: Transform3D,
	r_in: float,
	r_out: float,
	half_w: float,
	segs: int,
	col_rubber: Color,
	col_skinwall: Color,
	col_groove: Color
) -> void:
	var dr: float = r_out - r_in
	var gd: float = clampf(dr * 0.12, 0.005, 0.009)
	# Ban sepeda tipis klasik bergaris skinwall krem-cokelat (khas onthel Indonesia)
	var prof := PackedVector2Array([
		Vector2(r_in, -half_w * 0.65),
		Vector2(r_in + dr * 0.35, -half_w * 0.92),
		Vector2(r_in + dr * 0.62, -half_w * 0.98),
		Vector2(r_in + dr * 0.85, -half_w * 0.78),
		Vector2(r_out, -half_w * 0.34),
		Vector2(r_out - gd, -half_w * 0.24),
		Vector2(r_out - gd, -half_w * 0.14),
		Vector2(r_out, -half_w * 0.08),
		Vector2(r_out, half_w * 0.08),
		Vector2(r_out - gd, half_w * 0.14),
		Vector2(r_out - gd, half_w * 0.24),
		Vector2(r_out, half_w * 0.34),
		Vector2(r_in + dr * 0.85, half_w * 0.78),
		Vector2(r_in + dr * 0.62, half_w * 0.98),
		Vector2(r_in + dr * 0.35, half_w * 0.92),
		Vector2(r_in, half_w * 0.65),
		Vector2(r_in, -half_w * 0.65),
	])
	var cols := PackedColorArray([
		col_skinwall, col_skinwall, col_rubber, col_rubber,
		col_groove, col_groove, col_rubber,
		col_rubber,
		col_rubber, col_groove, col_groove,
		col_rubber, col_rubber, col_skinwall, col_skinwall,
		col_groove,
	])
	b.add_lathe(xform, prof, cols, segs)


static func _append_motorcycle_tire_lathe(
	b: MeshFactory.MeshBuilder,
	xform: Transform3D,
	r_in: float,
	r_out: float,
	half_w: float,
	segs: int,
	col_main: Color,
	col_sheen: Color,
	col_groove: Color
) -> void:
	var dr: float = r_out - r_in
	var gd: float = clampf(dr * 0.10, 0.008, 0.012)
	# Ban motor sport membulat di puncak dengan 1 alur hujan tengah yang tegas
	var prof := PackedVector2Array([
		Vector2(r_in, -half_w * 0.70),
		Vector2(r_in + dr * 0.22, -half_w * 0.94),
		Vector2(r_in + dr * 0.56, -half_w * 1.00),
		Vector2(r_in + dr * 0.80, -half_w * 0.84),
		Vector2(r_out - 0.014, -half_w * 0.54),
		Vector2(r_out - 0.004, -half_w * 0.22),
		Vector2(r_out, -half_w * 0.075),
		Vector2(r_out - gd, -half_w * 0.042),
		Vector2(r_out - gd, half_w * 0.042),
		Vector2(r_out, half_w * 0.075),
		Vector2(r_out - 0.004, half_w * 0.22),
		Vector2(r_out - 0.014, half_w * 0.54),
		Vector2(r_in + dr * 0.80, half_w * 0.84),
		Vector2(r_in + dr * 0.56, half_w * 1.00),
		Vector2(r_in + dr * 0.22, half_w * 0.94),
		Vector2(r_in, half_w * 0.70),
		Vector2(r_in, -half_w * 0.70),
	])
	var cols := PackedColorArray([
		col_main, col_sheen, col_main, col_sheen, col_main, col_main,
		col_groove, col_groove, col_groove,
		col_main, col_main, col_sheen, col_main, col_sheen, col_main,
		col_groove,
	])
	b.add_lathe(xform, prof, cols, segs)


static func _append_truck_tire_lathe(
	b: MeshFactory.MeshBuilder,
	xform: Transform3D,
	r_in: float,
	r_out: float,
	half_w: float,
	segs: int,
	col_main: Color,
	col_sheen: Color,
	col_groove: Color
) -> void:
	var dr: float = r_out - r_in
	var gd: float = clampf(dr * 0.09, 0.011, 0.016)
	# Ban truk niaga berdinding tebal, bahu lebih kotak/datar, dan 4 alur hujan dalam
	var prof := PackedVector2Array([
		Vector2(r_in, -half_w * 0.78),
		Vector2(r_in + dr * 0.14, -half_w * 0.92),
		Vector2(r_in + dr * 0.48, -half_w * 1.00),
		Vector2(r_in + dr * 0.82, -half_w * 0.96),
		Vector2(r_out - 0.006, -half_w * 0.86),
		Vector2(r_out, -half_w * 0.72),
		Vector2(r_out, -half_w * 0.50),
		Vector2(r_out - gd, -half_w * 0.47),
		Vector2(r_out - gd, -half_w * 0.39),
		Vector2(r_out, -half_w * 0.36),
		Vector2(r_out, -half_w * 0.20),
		Vector2(r_out - gd, -half_w * 0.17),
		Vector2(r_out - gd, -half_w * 0.10),
		Vector2(r_out, -half_w * 0.07),
		Vector2(r_out, half_w * 0.07),
		Vector2(r_out - gd, half_w * 0.10),
		Vector2(r_out - gd, half_w * 0.17),
		Vector2(r_out, half_w * 0.20),
		Vector2(r_out, half_w * 0.36),
		Vector2(r_out - gd, half_w * 0.39),
		Vector2(r_out - gd, half_w * 0.47),
		Vector2(r_out, half_w * 0.50),
		Vector2(r_out, half_w * 0.72),
		Vector2(r_out - 0.006, half_w * 0.86),
		Vector2(r_in + dr * 0.82, half_w * 0.96),
		Vector2(r_in + dr * 0.48, half_w * 1.00),
		Vector2(r_in + dr * 0.14, half_w * 0.92),
		Vector2(r_in, half_w * 0.78),
		Vector2(r_in, -half_w * 0.78),
	])
	var cols := PackedColorArray([
		col_main, col_sheen, col_sheen, col_main, col_main,
		col_main,
		col_groove, col_groove, col_groove,
		col_main,
		col_groove, col_groove, col_groove,
		col_main,
		col_groove, col_groove, col_groove,
		col_main,
		col_groove, col_groove, col_groove,
		col_main,
		col_main, col_main, col_sheen, col_sheen, col_main,
		col_groove,
	])
	b.add_lathe(xform, prof, cols, segs)


func _ensure_s1_variant(kind: String) -> Node3D:
	if _s1_wheel_variants.has(kind):
		return _s1_wheel_variants[kind] as Node3D
	var holder := Node3D.new()
	holder.name = "S1WheelVariant_" + kind
	holder.visible = false
	_s1_wheel_pivot.add_child(holder)

	var tire_main := Color("2A2E33")
	var tire_sheen := Color("3A4048")
	var tire_groove := Color("181B1F")

	var wheel_rubber := MeshInstance3D.new()
	wheel_rubber.name = "WheelRubberMesh"
	wheel_rubber.material_override = Palette.mat_matte()
	var wheel_alloy := MeshInstance3D.new()
	wheel_alloy.name = "WheelAlloyMesh"
	wheel_alloy.material_override = Palette.mat_metal()

	match kind:
		"bike":
			wheel_rubber.mesh = MeshFactory.get_or_build("wb_s1_rubber_bike_v1", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.026, 0.0)), 0.34, 0.34, 0.010, Color("1A1D21"), 32)
				_append_bike_tire_lathe(b, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.012, 0.0)), 0.354, 0.422, 0.032, 36, tire_main, Color("C4A373"), tire_groove)
			)
			wheel_alloy.mesh = MeshFactory.get_or_build("wb_s1_alloy_bike_v1", func(b: MeshFactory.MeshBuilder) -> void:
				_append_alloy_rim_lathe(b, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.012, 0.0)), 0.336, 0.360, 0.028, 36, Color("E3E8EE"), Color("9AA3AC"))
				for sp_i: int in 16:
					var sa: float = TAU * float(sp_i) / 16.0
					var sp_pos := Vector3(cos(sa) * 0.198, 0.020, sin(sa) * 0.198)
					b.add_cylinder(Transform3D(Basis(Vector3.UP, -sa) * Basis(Vector3.FORWARD, PI * 0.5), sp_pos), 0.004, 0.004, 0.285, Color("E3E8EE"), 6)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.026, 0.0)), 0.160, 0.168, 0.024, Color("B5BDC6"), 24)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.044, 0.0)), 0.036, 0.040, 0.026, Color("6B737C"), 18)
			)
		"moto":
			wheel_rubber.mesh = MeshFactory.get_or_build("wb_s1_rubber_moto_v1", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.040, 0.0)), 0.312, 0.312, 0.012, Color("1A1D21"), 36)
				b.add_rounded_slab(Transform3D(Basis(Vector3.UP, 0.10), Vector3(-0.188, -0.012, 0.0)), Vector3(0.056, 0.034, 0.108), 0.012, Color("D99B26"))
				_append_motorcycle_tire_lathe(b, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.008, 0.0)), 0.308, 0.422, 0.056, 36, tire_main, tire_sheen, tire_groove)
				for sipe_i: int in 20:
					var ang: float = TAU * float(sipe_i) / 20.0
					var sr: float = 0.376
					b.add_box(Transform3D(Basis(Vector3.UP, -ang + 0.48), Vector3(cos(ang) * sr, 0.056, sin(ang) * sr)), Vector3(0.032, 0.002, 0.007), tire_groove)
			)
			wheel_alloy.mesh = MeshFactory.get_or_build("wb_s1_alloy_moto_v1", func(b: MeshFactory.MeshBuilder) -> void:
				var dark_rim := Color("2E343B")
				var rim_lip := Color("DCE2E8")
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.022, 0.0)), 0.214, 0.214, 0.012, Color("9AA3AC"), 32)
				_append_alloy_rim_lathe(b, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.008, 0.0)), 0.278, 0.316, 0.052, 36, rim_lip, dark_rim)
				# 6 palang sport motor hitam ramping dengan lis perak di tengah
				for sp_i: int in 6:
					var sa: float = TAU * float(sp_i) / 6.0 + 0.26
					var sp_b := Basis(Vector3.UP, -sa) * Basis(Vector3.FORWARD, 0.04)
					b.add_rounded_slab(Transform3D(sp_b, Vector3(cos(sa) * 0.222, 0.024, sin(sa) * 0.222)), Vector3(0.150, 0.018, 0.028), 0.006, dark_rim)
					b.add_rounded_slab(Transform3D(sp_b, Vector3(cos(sa) * 0.226, 0.033, sin(sa) * 0.226)), Vector3(0.122, 0.004, 0.010), 0.002, rim_lip)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.022, 0.0)), 0.168, 0.172, 0.030, dark_rim, 28)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.038, 0.0)), 0.056, 0.062, 0.018, Color("20242A"), 20)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.048, 0.0)), 0.032, 0.034, 0.010, Color("D94B3D"), 20)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -0.5), Vector3(0.284, 0.046, 0.0)), 0.007, 0.009, 0.028, Palette.ACCENT_GOLD, 10)
			)
		"truck":
			wheel_rubber.mesh = MeshFactory.get_or_build("wb_s1_rubber_truck_v1", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.064, 0.0)), 0.256, 0.256, 0.016, Color("1A1D21"), 36)
				# Ban truk engkel tebal, bahu lebih kotak, 4 alur hujan dalam & tapak bahu kokoh
				_append_truck_tire_lathe(b, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.002, 0.0)), 0.246, 0.448, 0.118, 36, Color("24272B"), Color("343940"), Color("15171A"))
				for lug_i: int in 20:
					var ang: float = TAU * float(lug_i) / 20.0
					b.add_box(Transform3D(Basis(Vector3.UP, -ang), Vector3(cos(ang) * 0.402, 0.115, sin(ang) * 0.402)), Vector3(0.034, 0.002, 0.014), Color("15171A"))
			)
			wheel_alloy.mesh = MeshFactory.get_or_build("wb_s1_alloy_truck_v1", func(b: MeshFactory.MeshBuilder) -> void:
				var steel_disc := Color("6E7884")
				var steel_lip := Color("9AA4B0")
				var hub_dark := Color("30353C")
				# Velg kaleng baja tebal khas Truk Engkel (tanpa palang tipis)
				_append_alloy_rim_lathe(b, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.002, 0.0)), 0.214, 0.258, 0.088, 36, steel_lip, Color("4D555E"))
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.018, 0.0)), 0.228, 0.236, 0.026, steel_disc, 36)
				# 6 lubang ventilasi velg truk gelap tepat di tengah antara ke-6 baut roda
				for hi: int in 6:
					var ha: float = TAU * float(hi) / 6.0
					b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(cos(ha) * 0.194, 0.032, sin(ha) * 0.194)), 0.025, 0.027, 0.008, Color("1A1D21"), 14)
				# Tromol hub tengah truk besar + cincin 6 baut
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.026, 0.0)), 0.168, 0.174, 0.024, Color("58616B"), 28)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.056, 0.0)), 0.072, 0.080, 0.054, hub_dark, 20)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.084, 0.0)), 0.054, 0.060, 0.012, steel_lip, 18)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -0.45), Vector3(0.224, 0.066, 0.0)), 0.009, 0.011, 0.034, Palette.ACCENT_GOLD, 10)
			)
		_:
			wheel_rubber.mesh = MeshFactory.get_or_build("wb_s1_wheel_rubber_v3", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.048, 0.0)), 0.292, 0.292, 0.014, Color("1A1D21"), 36)
				b.add_rounded_slab(Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.205, -0.014, 0.0)), Vector3(0.068, 0.040, 0.135), 0.014, Color("C84337"))
				b.add_rounded_slab(Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.205, 0.008, 0.0)), Vector3(0.050, 0.012, 0.095), 0.005, Color("A3352B"))
				_append_realistic_tire_lathe(b, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.006, 0.0)), 0.284, 0.432, 0.088, 36, tire_main, tire_sheen, tire_groove)
				for sipe_i: int in 24:
					var ang: float = TAU * float(sipe_i) / 24.0
					b.add_box(Transform3D(Basis(Vector3.UP, -ang + 0.18), Vector3(cos(ang) * 0.398, 0.088, sin(ang) * 0.398)), Vector3(0.036, 0.002, 0.008), tire_groove)
			)
			wheel_alloy.mesh = MeshFactory.get_or_build("wb_s1_wheel_alloy_v3", func(b: MeshFactory.MeshBuilder) -> void:
				var rim_lip := Color("DCE2E8")
				var rim_spoke := Color("C2CAD3")
				var rim_barrel := Color("636B74")
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.026, 0.0)), 0.240, 0.240, 0.014, Color("9BA3AC"), 36)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.024, 0.0)), 0.190, 0.190, 0.016, Color("848D96"), 36)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.022, 0.0)), 0.160, 0.160, 0.018, Color("6B737C"), 32)
				_append_alloy_rim_lathe(b, Transform3D(Basis.IDENTITY, Vector3(0.0, 0.006, 0.0)), 0.246, 0.294, 0.072, 36, rim_lip, rim_barrel)
				for sp_i: int in 5:
					var sa: float = TAU * float(sp_i) / 5.0 + 0.32
					var sp_b := Basis(Vector3.UP, -sa) * Basis(Vector3.FORWARD, 0.06)
					b.add_rounded_slab(Transform3D(sp_b, Vector3(cos(sa) * 0.205, 0.026, sin(sa) * 0.205)), Vector3(0.156, 0.022, 0.052), 0.008, rim_spoke)
					b.add_rounded_slab(Transform3D(sp_b, Vector3(cos(sa) * 0.208, 0.036, sin(sa) * 0.208)), Vector3(0.132, 0.006, 0.020), 0.002, rim_lip)
				var hub_prof := PackedVector2Array([
					Vector2(0.000, 0.018), Vector2(0.174, 0.018), Vector2(0.174, 0.034),
					Vector2(0.162, 0.040), Vector2(0.072, 0.040), Vector2(0.062, 0.044),
					Vector2(0.058, 0.058), Vector2(0.046, 0.064), Vector2(0.000, 0.064),
				])
				var hub_cols := PackedColorArray([
					Color("8E97A1"), Color("A7B0B9"), Color("C2CAD3"), Color("99A2AC"),
					Color("2D333B"), Color("2D333B"), Color("3B434D"), Color("2D333B"),
				])
				b.add_lathe(Transform3D(Basis.IDENTITY, Vector3.ZERO), hub_prof, hub_cols, 32)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.066, 0.0)), 0.035, 0.037, 0.010, Palette.ACCENT_GOLD, 24)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -0.5), Vector3(0.256, 0.056, 0.0)), 0.008, 0.010, 0.032, Palette.ACCENT_GOLD, 10)
			)

	holder.add_child(wheel_rubber)
	holder.add_child(wheel_alloy)
	_s1_wheel_variants[kind] = holder
	return holder


func _select_s1_tire_kind(kind: String) -> void:
	_active_tire_kind = kind
	var active_node: Node3D = _ensure_s1_variant(kind)
	for k: String in _s1_wheel_variants.keys():
		var n: Node3D = _s1_wheel_variants[k] as Node3D
		if n != null:
			n.visible = (n == active_node)


static func _build_hex_nut_mesh(key: String, top_col: Color, side_col: Color) -> ArrayMesh:
	return MeshFactory.get_or_build(key, func(b: MeshFactory.MeshBuilder) -> void:
		# Cincin washer bawah + prisma segi enam (6 sisi) + mahkota mur
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.006, 0.0)), 0.040, 0.042, 0.010, side_col, 12)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.024, 0.0)), 0.036, 0.036, 0.028, top_col, 6)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.040, 0.0)), 0.025, 0.032, 0.008, side_col, 6)
	)


func setup_stage1(bolt_count: int, vehicle_id: String = "V04") -> void:
	set_active_stage_3d(1)
	_select_s1_tire_kind(tire_kind_for_vehicle(vehicle_id))
	_s1_total_bolts = clampi(bolt_count, 2, MAX_BOLTS)
	_s1_next_idx = 0
	_s1_wrench_spin_vel = 0.0
	_s1_wrench_lift = 0.0
	_s1_wheel_jolt = 0.0
	_s1_error_shake = 0.0
	_s1_any_nut_flying = false

	var orbit_r: float = 0.132
	_s1_studs_mm.visible_instance_count = _s1_total_bolts
	for i: int in MAX_BOLTS:
		var nut: MeshInstance3D = _s1_nut_nodes[i]
		var ring: MeshInstance3D = _s1_ring_nodes[i]
		_s1_nut_flying[i] = false
		_s1_nut_fly_t[i] = 0.0

		if i < _s1_total_bolts:
			var ang: float = -PI * 0.5 + TAU * float(i) / float(_s1_total_bolts)
			var local_p := Vector3(cos(ang) * orbit_r, 0.036, sin(ang) * orbit_r)
			_s1_stud_local_pos[i] = local_p
			_s1_studs_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, local_p))
			nut.visible = true
			nut.position = local_p + Vector3(0.0, 0.004, 0.0)
			nut.rotation = Vector3.ZERO
			nut.scale = Vector3.ONE
			ring.position = local_p + Vector3(0.0, 0.006, 0.0)
			_s1_nut_start_pos[i] = nut.position
		else:
			nut.visible = false
			ring.visible = false

	_refresh_stage1_nut_materials(false)
	if _s1_total_bolts > 0:
		_s1_wrench_target_pos = _s1_stud_local_pos[0]
		_s1_wrench_pivot.position = _s1_wrench_target_pos
		_s1_wrench_pivot.visible = true


func trigger_stage1_unscrew(idx: int, new_next_idx: int) -> void:
	if idx >= 0 and idx < _s1_total_bolts:
		_s1_nut_flying[idx] = true
		_s1_nut_fly_t[idx] = 0.001
		_s1_any_nut_flying = true
		_s1_nut_start_pos[idx] = _s1_stud_local_pos[idx] + Vector3(0.0, 0.004, 0.0)
		_s1_ring_nodes[idx].visible = false
		_s1_wrench_pivot.position = _s1_stud_local_pos[idx]
	_s1_next_idx = new_next_idx
	_s1_wrench_spin_vel = 26.0
	_s1_wrench_lift = 0.045
	_s1_wheel_jolt = 1.0
	_s1_error_shake = 0.0
	if _s1_next_idx < _s1_total_bolts:
		_s1_wrench_target_pos = _s1_stud_local_pos[_s1_next_idx]
	else:
		_s1_wrench_pivot.visible = false
	_refresh_stage1_nut_materials(false)


func trigger_stage1_error() -> void:
	_s1_error_shake = 0.25
	_s1_wheel_jolt = 0.8
	_refresh_stage1_nut_materials(true)


func _refresh_stage1_nut_materials(is_error: bool) -> void:
	for i: int in _s1_total_bolts:
		if _s1_nut_flying[i]:
			_s1_ring_nodes[i].visible = false
			continue
		var nut: MeshInstance3D = _s1_nut_nodes[i]
		var ring: MeshInstance3D = _s1_ring_nodes[i]
		if i == _s1_next_idx:
			nut.mesh = _s1_mesh_nut_error if is_error else _s1_mesh_nut_gold
			ring.visible = true
		else:
			nut.mesh = _s1_mesh_nut_chrome
			ring.visible = false


func get_stage1_bolt_screen_pos(idx: int) -> Vector2:
	if camera == null or _s1_wheel_pivot == null or idx < 0 or idx >= _s1_stud_local_pos.size():
		return Vector2.ZERO
	return camera.unproject_position(_s1_wheel_pivot.to_global(_s1_stud_local_pos[idx] + Vector3(0.0, 0.02, 0.0)))


# =============================================================================
# STAGE 2: 3D GOSOK, LEM & ALAT PRES VULKANISIR KARET TAMBAL BAN
# =============================================================================

func _build_stage2_rig() -> void:
	_stage2_group = Node3D.new()
	_stage2_group.name = "Stage2Group3D"
	add_child(_stage2_group)

	_s2_tire_root = Node3D.new()
	_s2_tire_root.name = "PuncturedTireRoot3D"
	_stage2_group.add_child(_s2_tire_root)

	# Bayangan kontak halus di bawah landasan pres ban Stage 2
	var s2_shadow := MeshInstance3D.new()
	s2_shadow.mesh = MeshFactory.get_shadow_disc(20, 0.52, 0.40)
	s2_shadow.material_override = Palette.mat_unshaded_alpha()
	s2_shadow.position = Vector3(0.0, 0.015, 0.03)
	s2_shadow.scale = Vector3(1.15, 1.0, 0.55)
	_s2_tire_root.add_child(s2_shadow)

	# Genangan air sabun bening di sekitar lubang paku bocor agar gelembung udara tampak nyata!
	var soap_ring := MeshInstance3D.new()
	soap_ring.mesh = MeshFactory.get_glow_disc(20, 0.080, Color("BCE8F5"), 0.50)
	soap_ring.material_override = Palette.mat_unshaded_alpha()
	soap_ring.position = Vector3(0.0, 0.167, 0.04)
	soap_ring.rotation_degrees = Vector3(-90.0, 0.0, 0.0)
	_s2_tire_root.add_child(soap_ring)

	# Landasan Paron Besi & Tiang Gawang Alat Pres C-Clamp (dipakai bersama oleh semua jenis ban)
	var anvil_frame := MeshInstance3D.new()
	anvil_frame.name = "AnvilFrameMesh3D"
	anvil_frame.mesh = MeshFactory.get_or_build("wb_s2_anvil_frame_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, 0.02)), Vector3(1.04, 0.06, 0.42), 0.014, Palette.STEEL_GRAY)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.52, 0.24, -0.06)), Vector3(0.06, 0.46, 0.08), Palette.DARK_BROWN)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.52, 0.24, -0.06)), Vector3(0.06, 0.46, 0.08), Palette.DARK_BROWN)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.45, -0.03)), Vector3(1.12, 0.05, 0.12), 0.012, Palette.STEEL_GRAY)
	)
	anvil_frame.material_override = Palette.mat_metal()
	_s2_tire_root.add_child(anvil_frame)

	_ensure_s2_variant("car")
	_select_s2_tire_kind("car")

	# Lapisan Zona Hijau (Olesan Lem Karet Aman) & Zona Emas (Inti Sempurna) pas di rib tengah ban 3D
	_s2_green_zone_mesh = MeshInstance3D.new()
	_s2_green_zone_mesh.name = "GlueGreenZone3D"
	_s2_green_zone_mesh.mesh = MeshFactory.get_or_build("wb_s2_green_zone_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(1.0, 0.008, 0.112), 0.003, Palette.UI_EMERALD)
	)
	_s2_green_zone_mesh.material_override = Palette.mat_matte()
	_s2_green_zone_mesh.position = Vector3(0.0, 0.160, 0.04)
	_s2_tire_root.add_child(_s2_green_zone_mesh)

	_s2_gold_zone_mesh = MeshInstance3D.new()
	_s2_gold_zone_mesh.name = "GlueGoldZone3D"
	_s2_gold_zone_mesh.mesh = MeshFactory.get_or_build("wb_s2_gold_zone_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(1.0, 0.010, 0.116), 0.003, Palette.ACCENT_GOLD)
	)
	_s2_gold_zone_mesh.material_override = Palette.mat_lamp()
	_s2_gold_zone_mesh.position = Vector3(0.0, 0.161, 0.04)
	_s2_tire_root.add_child(_s2_gold_zone_mesh)

	# Gelembung Udara Bocor 3D yang naik dari lubang ban (1 MultiMesh = 1 draw call!)
	var bubble_mesh: ArrayMesh = MeshFactory.get_or_build("wb_s2_bubble", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.018, 0.018, 0.018), Color(0.88, 0.96, 1.0, 0.65))
	)
	_s2_bubbles_mm = MultiMesh.new()
	_s2_bubbles_mm.transform_format = MultiMesh.TRANSFORM_3D
	_s2_bubbles_mm.mesh = bubble_mesh
	_s2_bubbles_mm.instance_count = BUBBLE_COUNT
	_s2_bubbles_mm_inst = MultiMeshInstance3D.new()
	_s2_bubbles_mm_inst.name = "AirBubblesMultiMesh3D"
	_s2_bubbles_mm_inst.multimesh = _s2_bubbles_mm
	_s2_bubbles_mm_inst.material_override = Palette.mat_unshaded_alpha()
	_s2_tire_root.add_child(_s2_bubbles_mm_inst)

	# Kereta Geser Alat Pres Vulkanisir & Karet Tambal 3D
	_s2_press_carriage = Node3D.new()
	_s2_press_carriage.name = "PressCarriage3D"
	_s2_press_carriage.position = Vector3(0.0, 0.34, 0.04)
	_stage2_group.add_child(_s2_press_carriage)

	var carriage_block := MeshInstance3D.new()
	carriage_block.mesh = MeshFactory.get_or_build("wb_s2_carriage", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.10, -0.05)), Vector3(0.14, 0.08, 0.16), 0.014, Palette.TERRACOTTA)
	)
	carriage_block.material_override = Palette.mat_metal()
	_s2_press_carriage.add_child(carriage_block)

	_s2_press_plunger = Node3D.new()
	_s2_press_plunger.name = "PressPlunger3D"
	_s2_press_carriage.add_child(_s2_press_plunger)

	var plunger_rod := MeshInstance3D.new()
	plunger_rod.mesh = MeshFactory.get_or_build("wb_s2_plunger_rod", func(b: MeshFactory.MeshBuilder) -> void:
		# Ulir sekrup pres + balok pemanas aluminium
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.06, 0.0)), 0.022, 0.022, 0.16, Palette.STEEL_GRAY, 10)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, 0.0)), Vector3(0.14, 0.036, 0.16), 0.008, Palette.CHROME_WARM)
	)
	plunger_rod.material_override = Palette.mat_metal()
	_s2_press_plunger.add_child(plunger_rod)

	_s2_press_wingnut = MeshInstance3D.new()
	_s2_press_wingnut.mesh = MeshFactory.get_or_build("wb_s2_wingnut", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D.IDENTITY, 0.036, 0.036, 0.026, Palette.ACCENT_GOLD, 8)
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.16, 0.024, 0.028), 0.006, Palette.ACCENT_GOLD)
	)
	_s2_press_wingnut.material_override = Palette.mat_metal()
	_s2_press_wingnut.position = Vector3(0.0, 0.14, 0.0)
	_s2_press_plunger.add_child(_s2_press_wingnut)

	# Karet Tambal Ban 3D (pinggiran oranye vulkanisir + inti karet hitam + jarum bidik tengah) di bawah sepatu pres
	_s2_patch_mesh = MeshInstance3D.new()
	_s2_patch_mesh.mesh = MeshFactory.get_or_build("wb_s2_rubber_patch", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.044, 0.0)), Vector3(0.15, 0.016, 0.17), 0.006, Color("E87E2E"))
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.048, 0.0)), Vector3(0.11, 0.016, 0.13), 0.004, Palette.RUBBER_DARK)
		# Penunjuk bidik tengah vertikal di bagian depan karet tambal agar mudah dipaskan dengan lubang bocor 3D
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.055, 0.088)), Vector3(0.014, 0.052, 0.014), Palette.FLOUR_WHITE)
	)
	_s2_patch_mesh.material_override = Palette.mat_matte()
	_s2_press_plunger.add_child(_s2_patch_mesh)


func _ensure_s2_variant(kind: String) -> MeshInstance3D:
	if _s2_tire_variants.has(kind):
		return _s2_tire_variants[kind] as MeshInstance3D
	var mi := MeshInstance3D.new()
	mi.name = "TireSectionMesh3D_" + kind
	mi.material_override = Palette.mat_matte()
	mi.visible = false
	var tire_main := Color("2A2E33")
	var tire_sheen := Color("3A4048")
	var tire_groove := Color("171A1E")
	var zc: float = 0.04

	match kind:
		"bike":
			mi.mesh = MeshFactory.get_or_build("wb_s2_tire_bike_v1", func(b: MeshFactory.MeshBuilder) -> void:
				var skinwall := Color("C4A373")
				var prof := PackedVector2Array([
					Vector2(zc - 0.068, 0.058), Vector2(zc - 0.078, 0.088),
					Vector2(zc - 0.076, 0.122), Vector2(zc - 0.060, 0.149),
					Vector2(zc - 0.040, 0.158), Vector2(zc - 0.035, 0.149),
					Vector2(zc - 0.026, 0.149), Vector2(zc - 0.022, 0.158),
					Vector2(zc + 0.022, 0.158), Vector2(zc + 0.026, 0.149),
					Vector2(zc + 0.035, 0.149), Vector2(zc + 0.040, 0.158),
					Vector2(zc + 0.060, 0.149), Vector2(zc + 0.076, 0.122),
					Vector2(zc + 0.078, 0.088), Vector2(zc + 0.068, 0.058),
				])
				var cols := PackedColorArray([
					skinwall, skinwall, tire_main, tire_main,
					tire_groove, tire_groove, tire_groove,
					tire_main,
					tire_groove, tire_groove, tire_groove,
					tire_main, tire_main, skinwall, skinwall,
				])
				_append_extruded_tire_x(b, -0.49, 0.49, prof, cols, tire_main, Color("8C7657"))
				for t_i: int in 18:
					var tx: float = -0.45 + float(t_i) * 0.053
					b.add_box(Transform3D(Basis(Vector3.UP, 0.42), Vector3(tx, 0.155, zc - 0.048)), Vector3(0.008, 0.002, 0.022), tire_groove)
					b.add_box(Transform3D(Basis(Vector3.UP, -0.42), Vector3(tx, 0.155, zc + 0.048)), Vector3(0.008, 0.002, 0.022), tire_groove)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1645, zc)), 0.028, 0.034, 0.010, Color("1A1C1F"), 16)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1665, zc)), 0.015, 0.015, 0.010, Color("0A0B0D"), 14)
			)
		"moto":
			mi.mesh = MeshFactory.get_or_build("wb_s2_tire_moto_v1", func(b: MeshFactory.MeshBuilder) -> void:
				var prof := PackedVector2Array([
					Vector2(zc - 0.106, 0.058), Vector2(zc - 0.120, 0.088),
					Vector2(zc - 0.118, 0.122), Vector2(zc - 0.098, 0.147),
					Vector2(zc - 0.068, 0.156), Vector2(zc - 0.062, 0.144),
					Vector2(zc - 0.050, 0.144), Vector2(zc - 0.045, 0.158),
					Vector2(zc + 0.045, 0.158), Vector2(zc + 0.050, 0.144),
					Vector2(zc + 0.062, 0.144), Vector2(zc + 0.068, 0.156),
					Vector2(zc + 0.098, 0.147), Vector2(zc + 0.118, 0.122),
					Vector2(zc + 0.120, 0.088), Vector2(zc + 0.106, 0.058),
				])
				var cols := PackedColorArray([
					tire_main, tire_sheen, tire_main, tire_sheen,
					tire_groove, tire_groove, tire_groove,
					tire_main,
					tire_groove, tire_groove, tire_groove,
					tire_sheen, tire_main, tire_sheen, tire_main,
				])
				_append_extruded_tire_x(b, -0.49, 0.49, prof, cols, tire_main, Color("4A5058"))
				for t_i: int in 14:
					var tx: float = -0.45 + float(t_i) * 0.069
					b.add_box(Transform3D(Basis(Vector3.UP, 0.56), Vector3(tx, 0.155, zc - 0.082)), Vector3(0.009, 0.002, 0.040), tire_groove)
					b.add_box(Transform3D(Basis(Vector3.UP, -0.56), Vector3(tx, 0.155, zc + 0.082)), Vector3(0.009, 0.002, 0.040), tire_groove)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1645, zc)), 0.032, 0.038, 0.010, Color("1A1C1F"), 16)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1665, zc)), 0.017, 0.017, 0.010, Color("0A0B0D"), 14)
			)
		"truck":
			mi.mesh = MeshFactory.get_or_build("wb_s2_tire_truck_v1", func(b: MeshFactory.MeshBuilder) -> void:
				var tk_main := Color("24272B")
				var tk_sheen := Color("343940")
				var tk_groove := Color("141619")
				var prof := PackedVector2Array([
					Vector2(zc - 0.194, 0.058), Vector2(zc - 0.204, 0.088),
					Vector2(zc - 0.204, 0.128), Vector2(zc - 0.194, 0.152),
					Vector2(zc - 0.146, 0.158), Vector2(zc - 0.140, 0.140),
					Vector2(zc - 0.122, 0.140), Vector2(zc - 0.116, 0.158),
					Vector2(zc - 0.084, 0.158), Vector2(zc - 0.078, 0.140),
					Vector2(zc - 0.062, 0.140), Vector2(zc - 0.056, 0.158),
					Vector2(zc + 0.056, 0.158), Vector2(zc + 0.062, 0.140),
					Vector2(zc + 0.078, 0.140), Vector2(zc + 0.084, 0.158),
					Vector2(zc + 0.116, 0.158), Vector2(zc + 0.122, 0.140),
					Vector2(zc + 0.140, 0.140), Vector2(zc + 0.146, 0.158),
					Vector2(zc + 0.194, 0.152), Vector2(zc + 0.204, 0.128),
					Vector2(zc + 0.204, 0.088), Vector2(zc + 0.194, 0.058),
				])
				var cols := PackedColorArray([
					tk_main, tk_sheen, tk_main, tk_sheen,
					tk_groove, tk_groove, tk_groove, tk_main,
					tk_groove, tk_groove, tk_groove, tk_main,
					tk_groove, tk_groove, tk_groove, tk_main,
					tk_groove, tk_groove, tk_groove,
					tk_sheen, tk_main, tk_sheen, tk_main,
				])
				_append_extruded_tire_x(b, -0.49, 0.49, prof, cols, tk_main, Color("4A5058"))
				for t_i: int in 14:
					var tx: float = -0.45 + float(t_i) * 0.069
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(tx, 0.156, zc - 0.170)), Vector3(0.016, 0.003, 0.044), tk_groove)
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(tx, 0.156, zc + 0.170)), Vector3(0.016, 0.003, 0.044), tk_groove)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1645, zc)), 0.040, 0.046, 0.010, Color("1A1C1F"), 18)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1665, zc)), 0.022, 0.022, 0.010, Color("0A0B0D"), 14)
			)
		_:
			mi.mesh = MeshFactory.get_or_build("wb_s2_tire_car_v2", func(b: MeshFactory.MeshBuilder) -> void:
				var prof_zy := PackedVector2Array([
					Vector2(zc - 0.150, 0.058), Vector2(zc - 0.166, 0.084),
					Vector2(zc - 0.168, 0.118), Vector2(zc - 0.154, 0.144),
					Vector2(zc - 0.132, 0.155), Vector2(zc - 0.084, 0.158),
					Vector2(zc - 0.078, 0.143), Vector2(zc - 0.062, 0.143),
					Vector2(zc - 0.056, 0.158), Vector2(zc + 0.056, 0.158),
					Vector2(zc + 0.062, 0.143), Vector2(zc + 0.078, 0.143),
					Vector2(zc + 0.084, 0.158), Vector2(zc + 0.132, 0.155),
					Vector2(zc + 0.154, 0.144), Vector2(zc + 0.168, 0.118),
					Vector2(zc + 0.166, 0.084), Vector2(zc + 0.150, 0.058),
				])
				var prof_cols := PackedColorArray([
					tire_main, tire_sheen, tire_main, tire_sheen, tire_main,
					tire_groove, tire_groove, tire_groove, tire_main,
					tire_groove, tire_groove, tire_groove,
					tire_main, tire_sheen, tire_main, tire_sheen, tire_main,
				])
				_append_extruded_tire_x(b, -0.49, 0.49, prof_zy, prof_cols, tire_main, Color("4A5058"))
				for t_i: int in 14:
					var tx: float = -0.45 + float(t_i) * 0.069
					b.add_box(Transform3D(Basis(Vector3.UP, 0.34), Vector3(tx, 0.1565, zc - 0.112)), Vector3(0.010, 0.003, 0.050), tire_groove)
					b.add_box(Transform3D(Basis(Vector3.UP, -0.34), Vector3(tx, 0.1565, zc + 0.112)), Vector3(0.010, 0.003, 0.050), tire_groove)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1645, zc)), 0.036, 0.042, 0.010, Color("1A1C1F"), 18)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.1665, zc)), 0.019, 0.019, 0.010, Color("0A0B0D"), 14)
			)

	_s2_tire_root.add_child(mi)
	_s2_tire_variants[kind] = mi
	return mi


func _select_s2_tire_kind(kind: String) -> void:
	_active_tire_kind = kind
	var active_mi: MeshInstance3D = _ensure_s2_variant(kind)
	for k: String in _s2_tire_variants.keys():
		var m: MeshInstance3D = _s2_tire_variants[k] as MeshInstance3D
		if m != null:
			m.visible = (m == active_mi)
	var z_sc: float = 1.0
	match kind:
		"bike": z_sc = 0.50
		"moto": z_sc = 0.80
		"truck": z_sc = 1.00
	if _s2_green_zone_mesh != null:
		_s2_green_zone_mesh.scale.z = z_sc
	if _s2_gold_zone_mesh != null:
		_s2_gold_zone_mesh.scale.z = z_sc


func setup_stage2(green_half_norm: float, gold_half_norm: float, vehicle_id: String = "V04") -> void:
	set_active_stage_3d(2)
	_select_s2_tire_kind(tire_kind_for_vehicle(vehicle_id))
	_s2_green_half = green_half_norm
	_s2_gold_half = gold_half_norm
	_s2_cursor_norm = 0.08
	_s2_press_down_amount = 0.0
	_s2_is_frozen = false

	var span_w: float = 0.88
	_s2_green_zone_mesh.scale.x = maxf(0.08, (_s2_green_half * 2.0) * span_w)
	_s2_gold_zone_mesh.scale.x = maxf(0.03, (_s2_gold_half * 2.0) * span_w)


func update_stage2_state(cursor_norm: float, is_frozen: bool) -> void:
	_s2_cursor_norm = cursor_norm
	_s2_is_frozen = is_frozen


# =============================================================================
# STAGE 3: 3D POMPA ANGIN KOMPRESOR, BAN MENGEMBANG FISIK & TIANG MANOMETER 3D
# =============================================================================

func _build_stage3_rig() -> void:
	_stage3_group = Node3D.new()
	_stage3_group.name = "Stage3Group3D"
	add_child(_stage3_group)

	# 1. Roda Berdiri di Sisi Kiri Meja Kerja (x = -0.25) + bayangan kontak roda & manometer (digabung 1 draw call)
	var s3_shadows := MeshInstance3D.new()
	s3_shadows.name = "Stage3StaticShadows"
	s3_shadows.mesh = MeshFactory.get_or_build("wb_s3_shadows_batched", func(b: MeshFactory.MeshBuilder) -> void:
		var wheel_sh_xf := Transform3D(Basis.from_scale(Vector3(1.15, 1.0, 0.65)), Vector3(-0.25, 0.015, 0.04))
		b.add_shadow_disc(wheel_sh_xf, 18, 0.28, 0.44)
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.30, 0.015, 0.06)), 16, 0.28, 0.40)
	)
	s3_shadows.material_override = Palette.mat_unshaded_alpha()
	_stage3_group.add_child(s3_shadows)

	_s3_wheel_root = Node3D.new()
	_s3_wheel_root.name = "StandingWheelRoot3D"
	_s3_wheel_root.position = Vector3(-0.25, 0.01, 0.04)
	_s3_wheel_root.rotation_degrees = Vector3(0.0, 12.0, 0.0)
	_stage3_group.add_child(_s3_wheel_root)

	# Pivot Deformasi Ban Karet (titik tumpu di lantai y=0 agar saat kempes ban gepeng ke lantai!)
	_s3_tire_deform_pivot = Node3D.new()
	_s3_tire_deform_pivot.name = "TireDeformPivot3D"
	_s3_wheel_root.add_child(_s3_tire_deform_pivot)

	# Pivot Velg Logam Kaku (ikut naik-turun bersama pusat ban, tetapi TIDAK ikut gepeng!)
	_s3_rim_rigid_pivot = Node3D.new()
	_s3_rim_rigid_pivot.name = "RigidRimPivot3D"
	_s3_rim_rigid_pivot.position = Vector3(0.0, 0.25, 0.0)
	_s3_wheel_root.add_child(_s3_rim_rigid_pivot)

	_s3_valve_anchor = Node3D.new()
	_s3_valve_anchor.position = Vector3(0.135, -0.058, 0.05)
	_s3_rim_rigid_pivot.add_child(_s3_valve_anchor)

	_ensure_s3_variant("car")
	_select_s3_tire_kind("car")

	# 2. Selang Kompresor Oranye 3D (10 segmen silinder sambung-menyambung dalam 1 MultiMesh = 1 draw call!)
	var hose_seg_mesh: ArrayMesh = MeshFactory.get_or_build("wb_s3_hose_seg", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.018, 0.018, 0.068, Palette.TERRACOTTA, 8)
	)
	_s3_hose_mm = MultiMesh.new()
	_s3_hose_mm.transform_format = MultiMesh.TRANSFORM_3D
	_s3_hose_mm.mesh = hose_seg_mesh
	_s3_hose_mm.instance_count = HOSE_SEGMENTS
	_s3_hose_mm_inst = MultiMeshInstance3D.new()
	_s3_hose_mm_inst.name = "HoseMultiMesh3D"
	_s3_hose_mm_inst.multimesh = _s3_hose_mm
	_s3_hose_mm_inst.material_override = Palette.mat_matte()
	_stage3_group.add_child(_s3_hose_mm_inst)

	# 3. Pompa Angin Berdiri 3D Interaktif + Manometer Analog 3D di Sisi Kanan (x = +0.32)
	_s3_pump_root = Node3D.new()
	_s3_pump_root.name = "AirPumpTower3D"
	_s3_pump_root.position = Vector3(0.32, 0.01, 0.04)
	_s3_pump_root.rotation_degrees = Vector3(0.0, -14.0, 0.0)
	_stage3_group.add_child(_s3_pump_root)

	# Badan Tabung Pompa Angin + Pedal Pijakan Besi
	var pump_body := MeshInstance3D.new()
	pump_body.name = "AirPumpBarrelMesh3D"
	pump_body.mesh = MeshFactory.get_or_build("wb_s3_air_pump_barrel_v2", func(b: MeshFactory.MeshBuilder) -> void:
		# Pijakan pedal kiri-kanan & pelat dasar baja berat
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.022, 0.0)), Vector3(0.32, 0.040, 0.18), 0.014, Palette.DARK_BROWN)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.12, 0.042, 0.0)), Vector3(0.08, 0.014, 0.13), 0.005, Palette.STEEL_GRAY)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.12, 0.042, 0.0)), Vector3(0.08, 0.014, 0.13), 0.005, Palette.STEEL_GRAY)
		# Silinder tabung pompa merah-terakota berkilau + cincin kuningan atas-bawah
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.055, 0.0)), 0.082, 0.086, 0.036, Palette.ACCENT_GOLD, 14)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.225, 0.0)), 0.068, 0.072, 0.32, Palette.TENT_BAJA_RED, 16)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.388, 0.0)), 0.078, 0.078, 0.032, Palette.ACCENT_GOLD, 14)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.410, 0.0)), 0.042, 0.048, 0.028, Palette.DARK_BROWN, 12)
		# Sambungan kuningan keluar selang angin di sisi kiri bawah tabung
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.085, 0.075, 0.04)), 0.022, 0.022, 0.06, Palette.ACCENT_GOLD, 8)
	)
	pump_body.material_override = Palette.mat_matte()
	_s3_pump_root.add_child(pump_body)

	# Gagang T Pompa & Batang Piston Krom 3D yang Tertekan Turun Setiap Kali Diketuk!
	_s3_pump_handle_pivot = Node3D.new()
	_s3_pump_handle_pivot.name = "PumpHandlePivot3D"
	_s3_pump_handle_pivot.position = Vector3(0.0, 0.56, 0.0)
	_s3_pump_root.add_child(_s3_pump_handle_pivot)

	var piston_rod := MeshInstance3D.new()
	piston_rod.mesh = MeshFactory.get_or_build("wb_s3_piston_rod_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.10, 0.0)), 0.018, 0.018, 0.24, Palette.CHROME_WARM, 10)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.0)), Vector3(0.034, 0.032, 0.034), Palette.DARK_BROWN)
	)
	piston_rod.material_override = Palette.mat_metal()
	_s3_pump_handle_pivot.add_child(piston_rod)

	var t_handle := MeshInstance3D.new()
	t_handle.mesh = MeshFactory.get_or_build("wb_s3_t_handle_v2", func(b: MeshFactory.MeshBuilder) -> void:
		# Palang gagang T kuning keemasan tebal + genggaman karet gelap di kiri & kanan agar mengundang untuk diketuk!
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.028, 0.0)), 0.028, 0.028, 0.28, Palette.ACCENT_GOLD, 12)
		b.add_capsule(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.115, 0.028, 0.0)), 0.033, 0.11, Palette.DARK_BROWN)
		b.add_capsule(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.115, 0.028, 0.0)), 0.033, 0.11, Palette.DARK_BROWN)
	)
	t_handle.material_override = Palette.mat_matte()
	_s3_pump_handle_pivot.add_child(t_handle)

	# Manometer Analog PSI 3D terpasang manis di depan-kiri pompa menghadap jelas ke kamera
	var gauge_root := Node3D.new()
	gauge_root.name = "ManometerDial3D"
	gauge_root.position = Vector3(-0.155, 0.04, 0.16)
	gauge_root.rotation_degrees = Vector3(-26.0, 6.0, 0.0)
	_s3_pump_root.add_child(gauge_root)

	var gauge_body := MeshInstance3D.new()
	gauge_body.mesh = MeshFactory.get_or_build("wb_s3_gauge_tower_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.06, 0.0)), 0.026, 0.032, 0.12, Palette.DARK_BROWN, 10)
		var dial_xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.20, 0.0))
		b.add_cylinder(dial_xf, 0.148, 0.148, 0.048, Palette.DARK_BROWN, 20)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.20, 0.008)), 0.136, 0.136, 0.044, Palette.ACCENT_GOLD, 20)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.20, 0.018)), 0.118, 0.118, 0.036, Palette.FLOUR_WHITE, 20)
		for t_i: int in 7:
			var ang: float = PI * 1.25 - (float(t_i) / 6.0) * PI * 1.5
			var tp := Vector3(cos(ang) * 0.092, 0.20 + sin(ang) * 0.092, 0.038)
			var col: Color = Palette.UI_CORAL if t_i >= 5 else Palette.DARK_BROWN
			b.add_box(Transform3D(Basis(Vector3.BACK, ang), tp), Vector3(0.020, 0.010, 0.008), col)
	)
	gauge_body.material_override = Palette.mat_matte()
	gauge_root.add_child(gauge_body)

	# Penanda Busur Zona Hijau Ideal 3D pada Manometer
	_s3_gauge_green_arc = MeshInstance3D.new()
	_s3_gauge_green_arc.mesh = MeshFactory.get_or_build("wb_s3_green_marker_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.036, 0.062, 0.010), 0.004, Palette.UI_EMERALD)
	)
	_s3_gauge_green_arc.material_override = Palette.mat_matte()
	gauge_root.add_child(_s3_gauge_green_arc)

	# Jarum Penunjuk Manometer 3D yang Berputar Real-Time
	_s3_gauge_needle = Node3D.new()
	_s3_gauge_needle.name = "GaugeNeedlePivot3D"
	_s3_gauge_needle.position = Vector3(0.0, 0.20, 0.042)
	gauge_root.add_child(_s3_gauge_needle)

	var needle_mi := MeshInstance3D.new()
	needle_mi.mesh = MeshFactory.get_or_build("wb_s3_needle_mesh_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.018, 0.018, 0.016, Palette.DARK_BROWN, 10)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.042, 0.0, 0.0)), Vector3(0.084, 0.012, 0.008), Palette.UI_CORAL)
	)
	needle_mi.material_override = Palette.mat_matte()
	_s3_gauge_needle.add_child(needle_mi)

	# Gumpalan Asap Ledakan 3D (1 MultiMesh = 1 draw call saat meledak, hidden saat aman)
	var puff_mesh: ArrayMesh = MeshFactory.get_or_build("wb_s3_smoke_puff", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.065, 0.065, 0.065), Color(0.28, 0.24, 0.22, 0.78))
	)
	_s3_smoke_mm = MultiMesh.new()
	_s3_smoke_mm.transform_format = MultiMesh.TRANSFORM_3D
	_s3_smoke_mm.mesh = puff_mesh
	_s3_smoke_mm.instance_count = SMOKE_PUFF_COUNT
	_s3_smoke_mm_inst = MultiMeshInstance3D.new()
	_s3_smoke_mm_inst.name = "SmokePuffsMultiMesh3D"
	_s3_smoke_mm_inst.multimesh = _s3_smoke_mm
	_s3_smoke_mm_inst.material_override = Palette.mat_unshaded_alpha()
	_s3_smoke_mm_inst.visible = false
	_stage3_group.add_child(_s3_smoke_mm_inst)


func _ensure_s3_variant(kind: String) -> void:
	if _s3_tire_variants.has(kind) and _s3_rim_variants.has(kind):
		return
	var tire_main := Color("2A2E33")
	var tire_sheen := Color("3A4048")
	var tire_groove := Color("181B1F")
	var rot_x_tire := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.25, 0.0))
	var rot_x := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)

	var tire_mi := MeshInstance3D.new()
	tire_mi.name = "DeformableTire_" + kind
	tire_mi.material_override = Palette.mat_matte()
	tire_mi.visible = false

	var rim_mi := MeshInstance3D.new()
	rim_mi.name = "RigidRim_" + kind
	rim_mi.material_override = Palette.mat_metal()
	rim_mi.visible = false

	match kind:
		"bike":
			tire_mi.mesh = MeshFactory.get_or_build("wb_s3_tire_bike_v1", func(b: MeshFactory.MeshBuilder) -> void:
				_append_bike_tire_lathe(b, rot_x_tire, 0.214, 0.262, 0.028, 36, tire_main, Color("C4A373"), tire_groove)
			)
			rim_mi.mesh = MeshFactory.get_or_build("wb_s3_rim_bike_v1", func(b: MeshFactory.MeshBuilder) -> void:
				_append_alloy_rim_lathe(b, rot_x, 0.200, 0.218, 0.024, 36, Color("E3E8EE"), Color("9AA3AC"))
				# 16 jari-jari kawat krom halus khas roda sepeda onthel!
				for sp_i: int in 16:
					var sa: float = TAU * float(sp_i) / 16.0
					var p := Vector3(cos(sa) * 0.112, sin(sa) * 0.112, 0.0)
					b.add_cylinder(Transform3D(Basis(Vector3.BACK, sa - PI * 0.5), p), 0.0032, 0.0032, 0.184, Color("E3E8EE"), 6)
				b.add_cylinder(rot_x, 0.028, 0.028, 0.036, Color("848D96"), 20)
				b.add_cylinder(rot_x, 0.015, 0.015, 0.044, Color("4A525B"), 14)
				# Pentil tipis sepeda pada bibir velg dalam
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -PI * 0.38), Vector3(0.182, -0.073, 0.016)), 0.006, 0.006, 0.048, Palette.ACCENT_GOLD, 8)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.160, -0.064, 0.025)), Vector3(0.015, 0.015, 0.015), Palette.GOLD_CRUST)
			)
		"moto":
			tire_mi.mesh = MeshFactory.get_or_build("wb_s3_tire_moto_v1", func(b: MeshFactory.MeshBuilder) -> void:
				_append_motorcycle_tire_lathe(b, rot_x_tire, 0.168, 0.258, 0.044, 36, tire_main, tire_sheen, tire_groove)
				for sipe_i: int in 20:
					var ang: float = TAU * float(sipe_i) / 20.0
					var p_top := Vector3(cos(ang) * 0.252, 0.25 + sin(ang) * 0.252, 0.0)
					b.add_box(Transform3D(Basis(Vector3.BACK, ang) * Basis(Vector3.RIGHT, 0.36), p_top), Vector3(0.002, 0.005, 0.036), tire_groove)
			)
			rim_mi.mesh = MeshFactory.get_or_build("wb_s3_rim_moto_v1", func(b: MeshFactory.MeshBuilder) -> void:
				var dark_rim := Color("2E343B")
				var rim_lip := Color("DCE2E8")
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, -0.010)), 0.104, 0.104, 0.014, Color("9AA3AC"), 32)
				_append_alloy_rim_lathe(b, rot_x, 0.152, 0.174, 0.040, 36, rim_lip, dark_rim)
				# 6 palang sport motor hitam ramping dengan aksen perak
				for sp_i: int in 6:
					var sa: float = TAU * float(sp_i) / 6.0 + 0.26
					var sp_b := Basis(Vector3.BACK, sa)
					b.add_rounded_slab(Transform3D(sp_b, Vector3(cos(sa) * 0.098, sin(sa) * 0.098, 0.024)), Vector3(0.114, 0.018, 0.012), 0.005, dark_rim)
					b.add_rounded_slab(Transform3D(sp_b, Vector3(cos(sa) * 0.102, sin(sa) * 0.102, 0.031)), Vector3(0.096, 0.007, 0.004), 0.002, rim_lip)
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.022)), 0.046, 0.048, 0.022, dark_rim, 22)
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.032)), 0.020, 0.022, 0.012, Color("D94B3D"), 18)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.140, -0.056, 0.028)), Vector3(0.013, 0.013, 0.014), Color("2A2E33"))
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -PI * 0.36), Vector3(0.144, -0.058, 0.036)), 0.009, 0.009, 0.036, Palette.ACCENT_GOLD, 10)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.148, -0.060, 0.040)), Vector3(0.017, 0.017, 0.017), Palette.GOLD_CRUST)
			)
		"truck":
			tire_mi.mesh = MeshFactory.get_or_build("wb_s3_tire_truck_v1", func(b: MeshFactory.MeshBuilder) -> void:
				_append_truck_tire_lathe(b, rot_x_tire, 0.128, 0.266, 0.095, 36, Color("24272B"), Color("343940"), Color("15171A"))
				for sipe_i: int in 20:
					var ang: float = TAU * float(sipe_i) / 20.0
					var p_top := Vector3(cos(ang) * 0.2645, 0.25 + sin(ang) * 0.2645, 0.0)
					b.add_box(Transform3D(Basis(Vector3.BACK, ang), p_top), Vector3(0.004, 0.010, 0.098), Color("15171A"))
			)
			rim_mi.mesh = MeshFactory.get_or_build("wb_s3_rim_truck_v1", func(b: MeshFactory.MeshBuilder) -> void:
				var steel_disc := Color("6E7884")
				var steel_lip := Color("9AA4B0")
				var hub_dark := Color("30353C")
				_append_alloy_rim_lathe(b, rot_x, 0.106, 0.136, 0.072, 36, steel_lip, Color("4D555E"))
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.036)), 0.122, 0.124, 0.022, steel_disc, 32)
				# 6 lubang ventilasi gelap khas velg kaleng truk engkel
				for hi: int in 6:
					var ha: float = TAU * float(hi) / 6.0 + 0.52
					b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(cos(ha) * 0.092, sin(ha) * 0.092, 0.048)), 0.015, 0.016, 0.006, Color("1A1D21"), 12)
				# Tromol as truk besar menonjol + 6 baut baja
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.056)), 0.046, 0.052, 0.034, hub_dark, 20)
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.074)), 0.034, 0.038, 0.008, steel_lip, 18)
				for ln_i: int in 6:
					var la: float = TAU * float(ln_i) / 6.0
					b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(cos(la) * 0.062, sin(la) * 0.062, 0.052)), 0.0075, 0.0075, 0.014, Color("D0D6DC"), 6)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.110, -0.048, 0.048)), Vector3(0.015, 0.015, 0.016), Color("24272B"))
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -PI * 0.36), Vector3(0.114, -0.050, 0.058)), 0.010, 0.010, 0.038, Palette.ACCENT_GOLD, 10)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.118, -0.052, 0.064)), Vector3(0.018, 0.018, 0.018), Palette.GOLD_CRUST)
			)
		_:
			tire_mi.mesh = MeshFactory.get_or_build("wb_s3_deform_tire_v3", func(b: MeshFactory.MeshBuilder) -> void:
				_append_realistic_tire_lathe(b, rot_x_tire, 0.148, 0.260, 0.068, 36, tire_main, tire_sheen, tire_groove)
				for sipe_i: int in 24:
					var ang: float = TAU * float(sipe_i) / 24.0
					var p_top := Vector3(cos(ang) * 0.2585, 0.25 + sin(ang) * 0.2585, 0.0)
					b.add_box(Transform3D(Basis(Vector3.BACK, ang) * Basis(Vector3.RIGHT, 0.14), p_top), Vector3(0.003, 0.007, 0.068), tire_groove)
			)
			rim_mi.mesh = MeshFactory.get_or_build("wb_s3_rigid_rim_v4", func(b: MeshFactory.MeshBuilder) -> void:
				var rim_lip := Color("DCE2E8")
				var rim_spoke := Color("C2CAD3")
				var rim_barrel := Color("636B74")
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, -0.012)), 0.132, 0.132, 0.020, Color("848D96"), 32)
				_append_alloy_rim_lathe(b, rot_x, 0.128, 0.156, 0.058, 36, rim_lip, rim_barrel)
				for sp_i: int in 5:
					var sa: float = TAU * float(sp_i) / 5.0 + 0.30
					var sp_b := Basis(Vector3.BACK, sa)
					b.add_rounded_slab(Transform3D(sp_b, Vector3(cos(sa) * 0.088, sin(sa) * 0.088, 0.042)), Vector3(0.098, 0.028, 0.016), 0.006, rim_spoke)
					b.add_rounded_slab(Transform3D(sp_b, Vector3(cos(sa) * 0.090, sin(sa) * 0.090, 0.050)), Vector3(0.082, 0.011, 0.006), 0.002, rim_lip)
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.036)), 0.058, 0.064, 0.028, Color("9AA3AC"), 24)
				for ln_i: int in 5:
					var la: float = TAU * float(ln_i) / 5.0 + 0.30 + PI * 0.2
					b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(cos(la) * 0.042, sin(la) * 0.042, 0.052)), 0.0075, 0.0075, 0.012, Color("E3E8EE"), 6)
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.048)), 0.024, 0.026, 0.018, Color("2D333B"), 18)
				b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.056)), 0.015, 0.016, 0.008, Palette.ACCENT_GOLD, 18)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.123, -0.050, 0.036)), Vector3(0.016, 0.016, 0.018), Color("2A2E33"))
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -PI * 0.36), Vector3(0.126, -0.053, 0.046)), 0.011, 0.011, 0.044, Palette.ACCENT_GOLD, 10)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.135, -0.058, 0.05)), Vector3(0.019, 0.019, 0.019), Palette.GOLD_CRUST)
			)

	_s3_tire_deform_pivot.add_child(tire_mi)
	_s3_rim_rigid_pivot.add_child(rim_mi)
	_s3_tire_variants[kind] = tire_mi
	_s3_rim_variants[kind] = rim_mi


func _select_s3_tire_kind(kind: String) -> void:
	_active_tire_kind = kind
	_ensure_s3_variant(kind)
	for k: String in _s3_tire_variants.keys():
		var t_mi: MeshInstance3D = _s3_tire_variants[k] as MeshInstance3D
		if t_mi != null:
			t_mi.visible = (k == kind)
	for k: String in _s3_rim_variants.keys():
		var r_mi: MeshInstance3D = _s3_rim_variants[k] as MeshInstance3D
		if r_mi != null:
			r_mi.visible = (k == kind)
	if _s3_valve_anchor != null:
		match kind:
			"bike":
				_s3_valve_anchor.position = Vector3(0.160, -0.064, 0.025)
			"moto":
				_s3_valve_anchor.position = Vector3(0.148, -0.060, 0.040)
			"truck":
				_s3_valve_anchor.position = Vector3(0.118, -0.052, 0.064)
			_:
				_s3_valve_anchor.position = Vector3(0.135, -0.058, 0.050)
	_s3_last_hose_end = Vector3(INF, INF, INF)


func setup_stage3(ideal_ratio: float, vehicle_id: String = "V04") -> void:
	set_active_stage_3d(3)
	_select_s3_tire_kind(tire_kind_for_vehicle(vehicle_id))
	_s3_ideal_ratio = clampf(ideal_ratio, 0.3, 0.9)
	_s3_psi_ratio = 0.0
	_s3_is_pumping = false
	_s3_is_exploded = false
	_s3_explode_t = 0.0
	_s3_stroke_impulse = 0.0
	_s3_hose_wave_energy = 0.0
	_s3_last_hose_end = Vector3(INF, INF, INF)
	_s3_hose_had_wave = true

	# Posisikan penanda hijau 3D pada sudut ideal manometer (pusat dial y = 0.20)
	var ideal_ang: float = PI * 1.25 - _s3_ideal_ratio * PI * 1.5
	_s3_gauge_green_arc.position = Vector3(cos(ideal_ang) * 0.088, 0.20 + sin(ideal_ang) * 0.088, 0.037)
	_s3_gauge_green_arc.rotation = Vector3(0.0, 0.0, ideal_ang)

	if _s3_smoke_mm_inst != null:
		_s3_smoke_mm_inst.visible = false


func trigger_stage3_pump_stroke() -> void:
	_s3_stroke_impulse = 1.0
	_s3_hose_wave_energy = 1.0


func get_stage3_pump_screen_pos() -> Vector2:
	if camera == null or _s3_pump_root == null:
		return Vector2.ZERO
	return camera.unproject_position(_s3_pump_root.global_position + Vector3(-0.02, 0.28, 0.04))


func update_stage3_state(psi_ratio: float, is_pumping: bool, is_exploded: bool) -> void:
	_s3_psi_ratio = clampf(psi_ratio, 0.0, 1.0)
	_s3_is_pumping = is_pumping
	if is_exploded and not _s3_is_exploded:
		_s3_explode_t = 0.001
	_s3_is_exploded = is_exploded


func set_active_stage_3d(stage_idx: int) -> void:
	_active_stage = stage_idx
	if _stage1_group != null:
		_stage1_group.visible = (stage_idx == 1)
	if _stage2_group != null:
		_stage2_group.visible = (stage_idx == 2)
	if _stage3_group != null:
		_stage3_group.visible = (stage_idx == 3)
	set_process(stage_idx >= 1 and stage_idx <= 3)


func _process(delta: float) -> void:
	_anim_t += delta

	# --- PROSES ANIMASI 3D TAHAP 1 (BUKA BAUT & KUNCI RODA PALANG) ---
	if _active_stage == 1 and _stage1_group != null and _stage1_group.visible:
		if _s1_wheel_jolt > 0.0:
			_s1_wheel_jolt = maxf(0.0, _s1_wheel_jolt - delta * 4.5)
		if _s1_error_shake > 0.0:
			_s1_error_shake = maxf(0.0, _s1_error_shake - delta)
			if _s1_error_shake <= 0.0:
				_refresh_stage1_nut_materials(false)

		var jolt_rot: float = sin(_anim_t * 50.0) * 2.2 * _s1_wheel_jolt
		_s1_wheel_pivot.rotation_degrees = Vector3(14.0, jolt_rot, 0.0)

		# Animasi kunci roda palang 3D bergerak & berputar membuka baut
		_s1_wrench_pivot.position = _s1_wrench_pivot.position.lerp(_s1_wrench_target_pos, clampf(delta * 16.0, 0.0, 1.0))
		if _s1_wrench_spin_vel > 0.1:
			_s1_wrench_mesh.rotate_y(-_s1_wrench_spin_vel * delta)
			_s1_wrench_spin_vel = maxf(0.0, _s1_wrench_spin_vel - delta * 65.0)
		if _s1_wrench_lift > 0.0:
			_s1_wrench_lift = maxf(0.0, _s1_wrench_lift - delta * 0.16)
		_s1_wrench_mesh.position.y = _s1_wrench_lift + sin(_anim_t * 5.0) * 0.005

		if _s1_error_shake > 0.0:
			_s1_wrench_mesh.rotation.z = sin(_anim_t * 60.0) * 0.22
		else:
			_s1_wrench_mesh.rotation.z = 0.0

		# Animasi cincin target & mur segi enam 3D yang berputar terbang ke nampan logam
		var tray_local_base := Vector3.ZERO
		if _s1_any_nut_flying:
			tray_local_base = _s1_wheel_pivot.to_local(_stage1_group.to_global(Vector3(0.42, 0.042, 0.08)))
		var still_flying: bool = false
		var s_pulse: float = 1.0 + sin(_anim_t * 7.0) * 0.10
		for i: int in _s1_total_bolts:
			if _s1_ring_nodes[i].visible:
				_s1_ring_nodes[i].rotate_y(-delta * 3.0)
				_s1_ring_nodes[i].scale = Vector3(s_pulse, 1.0, s_pulse)

			if _s1_nut_flying[i] and _s1_nut_fly_t[i] < 1.0:
				_s1_nut_fly_t[i] = minf(1.0, _s1_nut_fly_t[i] + delta * 2.8)
				var ft: float = _s1_nut_fly_t[i]
				if ft < 1.0:
					still_flying = true
				var nut: MeshInstance3D = _s1_nut_nodes[i]
				var slot_offset := Vector3(float(i % 2 - 0.5) * 0.08, 0.0, float(i / 2 - 1) * 0.08)
				var dest: Vector3 = tray_local_base + slot_offset
				var p: Vector3 = _s1_nut_start_pos[i].lerp(dest, ft)
				p.y += sin(ft * PI) * 0.24
				nut.position = p
				nut.rotate_y(-delta * 24.0)
				nut.rotation.x = sin(ft * PI) * 0.8
		_s1_any_nut_flying = still_flying

	# --- PROSES ANIMASI 3D TAHAP 2 (TAMBAL BAN & ALAT PRES VULKANISIR) ---
	elif _active_stage == 2 and _stage2_group != null and _stage2_group.visible:
		var target_x: float = (_s2_cursor_norm - 0.5) * 0.88
		_s2_press_carriage.position.x = target_x

		var target_drop: float = -0.115 if _s2_is_frozen else sin(_anim_t * 8.0) * 0.006
		_s2_press_down_amount = lerpf(_s2_press_down_amount, target_drop, clampf(delta * 18.0, 0.0, 1.0))
		_s2_press_plunger.position.y = _s2_press_down_amount
		_s2_press_wingnut.rotate_y(delta * (14.0 if _s2_is_frozen else 2.2))

		# Gelembung udara bocor 3D naik dari lubang paku (MultiMesh 1 draw call)
		for b_i: int in BUBBLE_COUNT:
			var phase: float = fmod(_anim_t * 1.4 + float(b_i) / float(BUBBLE_COUNT), 1.0)
			var angle: float = float(b_i) * 2.4 + _anim_t * 3.0
			var wobble: float = phase * 0.045
			var pos := Vector3(cos(angle) * wobble, 0.17 + phase * 0.22, 0.04 + sin(angle) * wobble)
			var b_scale: float = maxf(0.05, sin(phase * PI) * 1.25)
			_s2_bubbles_mm.set_instance_transform(b_i, Transform3D(Basis.IDENTITY.scaled(Vector3(b_scale, b_scale, b_scale)), pos))

	# --- PROSES ANIMASI 3D TAHAP 3 (POMPA ANGIN & BAN MENGEMBANG FISIK) ---
	elif _active_stage == 3 and _stage3_group != null and _stage3_group.visible:
		var inf_norm: float = 0.0 if _s3_is_exploded else clampf(_s3_psi_ratio / maxf(0.2, _s3_ideal_ratio), 0.0, 1.35)
		var sx: float = lerpf(1.26, 1.0, clampf(inf_norm, 0.0, 1.0))
		var sy: float = lerpf(0.68, 1.0, clampf(inf_norm, 0.0, 1.0))
		var sz: float = lerpf(1.24, 1.0, clampf(inf_norm, 0.0, 1.0))
		if inf_norm > 1.0:
			var over: float = inf_norm - 1.0
			sx += over * 0.35
			sy += over * 0.35
			sz += over * 0.35

		var shake := Vector3.ZERO
		if _s3_is_pumping:
			var amp: float = 0.005 if inf_norm <= 1.0 else 0.015
			shake = Vector3(sin(_anim_t * 62.0) * amp, cos(_anim_t * 54.0) * amp, 0.0)

		_s3_tire_deform_pivot.scale = _s3_tire_deform_pivot.scale.lerp(Vector3(sx, sy, sz), clampf(delta * 14.0, 0.0, 1.0))
		_s3_tire_deform_pivot.position = shake
		_s3_rim_rigid_pivot.position = Vector3(shake.x, 0.25 * _s3_tire_deform_pivot.scale.y + shake.y, 0.0)

		if _s3_stroke_impulse > 0.0:
			_s3_stroke_impulse = maxf(0.0, _s3_stroke_impulse - delta * 5.2)
		if _s3_hose_wave_energy > 0.0:
			_s3_hose_wave_energy = maxf(0.0, _s3_hose_wave_energy - delta * 2.6)
		if _s3_pump_handle_pivot != null:
			var plunge_y: float = 0.0
			if _s3_is_pumping:
				plunge_y = -0.145 * maxf(_s3_stroke_impulse, 0.55 + 0.45 * sin(_anim_t * 16.0))
			elif _s3_stroke_impulse > 0.01:
				plunge_y = -0.155 * sin(_s3_stroke_impulse * PI)
			elif not _s3_is_exploded:
				plunge_y = sin(_anim_t * 4.2) * 0.014
			_s3_pump_handle_pivot.position.y = lerpf(_s3_pump_handle_pivot.position.y, 0.56 + plunge_y, clampf(delta * 24.0, 0.0, 1.0))

		# Update posisi & orientasi 10 segmen Selang Angin Kompresor 3D (MultiMesh 1 draw call, dirty-checked)
		var hose_end: Vector3 = _stage3_group.to_local(_s3_valve_anchor.global_position)
		var active_wave: float = 1.0 if _s3_is_pumping else _s3_hose_wave_energy
		var has_wave: bool = active_wave > 0.02
		if has_wave or _s3_hose_had_wave or hose_end.distance_squared_to(_s3_last_hose_end) > 0.000001:
			_s3_last_hose_end = hose_end
			_s3_hose_had_wave = has_wave
			var hose_start := Vector3(0.24, 0.085, 0.08)
			var hose_mid := Vector3((hose_start.x + hose_end.x) * 0.5, 0.025, 0.24)
			var inv_segs: float = 1.0 / float(HOSE_SEGMENTS)
			for h_i: int in HOSE_SEGMENTS:
				var ht0: float = float(h_i) * inv_segs
				var ht1: float = float(h_i + 1) * inv_segs
				var p0: Vector3 = hose_start.lerp(hose_mid, ht0).lerp(hose_mid.lerp(hose_end, ht0), ht0)
				var p1: Vector3 = hose_start.lerp(hose_mid, ht1).lerp(hose_mid.lerp(hose_end, ht1), ht1)
				var mid_p: Vector3 = (p0 + p1) * 0.5
				var dir: Vector3 = p1 - p0
				var b_seg: Basis = Basis.IDENTITY
				if dir.length_squared() > 0.000001:
					b_seg = Basis.looking_at(dir, Vector3.UP)
				if has_wave:
					var wave: float = sin(_anim_t * 24.0 - float(h_i) * 0.85)
					var s_mul: float = 1.0 + maxf(0.0, wave) * 0.45 * active_wave
					b_seg = b_seg.scaled_local(Vector3(s_mul, s_mul, 1.15))
				else:
					b_seg = b_seg.scaled_local(Vector3(1.0, 1.0, 1.15))
				_s3_hose_mm.set_instance_transform(h_i, Transform3D(b_seg, mid_p))

		# Putar Jarum Manometer 3D sesuai tekanan PSI
		var jitter_ang: float = (sin(_anim_t * 58.0) * 0.04) if _s3_is_pumping else 0.0
		var needle_z: float = PI * 1.25 - _s3_psi_ratio * PI * 1.5 + jitter_ang
		_s3_gauge_needle.rotation = Vector3(0.0, 0.0, needle_z)

		# Efek Gumpalan Asap Ledakan 3D jika Overpressure (MultiMesh 1 draw call)
		if _s3_is_exploded:
			if not _s3_smoke_mm_inst.visible:
				_s3_smoke_mm_inst.visible = true
			_s3_explode_t = minf(1.0, _s3_explode_t + delta * 1.2)
			var center_p: Vector3 = _s3_wheel_root.position + Vector3(0.0, 0.18, 0.05)
			var rad: float = 0.08 + _s3_explode_t * 0.34
			var sc: float = maxf(0.1, sin(clampf(_s3_explode_t, 0.05, 0.95) * PI) * 1.5)
			var puff_basis := Basis.IDENTITY.scaled(Vector3(sc, sc, sc))
			for sm_i: int in SMOKE_PUFF_COUNT:
				var ang: float = TAU * float(sm_i) / float(SMOKE_PUFF_COUNT)
				var sm_pos: Vector3 = center_p + Vector3(cos(ang) * rad, sin(ang) * rad * 0.7 + _s3_explode_t * 0.12, 0.06)
				_s3_smoke_mm.set_instance_transform(sm_i, Transform3D(puff_basis, sm_pos))
		elif _s3_smoke_mm_inst.visible:
			_s3_smoke_mm_inst.visible = false
