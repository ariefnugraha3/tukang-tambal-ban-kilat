class_name SpecialWorkbench3D
extends Node3D

## SpecialWorkbench3D: 10 diorama Meja Kerja 3D Close-Up V08..V12 + delegasi SpecialWorkbenchExt3D (10 diorama unik V13..V17).
## Berbagi SubViewport, Camera3D (fov 49), pencahayaan studio, dan meja kayu Workbench3D sehingga
## biaya VRAM/FBO Android = NOL tambahan, dengan kualitas visual setara Tahap 1-3 reguler.

const EXT_SCRIPT := preload("res://scripts/visual3d/SpecialWorkbenchExt3D.gd")

const SPARK_COUNT: int = 8
const STEAM_COUNT: int = 10
const SMOKE_COUNT: int = 8
const JET_DROPS_PER_HOLE: int = 6
const TOTAL_JET_DROPS: int = 3 * JET_DROPS_PER_HOLE
const BAIL_DROP_COUNT: int = 10

const TRAIN_SLOT_XS: Array[float] = [-0.39, -0.13, 0.13, 0.39]
const DRONE_CRACK_LOCAL: Array[Vector3] = [
	Vector3(-0.19, 0.042, -0.095),
	Vector3(0.19, 0.042, -0.095),
	Vector3(0.10, -0.092, 0.145),
]
const SHIP_LEAK_LOCAL: Array[Vector3] = [
	Vector3(-0.27, 0.205, 0.195),
	Vector3(0.0, 0.195, 0.195),
	Vector3(0.27, 0.205, 0.195),
]

var camera: Camera3D = null
var ext: Node3D = null
var _active_kind: String = ""
var _anim_t: float = 0.0
var _groups: Dictionary[String, Node3D] = {}

# Shared spark helper
var _spark_mm_inst: MultiMeshInstance3D = null
var _spark_mm: MultiMesh = null
var _spark_origin: Vector3 = Vector3.ZERO
var _spark_t: float = 1.0

# --- V08 1/2: train_bolts ---
var _g_train_bolts: Node3D = null
var _tb_spikes: Array[Node3D] = []
var _tb_spike_caps: Array[MeshInstance3D] = []
var _tb_rings: Array[MeshInstance3D] = []
var _tb_mallet_pivot: Node3D = null
var _tb_active_slot: int = 0
var _tb_mallet_slot: int = 0
var _tb_mallet_t: float = 0.0
var _tb_error_shake: float = 0.0
var _tb_hit_mask: Array[bool] = [false, false, false, false]
var _tb_mesh_cap_gold: ArrayMesh = null
var _tb_mesh_cap_done: ArrayMesh = null
var _tb_mesh_cap_idle: ArrayMesh = null

# --- V08 2/2: train_steam ---
var _g_train_steam: Node3D = null
var _ts_boiler_pivot: Node3D = null
var _ts_carriage: Node3D = null
var _ts_valve_lever: Node3D = null
var _ts_green_slab: MeshInstance3D = null
var _ts_gold_slab: MeshInstance3D = null
var _ts_steam_mm_inst: MultiMeshInstance3D = null
var _ts_steam_mm: MultiMesh = null
var _ts_cursor: float = 0.1
var _ts_green_half: float = 0.18
var _ts_gold_half: float = 0.055
var _ts_slam_t: float = 0.0
var _ts_error_shake: float = 0.0

# --- V09 1/2: heli_rotor ---
var _g_heli_rotor: Node3D = null
var _hr_hub_pivot: Node3D = null
var _hr_clamp_pivot: Node3D = null
var _hr_zone_arc: MeshInstance3D = null
var _hr_zone_wing_l: Node3D = null
var _hr_zone_wing_r: Node3D = null
var _hr_zone_half_rad: float = SpecialMinigameOverlay.HELI_ZONE_HALF_RAD
var _hr_guide_arrow: MeshInstance3D = null
var _hr_bolts: Array[MeshInstance3D] = []
var _hr_bolt_glows: Array[MeshInstance3D] = []
var _hr_bolt_angles: Array[float] = [0.0, PI]
var _hr_bolt_locked: Array[bool] = [false, false]
var _hr_angle: float = 0.0
var _hr_flash_t: float = 0.0
var _hr_clamp_t: float = 0.0
var _hr_error_shake: float = 0.0
var _hr_mesh_bolt_red: ArrayMesh = null
var _hr_mesh_bolt_gold: ArrayMesh = null
var _hr_mesh_bolt_green: ArrayMesh = null

# --- V09 2/2: heli_balance ---
var _g_heli_balance: Node3D = null
var _hb_beam_pivot: Node3D = null
var _hb_tail_rotor: Node3D = null
var _hb_bubble_ball: MeshInstance3D = null
var _hb_left_pad: MeshInstance3D = null
var _hb_right_pad: MeshInstance3D = null
var _hb_left_ring: MeshInstance3D = null
var _hb_right_ring: MeshInstance3D = null
var _hb_arrow_left: MeshInstance3D = null
var _hb_arrow_right: MeshInstance3D = null
var _hb_ratio: float = 0.0
var _hb_expect_left: bool = true
var _hb_kick_vel: float = 0.0
var _hb_kick_angle: float = 0.0
var _hb_error_shake: float = 0.0

# --- V10 1/2: drone_tape ---
var _g_drone_tape: Node3D = null
var _dt_drone_pivot: Node3D = null
var _dt_shadow: MeshInstance3D = null
var _dt_rotors: Array[Node3D] = []
var _dt_cracks: Array[Node3D] = []
var _dt_crack_beacon: Array[MeshInstance3D] = []
var _dt_crack_tape: Array[MeshInstance3D] = []
var _dt_fixed: Array[bool] = [false, false, false]
var _dt_bump: Vector3 = Vector3.ZERO
var _dt_error_shake: float = 0.0

# --- V10 2/2: drone_cod ---
var _g_drone_cod: Node3D = null
var _dc_box_pivot: Node3D = null
var _dc_carriage: Node3D = null
var _dc_dispenser: Node3D = null
var _dc_tape_roll: MeshInstance3D = null
var _dc_green_zone: MeshInstance3D = null
var _dc_gold_zone: MeshInstance3D = null
var _dc_sealed_strip: MeshInstance3D = null
var _dc_cursor: float = 0.1
var _dc_green_half: float = 0.18
var _dc_gold_half: float = 0.055
var _dc_slam_t: float = 0.0
var _dc_error_shake: float = 0.0

# --- V11 1/2: plane_crank ---
var _g_plane_crank: Node3D = null
var _pc_nose_pivot: Node3D = null
var _pc_prop_pivot: Node3D = null
var _pc_pump_handle: Node3D = null
var _pc_crank_arm: Node3D = null
var _pc_ring_left: MeshInstance3D = null
var _pc_ring_right: MeshInstance3D = null
var _pc_arrow_left: MeshInstance3D = null
var _pc_arrow_right: MeshInstance3D = null
var _pc_pips: Array[MeshInstance3D] = []
var _pc_smoke_mm_inst: MultiMeshInstance3D = null
var _pc_smoke_mm: MultiMesh = null
var _pc_smoke_t: float = 1.0
var _pc_strokes: int = 0
var _pc_expect_left: bool = true
var _pc_prop_angle: float = 0.0
var _pc_pump_imp: float = 0.0
var _pc_crank_imp: float = 0.0
var _pc_error_shake: float = 0.0

# --- V11 2/2: plane_launch ---
var _g_plane_launch: Node3D = null
var _pl_nose_pivot: Node3D = null
var _pl_prop_pivot: Node3D = null
var _pl_needle_pivot: Node3D = null
var _pl_throttle_pivot: Node3D = null
var _pl_throttle_knob: MeshInstance3D = null
var _pl_chevrons: Array[MeshInstance3D] = []
var _pl_ghost_pivot: Node3D = null
var _pl_green_marker: MeshInstance3D = null
var _pl_green_wing_l: Node3D = null
var _pl_green_wing_r: Node3D = null
var _pl_zone_min: float = SpecialMinigameOverlay.PLANE_ZONE_MIN
var _pl_zone_max: float = SpecialMinigameOverlay.PLANE_ZONE_MAX
var _pl_smoke_mm_inst: MultiMeshInstance3D = null
var _pl_smoke_mm: MultiMesh = null
var _pl_power: float = 0.0
var _pl_prop_angle: float = 0.0
var _pl_holding: bool = false
var _pl_error_shake: float = 0.0

# --- V12 1/2: ship_leaks ---
var _g_ship_leaks: Node3D = null
var _sl_ship_pivot: Node3D = null
var _sl_ripples: Array[MeshInstance3D] = []
var _sl_holes: Array[Node3D] = []
var _sl_rings: Array[MeshInstance3D] = []
var _sl_patches: Array[MeshInstance3D] = []
var _sl_jets_mm_inst: MultiMeshInstance3D = null
var _sl_jets_mm: MultiMesh = null
var _sl_plugged: Array[bool] = [false, false, false]
var _sl_error_shake: float = 0.0

# --- V12 2/2: ship_bail ---
var _g_ship_bail: Node3D = null
var _sb_ship_pivot: Node3D = null
var _sb_water_block: MeshInstance3D = null
var _sb_duck: MeshInstance3D = null
var _sb_pump_pivot: Node3D = null
var _sb_pump_ring: MeshInstance3D = null
var _sb_pump_arrow: MeshInstance3D = null
var _sb_drops_mm_inst: MultiMeshInstance3D = null
var _sb_drops_mm: MultiMesh = null
var _sb_pct: float = 0.0
var _sb_holding: bool = false
var _sb_stroke_imp: float = 0.0
var _sb_fling_t: float = 1.0
var _sb_error_shake: float = 0.0


func _ready() -> void:
	_build_shared_fx()
	_build_train_bolts_rig()
	_build_train_steam_rig()
	_build_heli_rotor_rig()
	_build_heli_balance_rig()
	_build_drone_tape_rig()
	_build_drone_cod_rig()
	_build_plane_crank_rig()
	_build_plane_launch_rig()
	_build_ship_leaks_rig()
	_build_ship_bail_rig()
	ext = EXT_SCRIPT.new() as Node3D
	ext.name = "SpecialWorkbenchExt3D"
	ext.set("spark_cb", Callable(self, "_emit_sparks"))
	add_child(ext)
	ext.call("build_all")
	hide_all()


static func prewarm_all() -> void:
	# Bangun cache mesh statis secara ringan agar tidak terjadi hitch pada kemunculan pertama kendaraan absurd.
	var tmp := SpecialWorkbench3D.new()
	tmp._build_shared_fx()
	tmp._build_train_bolts_rig()
	tmp._build_train_steam_rig()
	tmp._build_heli_rotor_rig()
	tmp._build_heli_balance_rig()
	tmp._build_drone_tape_rig()
	tmp._build_drone_cod_rig()
	tmp._build_plane_crank_rig()
	tmp._build_plane_launch_rig()
	tmp._build_ship_leaks_rig()
	tmp._build_ship_bail_rig()
	var tmp_ext: Node3D = EXT_SCRIPT.new() as Node3D
	tmp.add_child(tmp_ext)
	tmp_ext.call("build_all")
	tmp.free()


func _make_group(g_name: String, kind_key: String) -> Node3D:
	var g := Node3D.new()
	g.name = g_name
	g.visible = false
	add_child(g)
	_groups[kind_key] = g
	return g


func _build_shared_fx() -> void:
	var spark_mesh: ArrayMesh = MeshFactory.get_or_build("swb_spark_chip", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.022, 0.022, 0.050), 0.006, Palette.ACCENT_GOLD)
	)
	_spark_mm = MultiMesh.new()
	_spark_mm.transform_format = MultiMesh.TRANSFORM_3D
	_spark_mm.mesh = spark_mesh
	_spark_mm.instance_count = SPARK_COUNT
	_spark_mm_inst = MultiMeshInstance3D.new()
	_spark_mm_inst.name = "SwbSparksMM"
	_spark_mm_inst.multimesh = _spark_mm
	_spark_mm_inst.material_override = Palette.mat_lamp()
	_spark_mm_inst.visible = false
	add_child(_spark_mm_inst)


func _emit_sparks(local_pos: Vector3) -> void:
	_spark_origin = local_pos
	_spark_t = 0.0
	if _spark_mm_inst != null:
		_spark_mm_inst.visible = true


func _build_puff_mm(parent: Node3D, node_name: String, count: int, mesh_key: String, col: Color, rad: float) -> Dictionary:
	var m: ArrayMesh = MeshFactory.get_or_build(mesh_key, func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(rad, rad, rad), col)
	)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = m
	mm.instance_count = count
	var inst := MultiMeshInstance3D.new()
	inst.name = node_name
	inst.multimesh = mm
	inst.material_override = Palette.mat_unshaded_alpha()
	parent.add_child(inst)
	return {"mm": mm, "inst": inst}


func _make_target_ring_mesh(cache_key: String, inner_r: float, outer_r: float, col: Color) -> ArrayMesh:
	return MeshFactory.get_or_build(cache_key, func(b: MeshFactory.MeshBuilder) -> void:
		b.add_torus(Transform3D.IDENTITY, inner_r, outer_r, col)
	)


func _make_pointer_arrow_mesh(cache_key: String, col: Color, point_up: bool = false) -> ArrayMesh:
	return MeshFactory.get_or_build(cache_key, func(b: MeshFactory.MeshBuilder) -> void:
		var tip_r: float = 0.004 if not point_up else 0.056
		var base_r: float = 0.056 if not point_up else 0.004
		var stem_y: float = 0.068 if not point_up else -0.068
		b.add_cylinder(Transform3D.IDENTITY, base_r, tip_r, 0.072, col, 8)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, stem_y, 0.0)), 0.026, 0.026, 0.070, col, 8)
	)


func _make_rail_bar_base(parent: Node3D, z_pos: float, width: float, cache_prefix: String) -> Dictionary:
	var frame := MeshInstance3D.new()
	frame.mesh = MeshFactory.get_or_build(cache_prefix + "_rail_frame", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.032, z_pos)), Vector3(width + 0.08, 0.038, 0.13), 0.012, Palette.DARK_BROWN)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.052, z_pos)), Vector3(width, 0.024, 0.095), 0.008, Palette.UI_CORAL)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-width * 0.5 - 0.025, 0.062, z_pos)), Vector3(0.045, 0.055, 0.115), 0.012, Palette.STEEL_GRAY)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(width * 0.5 + 0.025, 0.062, z_pos)), Vector3(0.045, 0.055, 0.115), 0.012, Palette.STEEL_GRAY)
	)
	frame.material_override = Palette.mat_matte()
	parent.add_child(frame)

	var green_mi := MeshInstance3D.new()
	green_mi.mesh = MeshFactory.get_or_build(cache_prefix + "_green_zone", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(1.0, 0.028, 0.098), 0.008, Palette.UI_EMERALD)
	)
	green_mi.material_override = Palette.mat_matte()
	green_mi.position = Vector3(0.0, 0.056, z_pos)
	parent.add_child(green_mi)

	var gold_mi := MeshInstance3D.new()
	gold_mi.mesh = MeshFactory.get_or_build(cache_prefix + "_gold_zone", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(1.0, 0.032, 0.104), 0.008, Palette.ACCENT_GOLD)
	)
	gold_mi.material_override = Palette.mat_lamp()
	gold_mi.position = Vector3(0.0, 0.060, z_pos)
	parent.add_child(gold_mi)

	return {"green": green_mi, "gold": gold_mi}


# =============================================================================
# 1. V08 KERETA API 1/2: PAKU REL LONCAT (train_bolts)
# =============================================================================

func _build_train_bolts_rig() -> void:
	_g_train_bolts = _make_group("TrainBoltsGroup3D", "train_bolts")

	var shadows := MeshInstance3D.new()
	shadows.mesh = MeshFactory.get_or_build("swb_tb_shadows", func(b: MeshFactory.MeshBuilder) -> void:
		for sx: float in TRAIN_SLOT_XS:
			b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(sx, 0.015, 0.09)), 12, 0.15, 0.34)
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(-0.48, 0.016, -0.25)), 12, 0.14, 0.32)
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.014, 0.04)), 16, 0.56, 0.24)
	)
	shadows.material_override = Palette.mat_unshaded_alpha()
	_g_train_bolts.add_child(shadows)

	var sleepers := MeshInstance3D.new()
	sleepers.mesh = MeshFactory.get_or_build("swb_tb_sleepers", func(b: MeshFactory.MeshBuilder) -> void:
		# Batu koral/ballast dekoratif + 5 bantalan kayu rel kereta
		for bi: int in 8:
			var bx: float = -0.52 + float(bi) * 0.15
			var bz: float = -0.18 if bi % 2 == 0 else 0.28
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(bx, 0.022, bz)), Vector3(0.045, 0.022, 0.038), Color("8E8275"))
		for sx: float in [-0.46, -0.23, 0.0, 0.23, 0.46]:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 0.042, 0.05)), Vector3(0.115, 0.062, 0.48), 0.014, Color("7B451F"))
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 0.072, 0.05)), Vector3(0.095, 0.014, 0.44), 0.006, Palette.CARAMEL)
		# Lampu rambu silang kereta mungil di pojok kiri belakang
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.48, 0.16, -0.25)), 0.022, 0.028, 0.28, Palette.RUBBER_DARK, 8)
		b.add_rounded_slab(Transform3D(Basis(Vector3.BACK, 0.78), Vector3(-0.48, 0.25, -0.23)), Vector3(0.18, 0.036, 0.020), 0.008, Palette.FLOUR_WHITE)
		b.add_rounded_slab(Transform3D(Basis(Vector3.BACK, -0.78), Vector3(-0.48, 0.25, -0.225)), Vector3(0.18, 0.036, 0.020), 0.008, Palette.FLOUR_WHITE)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.48, 0.17, -0.22)), Vector3(0.034, 0.034, 0.025), Palette.TENT_BAJA_RED)
		# Blok pengganjal kayu di kanan belakang
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, -0.25), Vector3(0.47, 0.055, -0.24)), Vector3(0.18, 0.085, 0.10), 0.014, Palette.PINE)
	)
	sleepers.material_override = Palette.mat_matte()
	_g_train_bolts.add_child(sleepers)

	var rails := MeshInstance3D.new()
	rails.mesh = MeshFactory.get_or_build("swb_tb_rails", func(b: MeshFactory.MeshBuilder) -> void:
		for rz: float in [-0.08, 0.16]:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.092, rz)), Vector3(1.18, 0.036, 0.072), 0.008, Color("7D766E"))
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.122, rz)), Vector3(1.18, 0.030, 0.048), 0.008, Palette.STEEL_GRAY)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.140, rz)), Vector3(1.18, 0.014, 0.042), 0.005, Color("EAE3D6"))
		# 4 pelat dudukan baut besi di sepanjang rel depan
		for sx: float in TRAIN_SLOT_XS:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 0.080, 0.16)), Vector3(0.155, 0.022, 0.145), 0.008, Palette.DARK_BROWN)
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(sx, 0.094, 0.22)), 0.042, 0.046, 0.024, Color("3A2F2A"), 10)
	)
	rails.material_override = Palette.mat_metal()
	_g_train_bolts.add_child(rails)

	var spike_shaft_mesh: ArrayMesh = MeshFactory.get_or_build("swb_tb_spike_shaft", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, 0.0)), 0.032, 0.028, 0.18, Palette.STEEL_GRAY, 8)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.075, 0.0)), Vector3(0.095, 0.038, 0.085), 0.012, Palette.CHROME_WARM)
	)
	_tb_mesh_cap_gold = MeshFactory.get_or_build("swb_tb_cap_gold", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.118, 0.048, 0.105), 0.014, Palette.ACCENT_GOLD)
	)
	_tb_mesh_cap_done = MeshFactory.get_or_build("swb_tb_cap_done", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.098, 0.032, 0.088), 0.010, Palette.UI_EMERALD)
	)
	_tb_mesh_cap_idle = MeshFactory.get_or_build("swb_tb_cap_idle", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.094, 0.028, 0.084), 0.010, Palette.STEEL_GRAY)
	)
	var ring_mesh: ArrayMesh = _make_target_ring_mesh("swb_tb_ring", 0.086, 0.112, Palette.ACCENT_GOLD)

	for i: int in 4:
		var sp := Node3D.new()
		sp.position = Vector3(TRAIN_SLOT_XS[i], 0.11, 0.22)
		_g_train_bolts.add_child(sp)
		var shaft := MeshInstance3D.new()
		shaft.mesh = spike_shaft_mesh
		shaft.material_override = Palette.mat_metal()
		sp.add_child(shaft)
		var cap := MeshInstance3D.new()
		cap.mesh = _tb_mesh_cap_idle
		cap.position = Vector3(0.0, 0.092, 0.0)
		cap.material_override = Palette.mat_metal()
		sp.add_child(cap)
		_tb_spikes.append(sp)
		_tb_spike_caps.append(cap)

		var ring := MeshInstance3D.new()
		ring.mesh = ring_mesh
		ring.position = Vector3(TRAIN_SLOT_XS[i], 0.132, 0.22)
		ring.material_override = Palette.mat_lamp()
		ring.visible = false
		_g_train_bolts.add_child(ring)
		_tb_rings.append(ring)

	# Palu Besar Kayu & Karet Merah 3D yang mengayun memukul paku!
	_tb_mallet_pivot = Node3D.new()
	_tb_mallet_pivot.name = "TrainMalletPivot3D"
	_tb_mallet_pivot.position = Vector3(0.28, 0.42, 0.22)
	_g_train_bolts.add_child(_tb_mallet_pivot)

	var mallet_mi := MeshInstance3D.new()
	mallet_mi.mesh = MeshFactory.get_or_build("swb_tb_mallet", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.18, 0.0, 0.0)), 0.024, 0.020, 0.34, Palette.PINE, 10)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.0)), 0.072, 0.072, 0.17, Palette.TENT_BAJA_RED, 14)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.088)), 0.078, 0.072, 0.028, Palette.ACCENT_GOLD, 12)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, -0.088)), 0.072, 0.078, 0.028, Palette.ACCENT_GOLD, 12)
	)
	mallet_mi.material_override = Palette.mat_matte()
	_tb_mallet_pivot.add_child(mallet_mi)


# =============================================================================
# 2. V08 KERETA API 2/2: BUANG UAP KETEL (train_steam)
# =============================================================================

func _build_train_steam_rig() -> void:
	_g_train_steam = _make_group("TrainSteamGroup3D", "train_steam")

	var shadows := MeshInstance3D.new()
	shadows.mesh = MeshFactory.get_or_build("swb_ts_shadows", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, -0.08)), 18, 0.44, 0.38)
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, 0.25)), 16, 0.48, 0.26)
	)
	shadows.material_override = Palette.mat_unshaded_alpha()
	_g_train_steam.add_child(shadows)

	_ts_boiler_pivot = Node3D.new()
	_ts_boiler_pivot.position = Vector3(0.0, 0.165, -0.10)
	_ts_boiler_pivot.scale = Vector3(0.80, 0.80, 0.80)
	_g_train_steam.add_child(_ts_boiler_pivot)

	var boiler_body := MeshInstance3D.new()
	boiler_body.mesh = MeshFactory.get_or_build("swb_ts_boiler_body", func(b: MeshFactory.MeshBuilder) -> void:
		# Dudukan kayu chocks
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.22, -0.145, 0.0)), Vector3(0.11, 0.085, 0.34), 0.014, Palette.CARAMEL)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.22, -0.145, 0.0)), Vector3(0.11, 0.085, 0.34), 0.014, Palette.CARAMEL)
		# Tabung ketel uap biru enamel gendut
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.02, 0.0)), 0.195, 0.195, 0.62, Palette.TENT_BLUE, 18)
		# Cerobong uap merah di sisi kanan & kubah peluit di kiri
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.16, 0.235, 0.0)), 0.068, 0.056, 0.19, Palette.TENT_BAJA_RED, 12)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.16, 0.325, 0.0)), 0.090, 0.072, 0.045, Palette.DARK_BROWN, 12)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.20, 0.0)), Vector3(0.095, 0.090, 0.095), Palette.TENT_BAJA_RED)
		# Pintu boiler hitam di depan kiri
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.32, 0.02, 0.0)), 0.18, 0.195, 0.05, Palette.RUBBER_DARK, 16)
	)
	boiler_body.material_override = Palette.mat_matte()
	_ts_boiler_pivot.add_child(boiler_body)

	var boiler_brass := MeshInstance3D.new()
	boiler_brass.mesh = MeshFactory.get_or_build("swb_ts_boiler_brass_v2", func(b: MeshFactory.MeshBuilder) -> void:
		for bx: float in [-0.21, 0.0, 0.21]:
			b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(bx, 0.02, 0.0)), 0.204, 0.204, 0.032, Palette.ACCENT_GOLD, 18)
		# Cerobong ring emas & rangka kuningan pengukur tekanan uap depan
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.16, 0.235, 0.0)), 0.066, 0.066, 0.028, Palette.ACCENT_GOLD, 12)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.055, 0.202)), 0.068, 0.068, 0.030, Palette.ACCENT_GOLD, 14)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.055, 0.212)), 0.054, 0.054, 0.018, Palette.FLOUR_WHITE, 14)
		b.add_box(Transform3D(Basis(Vector3.BACK, 0.6), Vector3(0.012, 0.068, 0.224)), Vector3(0.044, 0.010, 0.008), Palette.TENT_BAJA_RED)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.355, 0.02, 0.0)), 0.032, 0.032, 0.03, Palette.CHROME_WARM, 10)
	)
	boiler_brass.material_override = Palette.mat_metal()
	_ts_boiler_pivot.add_child(boiler_brass)

	var lamp_head := MeshInstance3D.new()
	lamp_head.mesh = MeshFactory.get_or_build("swb_ts_lamp", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.345, 0.14, 0.0)), Vector3(0.048, 0.048, 0.048), Palette.BUTTER)
	)
	lamp_head.material_override = Palette.mat_lamp()
	_ts_boiler_pivot.add_child(lamp_head)

	var steam_res: Dictionary = _build_puff_mm(_g_train_steam, "TrainSteamMM", STEAM_COUNT, "swb_ts_puff", Color(0.97, 0.96, 0.93, 0.80), 0.065)
	_ts_steam_mm = steam_res["mm"] as MultiMesh
	_ts_steam_mm_inst = steam_res["inst"] as MultiMeshInstance3D

	var rail_res: Dictionary = _make_rail_bar_base(_g_train_steam, 0.25, 0.86, "swb_ts")
	_ts_green_slab = rail_res["green"] as MeshInstance3D
	_ts_gold_slab = rail_res["gold"] as MeshInstance3D

	_ts_carriage = Node3D.new()
	_ts_carriage.position = Vector3(0.0, 0.075, 0.25)
	_g_train_steam.add_child(_ts_carriage)
	var car_mi := MeshInstance3D.new()
	car_mi.mesh = MeshFactory.get_or_build("swb_ts_carriage", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.025, 0.0)), Vector3(0.058, 0.088, 0.145), 0.014, Palette.FLOUR_WHITE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.075, 0.0)), Vector3(0.078, 0.036, 0.105), 0.010, Palette.UI_AMBER)
	)
	car_mi.material_override = Palette.mat_matte()
	_ts_carriage.add_child(car_mi)

	_ts_valve_lever = Node3D.new()
	_ts_valve_lever.position = Vector3(0.0, 0.105, 0.0)
	_ts_carriage.add_child(_ts_valve_lever)
	var lev_mi := MeshInstance3D.new()
	lev_mi.mesh = MeshFactory.get_or_build("swb_ts_lever", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.045, 0.0)), 0.015, 0.015, 0.095, Palette.CHROME_WARM, 8)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.098, 0.0)), Vector3(0.038, 0.034, 0.038), Palette.TENT_BAJA_RED)
	)
	lev_mi.material_override = Palette.mat_metal()
	_ts_valve_lever.add_child(lev_mi)


# =============================================================================
# 3. V09 HELIKOPTER 1/2: KUNCI BAUT KIPAS (heli_rotor)
# =============================================================================

func _build_heli_rotor_rig() -> void:
	_g_heli_rotor = _make_group("HeliRotorGroup3D", "heli_rotor")

	var shadows := MeshInstance3D.new()
	shadows.mesh = MeshFactory.get_or_build("swb_hr_shadows", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, 0.03)), 20, 0.44, 0.38)
	)
	shadows.material_override = Palette.mat_unshaded_alpha()
	_g_heli_rotor.add_child(shadows)

	var deck := Node3D.new()
	deck.position = Vector3(0.0, 0.075, 0.01)
	deck.rotation_degrees = Vector3(18.0, 0.0, 0.0)
	_g_heli_rotor.add_child(deck)

	var base_mi := MeshInstance3D.new()
	base_mi.mesh = MeshFactory.get_or_build("swb_hr_base", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, 0.0)), 0.34, 0.38, 0.09, Palette.RUBBER_DARK, 20)
		b.add_torus(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.026, 0.0)), 0.30, 0.36, Color("5A5048"))
		# Panah penunjuk depan emas mengarah ke zona kunci baut
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, 0.78), Vector3(0.0, 0.044, 0.255)), Vector3(0.068, 0.024, 0.068), 0.008, Palette.ACCENT_GOLD)
	)
	base_mi.material_override = Palette.mat_matte()
	deck.add_child(base_mi)

	# Busur zona emas di depan (+Z) diangkat bersih di atas bibir cincin (bebas z-fighting!)
	_hr_zone_arc = MeshInstance3D.new()
	_hr_zone_arc.mesh = MeshFactory.get_or_build("swb_hr_zone_arc_v2", func(b: MeshFactory.MeshBuilder) -> void:
		for s_i: int in 9:
			var a: float = PI * 0.5 - 0.56 + (float(s_i) / 8.0) * 1.12
			var p := Vector3(cos(a) * 0.335, 0.064, sin(a) * 0.335)
			b.add_rounded_slab(Transform3D(Basis(Vector3.UP, -a), p), Vector3(0.072, 0.028, 0.072), 0.010, Palette.ACCENT_GOLD)
	)
	_hr_zone_arc.material_override = Palette.mat_lamp()
	deck.add_child(_hr_zone_arc)

	# Sayap pelebar zona emas dinamis mengikuti upgrade Lem Karet Vulkanisir (patch_level)!
	var wing_mesh: ArrayMesh = MeshFactory.get_or_build("swb_hr_zone_wing", func(b: MeshFactory.MeshBuilder) -> void:
		for ws_i: int in 3:
			var a: float = PI * 0.5 + (float(ws_i) - 1.0) * 0.14
			var p := Vector3(cos(a) * 0.335, 0.064, sin(a) * 0.335)
			b.add_rounded_slab(Transform3D(Basis(Vector3.UP, -a), p), Vector3(0.068, 0.028, 0.072), 0.010, Palette.ACCENT_GOLD)
	)
	_hr_zone_wing_l = Node3D.new()
	var wlm := MeshInstance3D.new()
	wlm.mesh = wing_mesh
	wlm.material_override = Palette.mat_lamp()
	_hr_zone_wing_l.add_child(wlm)
	_hr_zone_wing_l.visible = false
	deck.add_child(_hr_zone_wing_l)

	_hr_zone_wing_r = Node3D.new()
	var wrm := MeshInstance3D.new()
	wrm.mesh = wing_mesh
	wrm.material_override = Palette.mat_lamp()
	_hr_zone_wing_r.add_child(wrm)
	_hr_zone_wing_r.visible = false
	deck.add_child(_hr_zone_wing_r)

	# Kunci pengait krom 3D yang menghentak masuk dari depan saat dikunci
	_hr_clamp_pivot = Node3D.new()
	_hr_clamp_pivot.position = Vector3(0.0, 0.11, 0.42)
	deck.add_child(_hr_clamp_pivot)
	var clamp_mi := MeshInstance3D.new()
	clamp_mi.mesh = MeshFactory.get_or_build("swb_hr_clamp", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.04)), Vector3(0.11, 0.055, 0.16), 0.014, Palette.STEEL_GRAY)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.045, 0.0, -0.045)), Vector3(0.034, 0.055, 0.065), 0.008, Palette.CHROME_WARM)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.045, 0.0, -0.045)), Vector3(0.034, 0.055, 0.065), 0.008, Palette.CHROME_WARM)
	)
	clamp_mi.material_override = Palette.mat_metal()
	_hr_clamp_pivot.add_child(clamp_mi)

	_hr_guide_arrow = MeshInstance3D.new()
	_hr_guide_arrow.mesh = _make_pointer_arrow_mesh("swb_arrow_up_gold", Palette.ACCENT_GOLD, true)
	_hr_guide_arrow.position = Vector3(0.0, 0.24, 0.50)
	_hr_guide_arrow.scale = Vector3(0.85, 0.85, 0.85)
	_hr_guide_arrow.material_override = Palette.mat_lamp()
	deck.add_child(_hr_guide_arrow)

	# Hub & 2 bilah baling-baling berputar
	_hr_hub_pivot = Node3D.new()
	_hr_hub_pivot.position = Vector3(0.0, 0.085, 0.0)
	deck.add_child(_hr_hub_pivot)

	var hub_mi := MeshInstance3D.new()
	hub_mi.mesh = MeshFactory.get_or_build("swb_hr_hub", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.01, 0.0)), 0.105, 0.125, 0.09, Palette.STEEL_GRAY, 16)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.075, 0.0)), Vector3(0.090, 0.065, 0.090), Palette.CHROME_WARM)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.0)), 0.04, 0.04, 0.15, Palette.ACCENT_GOLD, 10)
		# 2 bilah baling-baling gagah berujung kuning
		for side: float in [-1.0, 1.0]:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(side * 0.24, 0.018, 0.0)), Vector3(0.32, 0.028, 0.092), 0.010, Palette.RUBBER_DARK)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(side * 0.37, 0.020, 0.0)), Vector3(0.082, 0.030, 0.094), 0.010, Palette.ACCENT_GOLD)
	)
	hub_mi.material_override = Palette.mat_metal()
	_hr_hub_pivot.add_child(hub_mi)

	_hr_mesh_bolt_red = MeshFactory.get_or_build("swb_hr_bolt_red", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D.IDENTITY, 0.056, 0.056, 0.056, Palette.UI_CORAL, 6)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.032, 0.0)), 0.030, 0.030, 0.014, Palette.CHROME_WARM, 6)
	)
	_hr_mesh_bolt_gold = MeshFactory.get_or_build("swb_hr_bolt_gold", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D.IDENTITY, 0.062, 0.062, 0.064, Palette.BUTTER, 6)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.036, 0.0)), 0.034, 0.034, 0.014, Palette.ACCENT_GOLD, 6)
	)
	_hr_mesh_bolt_green = MeshFactory.get_or_build("swb_hr_bolt_green", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D.IDENTITY, 0.054, 0.054, 0.048, Palette.UI_EMERALD, 6)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.028, 0.0)), 0.028, 0.028, 0.014, Palette.FLOUR_WHITE, 6)
	)
	var glow_mesh: ArrayMesh = _make_target_ring_mesh("swb_hr_bolt_glow", 0.068, 0.092, Palette.BUTTER)

	for i: int in 2:
		var sx: float = 0.34 if i == 0 else -0.34
		var bolt_mi := MeshInstance3D.new()
		bolt_mi.position = Vector3(sx, 0.052, 0.0)
		bolt_mi.mesh = _hr_mesh_bolt_red
		bolt_mi.material_override = Palette.mat_metal()
		_hr_hub_pivot.add_child(bolt_mi)
		_hr_bolts.append(bolt_mi)

		var gl := MeshInstance3D.new()
		gl.position = Vector3(sx, 0.054, 0.0)
		gl.mesh = glow_mesh
		gl.material_override = Palette.mat_lamp()
		gl.visible = false
		_hr_hub_pivot.add_child(gl)
		_hr_bolt_glows.append(gl)


# =============================================================================
# 4. V09 HELIKOPTER 2/2: STABILKAN EKOR (heli_balance)
# =============================================================================

func _build_heli_balance_rig() -> void:
	_g_heli_balance = _make_group("HeliBalanceGroup3D", "heli_balance")

	var shadows := MeshInstance3D.new()
	shadows.mesh = MeshFactory.get_or_build("swb_hb_shadows", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, 0.02)), 18, 0.30, 0.36)
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(-0.36, 0.015, 0.05)), 12, 0.14, 0.24)
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.36, 0.015, 0.05)), 12, 0.14, 0.24)
	)
	shadows.material_override = Palette.mat_unshaded_alpha()
	_g_heli_balance.add_child(shadows)

	var stand := MeshInstance3D.new()
	stand.mesh = MeshFactory.get_or_build("swb_hb_stand_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.036, 0.02)), 0.14, 0.18, 0.05, Palette.DARK_BROWN, 14)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.13, 0.02)), 0.055, 0.075, 0.17, Palette.STEEL_GRAY, 12)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.215, 0.02)), Vector3(0.064, 0.058, 0.064), Palette.CHROME_WARM)
	)
	stand.material_override = Palette.mat_metal()
	_g_heli_balance.add_child(stand)

	_hb_beam_pivot = Node3D.new()
	_hb_beam_pivot.position = Vector3(0.0, 0.268, 0.02)
	_g_heli_balance.add_child(_hb_beam_pivot)

	var beam := MeshInstance3D.new()
	beam.mesh = MeshFactory.get_or_build("swb_hb_beam_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0)), Vector3(0.76, 0.070, 0.115), 0.020, Palette.TENT_BAJA_RED)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.17, 0.002, 0.0)), Vector3(0.075, 0.074, 0.120), 0.016, Palette.FLOUR_WHITE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.17, 0.002, 0.0)), Vector3(0.075, 0.074, 0.120), 0.016, Palette.FLOUR_WHITE)
		# Rumah waterpass / spirit-level di tengah
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.068, 0.0)), Vector3(0.28, 0.072, 0.115), 0.020, Palette.FLOUR_WHITE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.088, 0.052)), Vector3(0.22, 0.036, 0.016), 0.006, Color("84C7D9"))
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.028, 0.088, 0.060)), Vector3(0.008, 0.038, 0.006), Palette.UI_ESPRESSO)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.028, 0.088, 0.060)), Vector3(0.008, 0.038, 0.006), Palette.UI_ESPRESSO)
	)
	beam.material_override = Palette.mat_matte()
	_hb_beam_pivot.add_child(beam)

	_hb_bubble_ball = MeshInstance3D.new()
	_hb_bubble_ball.mesh = MeshFactory.get_or_build("swb_hb_bubble", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.032, 0.032, 0.028), Palette.UI_EMERALD)
	)
	_hb_bubble_ball.material_override = Palette.mat_lamp()
	_hb_bubble_ball.position = Vector3(0.0, 0.088, 0.062)
	_hb_beam_pivot.add_child(_hb_bubble_ball)

	var pad_mesh: ArrayMesh = MeshFactory.get_or_build("swb_hb_pod", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D.IDENTITY, 0.088, 0.080, 0.072, Palette.ACCENT_GOLD, 14)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.040, 0.0)), 0.056, 0.056, 0.018, Palette.RUBBER_DARK, 12)
	)
	var pad_ring_mesh: ArrayMesh = _make_target_ring_mesh("swb_hb_pad_ring_v2", 0.076, 0.100, Palette.UI_EMERALD)

	_hb_left_pad = MeshInstance3D.new()
	_hb_left_pad.mesh = pad_mesh
	_hb_left_pad.position = Vector3(-0.34, 0.02, 0.0)
	_hb_left_pad.material_override = Palette.mat_matte()
	_hb_beam_pivot.add_child(_hb_left_pad)

	_hb_left_ring = MeshInstance3D.new()
	_hb_left_ring.mesh = pad_ring_mesh
	_hb_left_ring.position = Vector3(-0.34, 0.065, 0.0)
	_hb_left_ring.material_override = Palette.mat_lamp()
	_hb_beam_pivot.add_child(_hb_left_ring)

	_hb_right_pad = MeshInstance3D.new()
	_hb_right_pad.mesh = pad_mesh
	_hb_right_pad.position = Vector3(0.34, 0.02, 0.0)
	_hb_right_pad.material_override = Palette.mat_matte()
	_hb_beam_pivot.add_child(_hb_right_pad)

	_hb_right_ring = MeshInstance3D.new()
	_hb_right_ring.mesh = pad_ring_mesh
	_hb_right_ring.position = Vector3(0.34, 0.065, 0.0)
	_hb_right_ring.material_override = Palette.mat_lamp()
	_hb_beam_pivot.add_child(_hb_right_ring)

	var hb_arrow_mesh: ArrayMesh = _make_pointer_arrow_mesh("swb_arrow_down_gold", Palette.ACCENT_GOLD, false)
	_hb_arrow_left = MeshInstance3D.new()
	_hb_arrow_left.mesh = hb_arrow_mesh
	_hb_arrow_left.position = Vector3(-0.34, 0.21, 0.0)
	_hb_arrow_left.material_override = Palette.mat_lamp()
	_hb_beam_pivot.add_child(_hb_arrow_left)

	_hb_arrow_right = MeshInstance3D.new()
	_hb_arrow_right.mesh = hb_arrow_mesh
	_hb_arrow_right.position = Vector3(0.34, 0.21, 0.0)
	_hb_arrow_right.material_override = Palette.mat_lamp()
	_hb_beam_pivot.add_child(_hb_arrow_right)

	_hb_tail_rotor = Node3D.new()
	_hb_tail_rotor.position = Vector3(0.46, 0.02, -0.02)
	_hb_beam_pivot.add_child(_hb_tail_rotor)
	var tr_mi := MeshInstance3D.new()
	tr_mi.mesh = MeshFactory.get_or_build("swb_hb_tail_rotor", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.028, 0.028, 0.028, Palette.STEEL_GRAY, 8)
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.24, 0.028, 0.012), 0.004, Palette.RUBBER_DARK)
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.028, 0.24, 0.012), 0.004, Palette.ACCENT_GOLD)
	)
	tr_mi.material_override = Palette.mat_metal()
	_hb_tail_rotor.add_child(tr_mi)


# =============================================================================
# 5. V10 DRONE COD 1/2: TEMPEL LAKBAN RETAK (drone_tape)
# =============================================================================

func _build_drone_tape_rig() -> void:
	_g_drone_tape = _make_group("DroneTapeGroup3D", "drone_tape")

	_dt_shadow = MeshInstance3D.new()
	_dt_shadow.mesh = MeshFactory.get_or_build("swb_dt_shadow", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_shadow_disc(Transform3D.IDENTITY, 18, 0.40, 0.34)
	)
	_dt_shadow.position = Vector3(0.0, 0.016, 0.04)
	_dt_shadow.material_override = Palette.mat_unshaded_alpha()
	_g_drone_tape.add_child(_dt_shadow)

	_dt_drone_pivot = Node3D.new()
	_dt_drone_pivot.position = Vector3(0.0, 0.24, 0.04)
	_g_drone_tape.add_child(_dt_drone_pivot)

	var body_mi := MeshInstance3D.new()
	body_mi.mesh = MeshFactory.get_or_build("swb_dt_body", func(b: MeshFactory.MeshBuilder) -> void:
		# Badan quadcopter chubby
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.24, 0.11, 0.22), 0.028, Palette.RUBBER_DARK)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.056, 0.0)), Vector3(0.18, 0.036, 0.16), 0.014, Palette.FLOUR_WHITE)
		# Mata kamera kartun menggemaskan
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.055, 0.005, 0.112)), Vector3(0.040, 0.040, 0.024), Palette.FLOUR_WHITE)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.055, 0.005, 0.112)), Vector3(0.040, 0.040, 0.024), Palette.FLOUR_WHITE)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.055, 0.005, 0.128)), Vector3(0.020, 0.020, 0.014), Palette.OJOL_GREEN)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.055, 0.005, 0.128)), Vector3(0.020, 0.020, 0.014), Palette.TENT_BAJA_RED)
		# Lengan motor & pelindung baling-baling oranye
		var corners: Array[Vector3] = [
			Vector3(-0.29, 0.01, -0.14),
			Vector3(0.29, 0.01, -0.14),
			Vector3(-0.29, 0.01, 0.16),
			Vector3(0.29, 0.01, 0.16),
		]
		for cp: Vector3 in corners:
			var ang: float = atan2(cp.z, cp.x)
			b.add_rounded_slab(Transform3D(Basis(Vector3.UP, -ang), cp * 0.5), Vector3(cp.length(), 0.030, 0.038), 0.008, Palette.STEEL_GRAY)
			b.add_torus(Transform3D(Basis.IDENTITY, cp + Vector3(0.0, 0.025, 0.0)), 0.095, 0.122, Palette.TENT_PECEL_ORANGE)
			b.add_cylinder(Transform3D(Basis.IDENTITY, cp + Vector3(0.0, 0.012, 0.0)), 0.034, 0.038, 0.048, Palette.RUBBER_DARK, 10)
		# Paket COD menggantung manis di bawah perut drone
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.115, 0.04)), Vector3(0.24, 0.11, 0.18), 0.014, Palette.PINE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.115, 0.132)), Vector3(0.23, 0.028, 0.010), 0.004, Palette.TENT_BAJA_RED)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.062, 0.04)), Vector3(0.045, 0.016, 0.184), Color("F4EEE0"))
	)
	body_mi.material_override = Palette.mat_matte()
	_dt_drone_pivot.add_child(body_mi)

	var lbl_cod := Label3D.new()
	lbl_cod.text = "COD"
	lbl_cod.font = Palette.font_display()
	lbl_cod.font_size = 38
	lbl_cod.outline_size = 8
	lbl_cod.modulate = Palette.TENT_BAJA_RED
	lbl_cod.outline_modulate = Palette.FLOUR_WHITE
	lbl_cod.pixel_size = 0.0018
	lbl_cod.position = Vector3(-0.072, -0.112, 0.145)
	_dt_drone_pivot.add_child(lbl_cod)

	var prop_mesh: ArrayMesh = MeshFactory.get_or_build("swb_dt_prop", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.18, 0.012, 0.024), 0.004, Palette.RUBBER_DARK)
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.024, 0.012, 0.18), 0.004, Palette.DARK_BROWN)
	)
	var rotor_pts: Array[Vector3] = [
		Vector3(-0.29, 0.052, -0.14),
		Vector3(0.29, 0.052, -0.14),
		Vector3(-0.29, 0.052, 0.16),
		Vector3(0.29, 0.052, 0.16),
	]
	for i: int in 4:
		var rp := Node3D.new()
		rp.position = rotor_pts[i]
		_dt_drone_pivot.add_child(rp)
		var pm := MeshInstance3D.new()
		pm.mesh = prop_mesh
		pm.material_override = Palette.mat_metal()
		rp.add_child(pm)
		_dt_rotors.append(rp)

	var beacon_mesh: ArrayMesh = MeshFactory.get_or_build("swb_dt_beacon", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_torus(Transform3D.IDENTITY, 0.058, 0.082, Palette.ACCENT_GOLD)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.012, 0.0)), Vector3(0.048, 0.036, 0.048), Palette.UI_CORAL)
	)
	var tape_mesh: ArrayMesh = MeshFactory.get_or_build("swb_dt_tape_cross", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, 0.65), Vector3.ZERO), Vector3(0.155, 0.018, 0.042), 0.005, Color("FAF7EE"))
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, -0.65), Vector3(0.0, 0.008, 0.0)), Vector3(0.155, 0.018, 0.042), 0.005, Color("EAE1CE"))
	)
	for i: int in 3:
		var ck := Node3D.new()
		ck.position = DRONE_CRACK_LOCAL[i]
		_dt_drone_pivot.add_child(ck)
		var bcn := MeshInstance3D.new()
		bcn.mesh = beacon_mesh
		bcn.material_override = Palette.mat_lamp()
		ck.add_child(bcn)
		var tp := MeshInstance3D.new()
		tp.mesh = tape_mesh
		tp.material_override = Palette.mat_matte()
		tp.visible = false
		ck.add_child(tp)
		_dt_cracks.append(ck)
		_dt_crack_beacon.append(bcn)
		_dt_crack_tape.append(tp)


# =============================================================================
# 6. V10 DRONE COD 2/2: IKAT LAKBAN PAKET (drone_cod)
# =============================================================================

func _build_drone_cod_rig() -> void:
	_g_drone_cod = _make_group("DroneCodGroup3D", "drone_cod")

	var shadows := MeshInstance3D.new()
	shadows.mesh = MeshFactory.get_or_build("swb_dc_shadows", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, 0.04)), 18, 0.46, 0.36)
	)
	shadows.material_override = Palette.mat_unshaded_alpha()
	_g_drone_cod.add_child(shadows)

	# Rangka Rel Dispenser Lakban (terinspirasi Alat Pres C-Clamp Stage 2!)
	var frame := MeshInstance3D.new()
	frame.mesh = MeshFactory.get_or_build("swb_dc_frame", func(b: MeshFactory.MeshBuilder) -> void:
		for sx: float in [-0.47, 0.47]:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 0.036, 0.04)), Vector3(0.11, 0.055, 0.22), 0.012, Palette.DARK_BROWN)
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(sx, 0.24, 0.04)), 0.028, 0.032, 0.40, Palette.STEEL_GRAY, 10)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.43, 0.04)), Vector3(1.04, 0.052, 0.088), 0.014, Palette.STEEL_GRAY)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.39, 0.04)), 0.018, 0.018, 0.96, Palette.CHROME_WARM, 10)
	)
	frame.material_override = Palette.mat_metal()
	_g_drone_cod.add_child(frame)

	_dc_box_pivot = Node3D.new()
	_dc_box_pivot.position = Vector3(0.0, 0.145, 0.06)
	_g_drone_cod.add_child(_dc_box_pivot)

	var box_mi := MeshInstance3D.new()
	box_mi.mesh = MeshFactory.get_or_build("swb_dc_box_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.56, 0.24, 0.40), 0.020, Color("C49154"))
		# Lipatan tutup kardus atas & strip fragile merah
		b.add_rounded_slab(Transform3D(Basis(Vector3.BACK, 0.08), Vector3(-0.14, 0.125, 0.0)), Vector3(0.28, 0.024, 0.38), 0.008, Palette.PINE)
		b.add_rounded_slab(Transform3D(Basis(Vector3.BACK, -0.08), Vector3(0.14, 0.125, 0.0)), Vector3(0.28, 0.024, 0.38), 0.008, Palette.PINE)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.125, 0.0)), Vector3(0.020, 0.032, 0.386), Palette.DARK_BROWN)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.068, 0.204)), Vector3(0.54, 0.036, 0.012), 0.004, Palette.TENT_BAJA_RED)
		# Label resi pengiriman putih dengan garis alamat
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.16, 0.035, 0.204)), Vector3(0.14, 0.092, 0.012), 0.005, Palette.FLOUR_WHITE)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.165, 0.056, 0.212)), Vector3(0.096, 0.012, 0.004), Palette.UI_ESPRESSO)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.175, 0.032, 0.212)), Vector3(0.078, 0.010, 0.004), Palette.UI_MUTED_INK)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.160, 0.012, 0.212)), Vector3(0.105, 0.010, 0.004), Palette.RUBBER_DARK)
	)
	box_mi.material_override = Palette.mat_matte()
	_dc_box_pivot.add_child(box_mi)

	var lbl_cod := Label3D.new()
	lbl_cod.text = "COD"
	lbl_cod.font = Palette.font_display()
	lbl_cod.font_size = 54
	lbl_cod.outline_size = 10
	lbl_cod.modulate = Palette.TENT_BAJA_RED
	lbl_cod.outline_modulate = Palette.FLOUR_WHITE
	lbl_cod.pixel_size = 0.0024
	lbl_cod.position = Vector3(0.09, 0.038, 0.214)
	_dc_box_pivot.add_child(lbl_cod)

	# Zona target hijau & emas tepat di atas tutup dus
	_dc_green_zone = MeshInstance3D.new()
	_dc_green_zone.mesh = MeshFactory.get_or_build("swb_dc_green", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(1.0, 0.020, 0.34), 0.006, Palette.UI_EMERALD)
	)
	_dc_green_zone.material_override = Palette.mat_matte()
	_dc_green_zone.position = Vector3(0.0, 0.138, 0.0)
	_dc_box_pivot.add_child(_dc_green_zone)

	_dc_gold_zone = MeshInstance3D.new()
	_dc_gold_zone.mesh = MeshFactory.get_or_build("swb_dc_gold", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(1.0, 0.026, 0.36), 0.006, Palette.ACCENT_GOLD)
	)
	_dc_gold_zone.material_override = Palette.mat_lamp()
	_dc_gold_zone.position = Vector3(0.0, 0.142, 0.0)
	_dc_box_pivot.add_child(_dc_gold_zone)

	_dc_sealed_strip = MeshInstance3D.new()
	_dc_sealed_strip.mesh = MeshFactory.get_or_build("swb_dc_seal", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.56, 0.022, 0.12), 0.006, Color("FAF7EE"))
	)
	_dc_sealed_strip.material_override = Palette.mat_matte()
	_dc_sealed_strip.position = Vector3(0.0, 0.148, 0.0)
	_dc_sealed_strip.visible = false
	_dc_box_pivot.add_child(_dc_sealed_strip)

	# Dispenser lakban berjalan di atas rel
	_dc_carriage = Node3D.new()
	_dc_carriage.position = Vector3(0.0, 0.41, 0.04)
	_g_drone_cod.add_child(_dc_carriage)

	_dc_dispenser = Node3D.new()
	_dc_carriage.add_child(_dc_dispenser)
	var disp_mi := MeshInstance3D.new()
	disp_mi.mesh = MeshFactory.get_or_build("swb_dc_disp", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.0)), Vector3(0.11, 0.088, 0.14), 0.014, Palette.TENT_PECEL_ORANGE)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.055, 0.0)), 0.028, 0.032, 0.08, Palette.STEEL_GRAY, 10)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.10, 0.0)), Vector3(0.09, 0.026, 0.13), 0.006, Palette.CHROME_WARM)
	)
	disp_mi.material_override = Palette.mat_matte()
	_dc_dispenser.add_child(disp_mi)

	_dc_tape_roll = MeshInstance3D.new()
	_dc_tape_roll.mesh = MeshFactory.get_or_build("swb_dc_roll", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.034, 0.068, Color("FAF7EE"))
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.034, 0.034, 0.042, Palette.PINE, 12)
	)
	_dc_tape_roll.position = Vector3(0.085, -0.048, 0.048)
	_dc_tape_roll.rotation_degrees = Vector3(0.0, 90.0, 0.0)
	_dc_tape_roll.material_override = Palette.mat_matte()
	_dc_dispenser.add_child(_dc_tape_roll)


# =============================================================================
# 7. V11 PESAWAT 1/2: ENGKOL MESIN BATUK (plane_crank)
# =============================================================================

func _build_plane_nose_mesh_child(parent: Node3D, cache_key_prefix: String) -> Node3D:
	var nose_pivot := Node3D.new()
	parent.add_child(nose_pivot)

	var body := MeshInstance3D.new()
	body.mesh = MeshFactory.get_or_build(cache_key_prefix + "_body", func(b: MeshFactory.MeshBuilder) -> void:
		# Sayap pendek kanan-kiri putih bergaris merah
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, -0.10)), Vector3(0.92, 0.062, 0.22), 0.022, Palette.FLOUR_WHITE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.34, 0.028, -0.10)), Vector3(0.11, 0.066, 0.224), 0.016, Palette.TENT_BAJA_RED)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.34, 0.028, -0.10)), Vector3(0.11, 0.066, 0.224), 0.016, Palette.TENT_BAJA_RED)
		# Badan hidung pesawat kuning-merah retro
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.03, -0.06)), 0.195, 0.175, 0.34, Palette.TRUK_YELLOW, 16)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.03, 0.115)), 0.172, 0.195, 0.055, Palette.TENT_BAJA_RED, 16)
		# Kaca kokpit mini di atas
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.20, -0.12)), Vector3(0.18, 0.11, 0.16), 0.028, Color("6AA7BD"))
		# Pipa knalpot kiri-kanan
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.20, -0.05, 0.01)), 0.026, 0.022, 0.11, Palette.RUBBER_DARK, 8)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.20, -0.05, 0.01)), 0.026, 0.022, 0.11, Palette.RUBBER_DARK, 8)
		# Balok kayu chock penyangga di meja
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.165, -0.05)), Vector3(0.32, 0.065, 0.28), 0.014, Palette.CARAMEL)
	)
	body.material_override = Palette.mat_matte()
	nose_pivot.add_child(body)

	var prop_pivot := Node3D.new()
	prop_pivot.position = Vector3(0.0, 0.03, 0.165)
	nose_pivot.add_child(prop_pivot)

	var prop_mi := MeshInstance3D.new()
	prop_mi.mesh = MeshFactory.get_or_build(cache_key_prefix + "_prop", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.088, 0.088, 0.095), Palette.TENT_BAJA_RED)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.025)), Vector3(0.54, 0.060, 0.024), 0.010, Palette.RUBBER_DARK)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.24, 0.0, 0.028)), Vector3(0.080, 0.062, 0.026), 0.008, Palette.ACCENT_GOLD)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.24, 0.0, 0.028)), Vector3(0.080, 0.062, 0.026), 0.008, Palette.ACCENT_GOLD)
	)
	prop_mi.material_override = Palette.mat_metal()
	prop_pivot.add_child(prop_mi)
	return prop_pivot


func _build_plane_crank_rig() -> void:
	_g_plane_crank = _make_group("PlaneCrankGroup3D", "plane_crank")

	var shadows := MeshInstance3D.new()
	shadows.mesh = MeshFactory.get_or_build("swb_pc_shadows", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.015, -0.02)), 18, 0.44, 0.36)
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(-0.34, 0.015, 0.24)), 12, 0.14, 0.28)
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.34, 0.015, 0.24)), 12, 0.14, 0.28)
	)
	shadows.material_override = Palette.mat_unshaded_alpha()
	_g_plane_crank.add_child(shadows)

	_pc_nose_pivot = Node3D.new()
	_pc_nose_pivot.position = Vector3(0.0, 0.175, -0.01)
	_pc_nose_pivot.scale = Vector3(0.84, 0.84, 0.84)
	_g_plane_crank.add_child(_pc_nose_pivot)
	_pc_prop_pivot = _build_plane_nose_mesh_child(_pc_nose_pivot, "swb_plane_nose")

	var sm_res: Dictionary = _build_puff_mm(_g_plane_crank, "PlaneCrankSmokeMM", SMOKE_COUNT, "swb_pc_smoke", Color(0.85, 0.82, 0.78, 0.76), 0.052)
	_pc_smoke_mm = sm_res["mm"] as MultiMesh
	_pc_smoke_mm_inst = sm_res["inst"] as MultiMeshInstance3D
	_pc_smoke_mm_inst.visible = false

	# Stasiun kiri: Tuas POMPA hijau
	var p_base := MeshInstance3D.new()
	p_base.mesh = MeshFactory.get_or_build("swb_pc_pump_base", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.34, 0.055, 0.24)), 0.070, 0.078, 0.09, Palette.UI_EMERALD_DARK, 12)
	)
	p_base.material_override = Palette.mat_matte()
	_g_plane_crank.add_child(p_base)
	_pc_pump_handle = Node3D.new()
	_pc_pump_handle.position = Vector3(-0.34, 0.16, 0.24)
	_g_plane_crank.add_child(_pc_pump_handle)
	var ph_mi := MeshInstance3D.new()
	ph_mi.mesh = MeshFactory.get_or_build("swb_pc_pump_h", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.04, 0.0)), 0.018, 0.018, 0.12, Palette.CHROME_WARM, 8)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.025, 0.0)), 0.026, 0.026, 0.16, Palette.UI_EMERALD, 10)
	)
	ph_mi.material_override = Palette.mat_matte()
	_pc_pump_handle.add_child(ph_mi)

	# Stasiun kanan: Engkol tangan merah
	var c_base := MeshInstance3D.new()
	c_base.mesh = MeshFactory.get_or_build("swb_pc_crank_base", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.34, 0.055, 0.24)), 0.070, 0.078, 0.09, Palette.UI_CORAL_DARK, 12)
	)
	c_base.material_override = Palette.mat_matte()
	_g_plane_crank.add_child(c_base)
	_pc_crank_arm = Node3D.new()
	_pc_crank_arm.position = Vector3(0.34, 0.12, 0.24)
	_g_plane_crank.add_child(_pc_crank_arm)
	var ca_mi := MeshInstance3D.new()
	ca_mi.mesh = MeshFactory.get_or_build("swb_pc_crank_h", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.06, 0.0, 0.0)), Vector3(0.14, 0.032, 0.034), 0.008, Palette.STEEL_GRAY)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.11, 0.048, 0.0)), 0.024, 0.024, 0.09, Palette.UI_CORAL, 10)
	)
	ca_mi.material_override = Palette.mat_matte()
	_pc_crank_arm.add_child(ca_mi)

	# Cincin & panah penunjuk terang di atas tuas hijau / merah aktif
	var pc_ring_mesh: ArrayMesh = _make_target_ring_mesh("swb_pc_ring", 0.095, 0.122, Palette.ACCENT_GOLD)
	_pc_ring_left = MeshInstance3D.new()
	_pc_ring_left.mesh = pc_ring_mesh
	_pc_ring_left.position = Vector3(-0.34, 0.025, 0.24)
	_pc_ring_left.material_override = Palette.mat_lamp()
	_g_plane_crank.add_child(_pc_ring_left)

	_pc_ring_right = MeshInstance3D.new()
	_pc_ring_right.mesh = pc_ring_mesh
	_pc_ring_right.position = Vector3(0.34, 0.025, 0.24)
	_pc_ring_right.material_override = Palette.mat_lamp()
	_g_plane_crank.add_child(_pc_ring_right)

	var pc_arrow_mesh: ArrayMesh = _make_pointer_arrow_mesh("swb_arrow_down_gold", Palette.ACCENT_GOLD, false)
	_pc_arrow_left = MeshInstance3D.new()
	_pc_arrow_left.mesh = pc_arrow_mesh
	_pc_arrow_left.position = Vector3(-0.34, 0.30, 0.24)
	_pc_arrow_left.material_override = Palette.mat_lamp()
	_g_plane_crank.add_child(_pc_arrow_left)

	_pc_arrow_right = MeshInstance3D.new()
	_pc_arrow_right.mesh = pc_arrow_mesh
	_pc_arrow_right.position = Vector3(0.34, 0.30, 0.24)
	_pc_arrow_right.material_override = Palette.mat_lamp()
	_g_plane_crank.add_child(_pc_arrow_right)

	# Dudukan papan 4 lampu indikator pemanasan mesin di depan chock
	var pip_board := MeshInstance3D.new()
	pip_board.mesh = MeshFactory.get_or_build("swb_pc_pip_board", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.032, 0.25)), Vector3(0.36, 0.036, 0.095), 0.012, Palette.DARK_BROWN)
	)
	pip_board.material_override = Palette.mat_matte()
	_g_plane_crank.add_child(pip_board)

	var pip_mesh: ArrayMesh = MeshFactory.get_or_build("swb_pc_pip", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.030, 0.030, 0.024), Palette.FLOUR_WHITE)
	)
	for i: int in 4:
		var pm := MeshInstance3D.new()
		pm.mesh = pip_mesh
		pm.position = Vector3(-0.12 + float(i) * 0.08, 0.058, 0.25)
		pm.material_override = Palette.mat_matte()
		_g_plane_crank.add_child(pm)
		_pc_pips.append(pm)


# =============================================================================
# 8. V11 PESAWAT 2/2: GAS LEPAS LANDAS (plane_launch)
# =============================================================================

func _build_plane_launch_rig() -> void:
	_g_plane_launch = _make_group("PlaneLaunchGroup3D", "plane_launch")

	var shadows := MeshInstance3D.new()
	shadows.mesh = MeshFactory.get_or_build("swb_pl_shadows_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(-0.24, 0.015, 0.02)), 18, 0.34, 0.36)
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.18, 0.015, 0.08)), 14, 0.20, 0.32)
		b.add_shadow_disc(Transform3D(Basis.IDENTITY, Vector3(0.45, 0.015, 0.14)), 14, 0.15, 0.32)
	)
	shadows.material_override = Palette.mat_unshaded_alpha()
	_g_plane_launch.add_child(shadows)

	_pl_nose_pivot = Node3D.new()
	_pl_nose_pivot.position = Vector3(-0.24, 0.175, 0.02)
	_pl_nose_pivot.rotation_degrees = Vector3(0.0, 14.0, 0.0)
	_pl_nose_pivot.scale = Vector3(0.76, 0.76, 0.76)
	_g_plane_launch.add_child(_pl_nose_pivot)
	_pl_prop_pivot = _build_plane_nose_mesh_child(_pl_nose_pivot, "swb_plane_nose")

	var sm_res: Dictionary = _build_puff_mm(_g_plane_launch, "PlaneLaunchSmokeMM", SMOKE_COUNT, "swb_pc_smoke", Color(0.85, 0.82, 0.78, 0.76), 0.052)
	_pl_smoke_mm = sm_res["mm"] as MultiMesh
	_pl_smoke_mm_inst = sm_res["inst"] as MultiMeshInstance3D

	# Tachometer Analog 3D digeser sedikit kiri agar tuas gas merah terlihat penuh & mudah digeser!
	var gauge_root := Node3D.new()
	gauge_root.position = Vector3(0.17, 0.04, 0.06)
	gauge_root.rotation_degrees = Vector3(-24.0, -8.0, 0.0)
	gauge_root.scale = Vector3(0.92, 0.92, 0.92)
	_g_plane_launch.add_child(gauge_root)

	var dial := MeshInstance3D.new()
	dial.mesh = MeshFactory.get_or_build("swb_pl_dial", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.055, 0.0)), 0.032, 0.038, 0.11, Palette.DARK_BROWN, 10)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.20, 0.0)), 0.160, 0.160, 0.050, Palette.DARK_BROWN, 20)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.20, 0.008)), 0.146, 0.146, 0.044, Palette.ACCENT_GOLD, 20)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.20, 0.018)), 0.126, 0.126, 0.036, Palette.FLOUR_WHITE, 20)
		for t_i: int in 7:
			var ang: float = PI * 1.25 - (float(t_i) / 6.0) * PI * 1.5
			var tp := Vector3(cos(ang) * 0.098, 0.20 + sin(ang) * 0.098, 0.038)
			b.add_box(Transform3D(Basis(Vector3.BACK, ang), tp), Vector3(0.022, 0.010, 0.008), Palette.UI_CORAL if t_i >= 5 else Palette.DARK_BROWN)
	)
	dial.material_override = Palette.mat_matte()
	gauge_root.add_child(dial)

	_pl_green_marker = MeshInstance3D.new()
	_pl_green_marker.mesh = MeshFactory.get_or_build("swb_pl_green_arc", func(b: MeshFactory.MeshBuilder) -> void:
		for g_i: int in 5:
			var r_v: float = lerpf(SpecialMinigameOverlay.PLANE_ZONE_MIN, SpecialMinigameOverlay.PLANE_ZONE_MAX, float(g_i) / 4.0)
			var ang: float = PI * 1.25 - r_v * PI * 1.5
			var p := Vector3(cos(ang) * 0.096, 0.20 + sin(ang) * 0.096, 0.036)
			b.add_rounded_slab(Transform3D(Basis(Vector3.BACK, ang), p), Vector3(0.034, 0.026, 0.010), 0.004, Palette.UI_EMERALD)
	)
	_pl_green_marker.material_override = Palette.mat_matte()
	gauge_root.add_child(_pl_green_marker)

	# Sayap hijau dinamis pada tachometer mengikuti upgrade Kompresor (compressor_level)!
	var pg_wing_mesh: ArrayMesh = MeshFactory.get_or_build("swb_pl_green_wing", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.034, 0.034, 0.010), 0.004, Palette.UI_EMERALD)
	)
	_pl_green_wing_l = Node3D.new()
	_pl_green_wing_l.position = Vector3(0.0, 0.20, 0.036)
	var pwl := MeshInstance3D.new()
	pwl.mesh = pg_wing_mesh
	pwl.position = Vector3(0.096, 0.0, 0.0)
	pwl.material_override = Palette.mat_matte()
	_pl_green_wing_l.add_child(pwl)
	_pl_green_wing_l.visible = false
	gauge_root.add_child(_pl_green_wing_l)

	_pl_green_wing_r = Node3D.new()
	_pl_green_wing_r.position = Vector3(0.0, 0.20, 0.036)
	var pwr := MeshInstance3D.new()
	pwr.mesh = pg_wing_mesh
	pwr.position = Vector3(0.096, 0.0, 0.0)
	pwr.material_override = Palette.mat_matte()
	_pl_green_wing_r.add_child(pwr)
	_pl_green_wing_r.visible = false
	gauge_root.add_child(_pl_green_wing_r)

	_pl_needle_pivot = Node3D.new()
	_pl_needle_pivot.position = Vector3(0.0, 0.20, 0.042)
	gauge_root.add_child(_pl_needle_pivot)
	var needle := MeshInstance3D.new()
	needle.mesh = MeshFactory.get_or_build("swb_pl_needle", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.020, 0.020, 0.018, Palette.DARK_BROWN, 10)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.046, 0.0, 0.0)), Vector3(0.092, 0.013, 0.008), Palette.UI_CORAL)
	)
	needle.material_override = Palette.mat_matte()
	_pl_needle_pivot.add_child(needle)

	# Kotak tuas gas besar & terpisah jelas di sisi kanan (mudah digeser naik-turun!)
	var q_box := MeshInstance3D.new()
	q_box.mesh = MeshFactory.get_or_build("swb_pl_quadrant_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.45, 0.075, 0.14)), Vector3(0.14, 0.125, 0.34), 0.018, Palette.DARK_BROWN)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.45, 0.140, 0.14)), Vector3(0.030, 0.014, 0.27), Color("1E1612"))
		# Strip zona hijau target di sepanjang alur atas tuas gas
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.405, 0.142, 0.075)), Vector3(0.022, 0.014, 0.085), 0.004, Palette.UI_EMERALD)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.495, 0.142, 0.075)), Vector3(0.022, 0.014, 0.085), 0.004, Palette.UI_EMERALD)
	)
	q_box.material_override = Palette.mat_matte()
	_g_plane_launch.add_child(q_box)

	_pl_throttle_pivot = Node3D.new()
	_pl_throttle_pivot.position = Vector3(0.45, 0.11, 0.14)
	_g_plane_launch.add_child(_pl_throttle_pivot)
	var th_stem := MeshInstance3D.new()
	th_stem.mesh = MeshFactory.get_or_build("swb_pl_throttle_stem", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.0)), 0.018, 0.018, 0.24, Palette.CHROME_WARM, 10)
	)
	th_stem.material_override = Palette.mat_metal()
	_pl_throttle_pivot.add_child(th_stem)

	_pl_throttle_knob = MeshInstance3D.new()
	_pl_throttle_knob.mesh = MeshFactory.get_or_build("swb_pl_throttle_knob", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.25, 0.0)), 0.044, 0.044, 0.13, Palette.TENT_BAJA_RED, 12)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.065, 0.25, 0.0)), Vector3(0.044, 0.044, 0.044), Palette.TENT_BAJA_RED)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.065, 0.25, 0.0)), Vector3(0.044, 0.044, 0.044), Palette.TENT_BAJA_RED)
	)
	_pl_throttle_knob.material_override = Palette.mat_matte()
	_pl_throttle_pivot.add_child(_pl_throttle_knob)

	# 3 chevron maju (-Z) beranimasi gelombang + bayangan hantu tuas meluncur ke depan!
	var chev_mesh: ArrayMesh = MeshFactory.get_or_build("swb_pl_chevron_fwd", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, 0.72), Vector3(-0.042, 0.0, 0.022)), Vector3(0.105, 0.020, 0.032), 0.006, Palette.ACCENT_GOLD)
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, -0.72), Vector3(0.042, 0.0, 0.022)), Vector3(0.105, 0.020, 0.032), 0.006, Palette.ACCENT_GOLD)
	)
	_pl_chevrons.clear()
	for ci: int in 3:
		var ch := MeshInstance3D.new()
		ch.mesh = chev_mesh
		ch.position = Vector3(0.45, 0.175 + float(ci) * 0.002, 0.12 - float(ci) * 0.095)
		ch.material_override = Palette.mat_lamp()
		_g_plane_launch.add_child(ch)
		_pl_chevrons.append(ch)

	# Siluet transparan T-bar meluncur dari posisi tuas merah menuju zona hijau (murni visual: GESER!)
	_pl_ghost_pivot = Node3D.new()
	_pl_ghost_pivot.position = Vector3(0.45, 0.11, 0.24)
	_g_plane_launch.add_child(_pl_ghost_pivot)
	var ghost_mi := MeshInstance3D.new()
	ghost_mi.mesh = MeshFactory.get_or_build("swb_pl_ghost_bar", func(b: MeshFactory.MeshBuilder) -> void:
		var gc := Color(1.0, 0.90, 0.42, 0.56)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.0)), 0.015, 0.015, 0.22, gc, 8)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.25, 0.0)), 0.040, 0.040, 0.125, gc, 10)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.062, 0.25, 0.0)), Vector3(0.040, 0.040, 0.040), gc)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.062, 0.25, 0.0)), Vector3(0.040, 0.040, 0.040), gc)
	)
	ghost_mi.material_override = Palette.mat_unshaded_alpha()
	_pl_ghost_pivot.add_child(ghost_mi)


# =============================================================================
# 9. V12 KAPAL LAUT 1/2: SUMBAT 3 AIR MANCUR (ship_leaks)
# =============================================================================

func _build_ship_water_tray(parent: Node3D, cache_prefix: String) -> Array[MeshInstance3D]:
	var water := MeshInstance3D.new()
	water.mesh = MeshFactory.get_or_build(cache_prefix + "_water_tray", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.032, 0.05)), Vector3(1.16, 0.044, 0.72), 0.018, Color(0.27, 0.67, 0.82, 0.84))
	)
	water.material_override = Palette.mat_unshaded_alpha()
	parent.add_child(water)

	var foam_mesh: ArrayMesh = MeshFactory.get_or_build("swb_water_ripple", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.18, 0.010, 0.032), 0.005, Color(0.92, 0.98, 1.0, 0.76))
	)
	var rips: Array[MeshInstance3D] = []
	for r_i: int in 4:
		var rm := MeshInstance3D.new()
		rm.mesh = foam_mesh
		rm.position = Vector3(-0.36 + float(r_i) * 0.24, 0.058, 0.28 - float(r_i % 2) * 0.14)
		rm.material_override = Palette.mat_unshaded_alpha()
		parent.add_child(rm)
		rips.append(rm)
	return rips


func _build_ship_hull_shared(ship_pivot: Node3D, open_deck: bool) -> void:
	var hull_key: String = "swb_ship_hull_open" if open_deck else "swb_ship_hull_closed"
	var hull := MeshInstance3D.new()
	hull.mesh = MeshFactory.get_or_build(hull_key + "_v2", func(b: MeshFactory.MeshBuilder) -> void:
		# Lunas merah bawah & dinding lambung biru laut
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.09, 0.0)), Vector3(0.82, 0.11, 0.34), 0.026, Palette.TENT_BAJA_RED)
		if open_deck:
			# Dek terbuka supaya air banjir kelihatan menggenang & menyusut!
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.145, 0.0)), Vector3(0.80, 0.028, 0.30), 0.010, Palette.PINE)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.23, 0.165)), Vector3(0.88, 0.18, 0.052), 0.016, Palette.ENAMEL_NAVY)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.23, -0.165)), Vector3(0.88, 0.18, 0.052), 0.016, Palette.ENAMEL_NAVY)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.42, 0.23, 0.0)), Vector3(0.065, 0.18, 0.36), 0.016, Palette.ENAMEL_NAVY)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.42, 0.23, 0.0)), Vector3(0.065, 0.18, 0.36), 0.016, Palette.ENAMEL_NAVY)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.32, 0.165)), Vector3(0.90, 0.022, 0.062), 0.008, Palette.CARAMEL)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.32, -0.165)), Vector3(0.90, 0.022, 0.062), 0.008, Palette.CARAMEL)
		else:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.225, 0.0)), Vector3(0.88, 0.18, 0.36), 0.026, Palette.ENAMEL_NAVY)
			# Haluan runcing di kanan & buritan di kiri
			b.add_rounded_slab(Transform3D(Basis(Vector3.UP, 0.78), Vector3(0.42, 0.21, 0.0)), Vector3(0.23, 0.17, 0.23), 0.020, Palette.ENAMEL_NAVY)
			# Kabin putih rendah & cerobong ringkas agar 100% di bawah teks petunjuk!
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.355, -0.02)), Vector3(0.38, 0.125, 0.22), 0.020, Palette.FLOUR_WHITE)
			for wx: float in [-0.18, -0.08, 0.02]:
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(wx, 0.365, 0.095)), Vector3(0.066, 0.048, 0.012), 0.005, Color("68A3BA"))
			# Cerobong asap merah-emas-hitam mungil
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.445, -0.04)), 0.052, 0.048, 0.095, Palette.TENT_BAJA_RED, 12)
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.450, -0.04)), 0.056, 0.056, 0.026, Palette.ACCENT_GOLD, 12)
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.488, -0.04)), 0.056, 0.054, 0.024, Palette.RUBBER_DARK, 12)
		# 3 lubang jendela bulat emas (portholes) dinaikkan di atas posisi tambalan ban
		for px: float in [-0.27, 0.0, 0.27]:
			var py: float = 0.282
			var pz: float = 0.194 if open_deck else 0.186
			b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(px, py, pz)), 0.030, 0.030, 0.016, Palette.ACCENT_GOLD, 12)
			b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(px, py, pz + 0.005)), 0.019, 0.019, 0.014, Color("68A3BA"), 10)
	)
	hull.material_override = Palette.mat_matte()
	ship_pivot.add_child(hull)


func _make_patch_tire_mesh() -> ArrayMesh:
	return MeshFactory.get_or_build("swb_ship_patch_tire", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.036, 0.072, Palette.RUBBER_DARK)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.038, 0.038, 0.026, Palette.CARAMEL, 10)
	)


func _build_ship_leaks_rig() -> void:
	_g_ship_leaks = _make_group("ShipLeaksGroup3D", "ship_leaks")
	_sl_ripples = _build_ship_water_tray(_g_ship_leaks, "swb_sl")

	_sl_ship_pivot = Node3D.new()
	_sl_ship_pivot.position = Vector3(0.0, 0.02, 0.04)
	_sl_ship_pivot.scale = Vector3(0.86, 0.86, 0.86)
	_g_ship_leaks.add_child(_sl_ship_pivot)
	_build_ship_hull_shared(_sl_ship_pivot, false)

	var hole_mesh: ArrayMesh = MeshFactory.get_or_build("swb_sl_hole", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.048, 0.052, 0.022, Color("1F4F72"), 12)
	)
	var ring_mesh: ArrayMesh = _make_target_ring_mesh("swb_sl_ring", 0.064, 0.088, Palette.ACCENT_GOLD)
	var patch_mesh: ArrayMesh = _make_patch_tire_mesh()

	for i: int in 3:
		var hn := Node3D.new()
		hn.position = SHIP_LEAK_LOCAL[i]
		_sl_ship_pivot.add_child(hn)
		var hm := MeshInstance3D.new()
		hm.mesh = hole_mesh
		hm.material_override = Palette.mat_matte()
		hn.add_child(hm)

		var rm := MeshInstance3D.new()
		rm.mesh = ring_mesh
		rm.rotation_degrees = Vector3(90.0, 0.0, 0.0)
		rm.position = Vector3(0.0, 0.0, 0.014)
		rm.material_override = Palette.mat_lamp()
		hn.add_child(rm)

		var pm := MeshInstance3D.new()
		pm.mesh = patch_mesh
		pm.position = Vector3(0.0, 0.0, 0.020)
		pm.material_override = Palette.mat_matte()
		pm.visible = false
		hn.add_child(pm)

		_sl_holes.append(hn)
		_sl_rings.append(rm)
		_sl_patches.append(pm)

	var drop_res: Dictionary = _build_puff_mm(_sl_ship_pivot, "ShipJetsMM", TOTAL_JET_DROPS, "swb_sl_drop_v2", Color(0.80, 0.96, 1.0, 0.92), 0.026)
	_sl_jets_mm = drop_res["mm"] as MultiMesh
	_sl_jets_mm_inst = drop_res["inst"] as MultiMeshInstance3D


# =============================================================================
# 10. V12 KAPAL LAUT 2/2: KURAS AIR DEK (ship_bail)
# =============================================================================

func _build_ship_bail_rig() -> void:
	_g_ship_bail = _make_group("ShipBailGroup3D", "ship_bail")
	_build_ship_water_tray(_g_ship_bail, "swb_sb")

	_sb_ship_pivot = Node3D.new()
	_sb_ship_pivot.position = Vector3(-0.04, 0.04, 0.0)
	_sb_ship_pivot.rotation_degrees = Vector3(14.0, 0.0, 0.0)
	_g_ship_bail.add_child(_sb_ship_pivot)
	_build_ship_hull_shared(_sb_ship_pivot, true)

	# 3 tambalan ban dalam dari Tahap 1 tetap menempel manis di lambung luar!
	var patch_mesh: ArrayMesh = _make_patch_tire_mesh()
	for i: int in 3:
		var pm := MeshInstance3D.new()
		pm.mesh = patch_mesh
		pm.position = SHIP_LEAK_LOCAL[i] + Vector3(0.0, 0.0, 0.012)
		pm.scale = Vector3(0.76, 0.76, 0.76)
		pm.material_override = Palette.mat_matte()
		_sb_ship_pivot.add_child(pm)

	# Volume air banjir di dalam dek terbuka (menyusut saat dikuras!)
	_sb_water_block = MeshInstance3D.new()
	_sb_water_block.mesh = MeshFactory.get_or_build("swb_sb_flood", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.5, 0.0)), Vector3(0.79, 1.0, 0.28), 0.010, Color(0.28, 0.72, 0.89, 0.80))
	)
	_sb_water_block.position = Vector3(0.0, 0.16, 0.0)
	_sb_water_block.scale = Vector3(1.0, 0.14, 1.0)
	_sb_water_block.material_override = Palette.mat_unshaded_alpha()
	_sb_ship_pivot.add_child(_sb_water_block)

	# Bebek kuning mungil ikut turun mengapung saat air dikuras!
	_sb_duck = MeshInstance3D.new()
	_sb_duck.mesh = MeshFactory.get_or_build("swb_sb_duck", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.028, 0.0)), Vector3(0.055, 0.036, 0.045), Palette.ACCENT_GOLD)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.034, 0.058, 0.0)), Vector3(0.030, 0.030, 0.030), Palette.ACCENT_GOLD)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.062, 0.054, 0.0)), Vector3(0.022, 0.012, 0.018), 0.004, Palette.TENT_PECEL_ORANGE)
	)
	_sb_duck.position = Vector3(-0.18, 0.29, 0.0)
	_sb_duck.material_override = Palette.mat_matte()
	_sb_ship_pivot.add_child(_sb_duck)

	# Pompa kuras kuningan & ember kuning di dek kanan (cerat melewati dinding lambung)
	var pump_base := MeshInstance3D.new()
	pump_base.mesh = MeshFactory.get_or_build("swb_sb_pump_base_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.28, 0.25, 0.0)), 0.052, 0.060, 0.24, Palette.ACCENT_GOLD, 12)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -0.82), Vector3(0.39, 0.355, 0.0)), 0.024, 0.028, 0.16, Palette.STEEL_GRAY, 10)
	)
	pump_base.material_override = Palette.mat_metal()
	_sb_ship_pivot.add_child(pump_base)

	_sb_pump_pivot = Node3D.new()
	_sb_pump_pivot.position = Vector3(0.28, 0.38, 0.0)
	_sb_ship_pivot.add_child(_sb_pump_pivot)
	var ph_mi := MeshInstance3D.new()
	ph_mi.mesh = MeshFactory.get_or_build("swb_sb_pump_h", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.0)), 0.018, 0.018, 0.16, Palette.CHROME_WARM, 8)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.10, 0.0)), 0.026, 0.026, 0.18, Palette.UI_CORAL, 10)
	)
	ph_mi.material_override = Palette.mat_matte()
	_sb_pump_pivot.add_child(ph_mi)

	_sb_pump_ring = MeshInstance3D.new()
	_sb_pump_ring.mesh = _make_target_ring_mesh("swb_sb_pump_ring", 0.095, 0.122, Palette.ACCENT_GOLD)
	_sb_pump_ring.position = Vector3(0.28, 0.34, 0.0)
	_sb_pump_ring.material_override = Palette.mat_lamp()
	_sb_ship_pivot.add_child(_sb_pump_ring)

	_sb_pump_arrow = MeshInstance3D.new()
	_sb_pump_arrow.mesh = _make_pointer_arrow_mesh("swb_arrow_down_gold", Palette.ACCENT_GOLD, false)
	_sb_pump_arrow.position = Vector3(0.28, 0.56, 0.0)
	_sb_pump_arrow.material_override = Palette.mat_lamp()
	_sb_ship_pivot.add_child(_sb_pump_arrow)

	var drop_res: Dictionary = _build_puff_mm(_sb_ship_pivot, "ShipBailDropsMM", BAIL_DROP_COUNT, "swb_sl_drop_v2", Color(0.80, 0.96, 1.0, 0.92), 0.026)
	_sb_drops_mm = drop_res["mm"] as MultiMesh
	_sb_drops_mm_inst = drop_res["inst"] as MultiMeshInstance3D
	_sb_drops_mm_inst.visible = false


# =============================================================================
# PUBLIC API & PROJECTION HELPERS
# =============================================================================

func hide_all() -> void:
	_active_kind = ""
	for k: String in _groups.keys():
		(_groups[k] as Node3D).visible = false
	if ext != null:
		ext.call("hide_all")
	if _spark_mm_inst != null:
		_spark_mm_inst.visible = false
	set_process(false)


func setup_stage(kind: String) -> void:
	hide_all()
	_active_kind = kind
	_anim_t = 0.0
	if ext != null and EXT_SCRIPT.is_ext_kind(kind):
		ext.set("camera", camera)
		ext.call("setup_stage", kind)
		set_process(true)
		return
	if _groups.has(kind):
		(_groups[kind] as Node3D).visible = true
	set_process(not kind.is_empty())

	# Reset visual per jenis
	match kind:
		"train_bolts":
			_tb_hit_mask = [false, false, false, false]
			_tb_mallet_t = 0.0
			_tb_error_shake = 0.0
		"train_steam":
			_ts_slam_t = 0.0
			_ts_error_shake = 0.0
		"heli_rotor":
			_hr_bolt_locked = [false, false]
			_hr_flash_t = 0.0
			_hr_clamp_t = 0.0
			_hr_error_shake = 0.0
		"heli_balance":
			_hb_ratio = 0.0
			_hb_expect_left = true
			_hb_kick_vel = 0.0
			_hb_kick_angle = 0.0
			_hb_error_shake = 0.0
		"drone_tape":
			_dt_fixed = [false, false, false]
			_dt_bump = Vector3.ZERO
			_dt_error_shake = 0.0
		"drone_cod":
			_dc_slam_t = 0.0
			_dc_error_shake = 0.0
			if _dc_sealed_strip != null:
				_dc_sealed_strip.visible = false
		"plane_crank":
			_pc_strokes = 0
			_pc_expect_left = true
			_pc_pump_imp = 0.0
			_pc_crank_imp = 0.0
			_pc_smoke_t = 1.0
			_pc_error_shake = 0.0
		"plane_launch":
			_pl_power = 0.0
			_pl_holding = false
			_pl_error_shake = 0.0
		"ship_leaks":
			_sl_plugged = [false, false, false]
			_sl_error_shake = 0.0
		"ship_bail":
			_sb_pct = 0.0
			_sb_holding = false
			_sb_stroke_imp = 0.0
			_sb_fling_t = 1.0
			_sb_error_shake = 0.0


func trigger_error_shake() -> void:
	match _active_kind:
		"train_bolts": _tb_error_shake = 0.28
		"train_steam": _ts_error_shake = 0.28
		"heli_rotor": _hr_error_shake = 0.28
		"heli_balance": _hb_error_shake = 0.28
		"drone_tape": _dt_error_shake = 0.28
		"drone_cod": _dc_error_shake = 0.28
		"plane_crank": _pc_error_shake = 0.28
		"plane_launch": _pl_error_shake = 0.28
		"ship_leaks": _sl_error_shake = 0.28
		"ship_bail": _sb_error_shake = 0.28
		_:
			if ext != null and EXT_SCRIPT.is_ext_kind(_active_kind):
				ext.call("trigger_error_shake")


func set_train_bolts_state(active_slot: int, hit_mask: Array[bool]) -> void:
	_tb_active_slot = clampi(active_slot, 0, 3)
	for i: int in 4:
		_tb_hit_mask[i] = hit_mask[i] if i < hit_mask.size() else false


func trigger_train_hit(slot_idx: int) -> void:
	_tb_mallet_slot = clampi(slot_idx, 0, 3)
	_tb_mallet_t = 0.26
	_emit_sparks(Vector3(TRAIN_SLOT_XS[_tb_mallet_slot], 0.22, 0.22))


func set_timing_bar_state(cursor: float, green_half: float, gold_half: float) -> void:
	if _active_kind == "train_steam":
		_ts_cursor = clampf(cursor, 0.0, 1.0)
		_ts_green_half = green_half
		_ts_gold_half = gold_half
		if _ts_green_slab != null:
			_ts_green_slab.scale.x = 0.86 * green_half * 2.0
		if _ts_gold_slab != null:
			_ts_gold_slab.scale.x = 0.86 * gold_half * 2.0
	elif _active_kind == "drone_cod":
		_dc_cursor = clampf(cursor, 0.0, 1.0)
		_dc_green_half = green_half
		_dc_gold_half = gold_half
		if _dc_green_zone != null:
			_dc_green_zone.scale.x = 0.56 * green_half * 2.0
		if _dc_gold_zone != null:
			_dc_gold_zone.scale.x = 0.56 * gold_half * 2.0


func trigger_timing_slam() -> void:
	if _active_kind == "train_steam":
		_ts_slam_t = 0.28
		_emit_sparks(Vector3((_ts_cursor - 0.5) * 0.86, 0.14, 0.25))
	elif _active_kind == "drone_cod":
		_dc_slam_t = 0.30
		if _dc_sealed_strip != null:
			_dc_sealed_strip.visible = true
		_emit_sparks(Vector3((_dc_cursor - 0.5) * 0.56, 0.29, 0.06))


func set_heli_rotor_state(angle: float, bolt_locked: Array[bool], zone_half_rad: float = SpecialMinigameOverlay.HELI_ZONE_HALF_RAD) -> void:
	_hr_angle = angle
	_hr_zone_half_rad = zone_half_rad
	var extra_rad: float = maxf(0.0, zone_half_rad - SpecialMinigameOverlay.HELI_ZONE_HALF_RAD)
	if _hr_zone_wing_l != null and _hr_zone_wing_r != null:
		var show_wings: bool = extra_rad > 0.02
		_hr_zone_wing_l.visible = show_wings
		_hr_zone_wing_r.visible = show_wings
		if show_wings:
			_hr_zone_wing_l.rotation.y = zone_half_rad - 0.14
			_hr_zone_wing_r.rotation.y = -(zone_half_rad - 0.14)
	for i: int in 2:
		_hr_bolt_locked[i] = bolt_locked[i] if i < bolt_locked.size() else false


func trigger_heli_lock() -> void:
	_hr_flash_t = 0.26
	_hr_clamp_t = 0.28
	_emit_sparks(Vector3(0.0, 0.14, 0.34))


func set_alt_state(strokes: int, target: int, expect_left: bool) -> void:
	var r: float = clampf(float(strokes) / maxf(1.0, float(target)), 0.0, 1.0)
	if _active_kind == "heli_balance":
		_hb_ratio = r
		_hb_expect_left = expect_left
	elif _active_kind == "plane_crank":
		_pc_strokes = strokes
		_pc_expect_left = expect_left


func trigger_alt_stroke(is_left: bool) -> void:
	if _active_kind == "heli_balance":
		_hb_kick_vel = -2.2 if is_left else 2.2
		_emit_sparks(Vector3(-0.37 if is_left else 0.37, 0.28, 0.02))
	elif _active_kind == "plane_crank":
		if is_left:
			_pc_pump_imp = 1.0
		else:
			_pc_crank_imp = 1.0
		_pc_smoke_t = 0.0
		if _pc_smoke_mm_inst != null:
			_pc_smoke_mm_inst.visible = true


func set_drone_tape_state(fixed: Array[bool]) -> void:
	for i: int in 3:
		_dt_fixed[i] = fixed[i] if i < fixed.size() else false


func trigger_drone_bump(idx: int) -> void:
	var rng_dir: float = -1.0 if (idx % 2 == 0) else 1.0
	_dt_bump = Vector3(rng_dir * 0.06, -0.03, 0.02)
	if idx >= 0 and idx < DRONE_CRACK_LOCAL.size() and _dt_drone_pivot != null:
		_emit_sparks(_dt_drone_pivot.position + DRONE_CRACK_LOCAL[idx])


func set_plane_launch_state(power: float, holding: bool, prop_angle: float, zone_min: float = SpecialMinigameOverlay.PLANE_ZONE_MIN, zone_max: float = SpecialMinigameOverlay.PLANE_ZONE_MAX) -> void:
	_pl_power = clampf(power, 0.0, 1.0)
	_pl_holding = holding
	_pl_prop_angle = prop_angle
	_pl_zone_min = zone_min
	_pl_zone_max = zone_max
	if _pl_green_wing_l != null and _pl_green_wing_r != null:
		var show_l: bool = zone_min < SpecialMinigameOverlay.PLANE_ZONE_MIN - 0.008
		var show_r: bool = zone_max > SpecialMinigameOverlay.PLANE_ZONE_MAX + 0.008
		_pl_green_wing_l.visible = show_l
		_pl_green_wing_r.visible = show_r
		if show_l:
			_pl_green_wing_l.rotation.z = PI * 1.25 - (zone_min + 0.02) * PI * 1.5
		if show_r:
			_pl_green_wing_r.rotation.z = PI * 1.25 - (zone_max - 0.02) * PI * 1.5


func set_ship_leaks_state(plugged: Array[bool]) -> void:
	for i: int in 3:
		_sl_plugged[i] = plugged[i] if i < plugged.size() else false


func trigger_ship_plug(idx: int) -> void:
	if idx >= 0 and idx < SHIP_LEAK_LOCAL.size() and _sl_ship_pivot != null:
		_emit_sparks(_sl_ship_pivot.position + SHIP_LEAK_LOCAL[idx] + Vector3(0.0, 0.0, 0.04))


func set_ship_bail_state(pct: float, holding: bool) -> void:
	_sb_pct = clampf(pct, 0.0, 1.0)
	_sb_holding = holding


func trigger_ship_bail_stroke() -> void:
	_sb_stroke_imp = 1.0
	_sb_fling_t = 0.0
	if _sb_drops_mm_inst != null:
		_sb_drops_mm_inst.visible = true


func get_train_slot_screen_pos(idx: int) -> Vector2:
	if camera == null or idx < 0 or idx >= _tb_spikes.size():
		return Vector2.ZERO
	return camera.unproject_position(_tb_spikes[idx].global_position + Vector3(0.0, 0.08, 0.0))


func get_drone_crack_screen_pos(idx: int) -> Vector2:
	if camera == null or idx < 0 or idx >= _dt_cracks.size():
		return Vector2.ZERO
	return camera.unproject_position(_dt_cracks[idx].global_position)


func get_ship_leak_screen_pos(idx: int) -> Vector2:
	if camera == null or idx < 0 or idx >= _sl_holes.size():
		return Vector2.ZERO
	return camera.unproject_position(_sl_holes[idx].global_position + Vector3(0.0, 0.0, 0.02))


func get_heli_lock_zone_screen_pos() -> Vector2:
	if camera == null or _hr_clamp_pivot == null:
		return Vector2.ZERO
	return camera.unproject_position(_hr_clamp_pivot.global_position + Vector3(0.0, 0.05, 0.08))


func get_heli_pad_screen_pos(is_left: bool) -> Vector2:
	var pad: MeshInstance3D = _hb_left_pad if is_left else _hb_right_pad
	if camera == null or pad == null:
		return Vector2.ZERO
	return camera.unproject_position(pad.global_position + Vector3(0.0, 0.05, 0.0))


func get_plane_lever_screen_pos(is_left: bool) -> Vector2:
	var target: Node3D = _pc_pump_handle if is_left else _pc_crank_arm
	if camera == null or target == null:
		return Vector2.ZERO
	return camera.unproject_position(target.global_position)


func get_plane_throttle_screen_pos() -> Vector2:
	if camera == null or _pl_throttle_pivot == null:
		return Vector2.ZERO
	return camera.unproject_position(_pl_throttle_pivot.global_position + Vector3(0.0, 0.22, 0.0))


func get_ship_pump_screen_pos() -> Vector2:
	if camera == null or _sb_pump_pivot == null:
		return Vector2.ZERO
	return camera.unproject_position(_sb_pump_pivot.global_position + Vector3(0.0, 0.06, 0.0))


# =============================================================================
# PER-FRAME 3D ANIMATIONS
# =============================================================================

func _process(delta: float) -> void:
	if _active_kind.is_empty():
		return
	_anim_t += delta
	var reduced: bool = GameManager != null and GameManager.is_reduced_motion()

	# Spark burst helper
	if _spark_mm_inst != null and _spark_mm_inst.visible:
		_spark_t += delta * 3.4
		if _spark_t >= 1.0:
			_spark_mm_inst.visible = false
		else:
			var sc: float = maxf(0.05, (1.0 - _spark_t) * 1.15)
			for i: int in SPARK_COUNT:
				var a: float = TAU * float(i) / float(SPARK_COUNT) + 0.35
				var p: Vector3 = _spark_origin + Vector3(cos(a) * _spark_t * 0.22, sin(_spark_t * PI) * 0.14 + float(i % 2) * 0.04, sin(a) * _spark_t * 0.16)
				_spark_mm.set_instance_transform(i, Transform3D(Basis(Vector3.UP, a).scaled(Vector3(sc, sc, sc)), p))

	match _active_kind:
		"train_bolts": _tick_train_bolts(delta, reduced)
		"train_steam": _tick_train_steam(delta, reduced)
		"heli_rotor": _tick_heli_rotor(delta)
		"heli_balance": _tick_heli_balance(delta, reduced)
		"drone_tape": _tick_drone_tape(delta, reduced)
		"drone_cod": _tick_drone_cod(delta)
		"plane_crank": _tick_plane_crank(delta)
		"plane_launch": _tick_plane_launch(delta)
		"ship_leaks": _tick_ship_leaks(delta)
		"ship_bail": _tick_ship_bail(delta)
		_:
			if ext != null and EXT_SCRIPT.is_ext_kind(_active_kind):
				ext.set("camera", camera)
				ext.call("tick", delta, reduced)


func _tick_train_bolts(delta: float, reduced: bool) -> void:
	_tb_error_shake = maxf(0.0, _tb_error_shake - delta)
	var shk: float = sin(_anim_t * 58.0) * 0.025 if _tb_error_shake > 0.0 else 0.0
	_g_train_bolts.position.x = shk

	var pulse: float = 1.0 + sin(_anim_t * 10.0) * 0.12
	for i: int in 4:
		var is_active: bool = (i == _tb_active_slot)
		var is_hit: bool = _tb_hit_mask[i]
		var bounce_y: float = 0.0
		if is_active:
			bounce_y = (0.095 if reduced else 0.055 + absf(sin(_anim_t * 7.5)) * 0.095)
			_tb_spike_caps[i].mesh = _tb_mesh_cap_gold
			_tb_spike_caps[i].material_override = Palette.mat_lamp()
		elif is_hit:
			bounce_y = -0.028
			_tb_spike_caps[i].mesh = _tb_mesh_cap_done
			_tb_spike_caps[i].material_override = Palette.mat_matte()
		else:
			bounce_y = -0.012
			_tb_spike_caps[i].mesh = _tb_mesh_cap_idle
			_tb_spike_caps[i].material_override = Palette.mat_metal()
		_tb_spikes[i].position.y = lerpf(_tb_spikes[i].position.y, 0.11 + bounce_y, minf(1.0, delta * 18.0))
		_tb_rings[i].visible = is_active
		if is_active:
			_tb_rings[i].scale = Vector3(pulse, 1.0, pulse)
			_tb_rings[i].rotate_y(delta * 3.0)

	if _tb_mallet_t > 0.0:
		_tb_mallet_t = maxf(0.0, _tb_mallet_t - delta)
		var prog: float = 1.0 - (_tb_mallet_t / 0.26)
		var sx: float = TRAIN_SLOT_XS[_tb_mallet_slot]
		var swing: float = sin(prog * PI)
		_tb_mallet_pivot.position = Vector3(sx + 0.08, lerpf(0.38, 0.24, swing), 0.22)
		_tb_mallet_pivot.rotation_degrees = Vector3(0.0, 0.0, lerpf(-38.0, 26.0, swing))
	else:
		var tx: float = TRAIN_SLOT_XS[_tb_active_slot] + 0.16
		_tb_mallet_pivot.position = _tb_mallet_pivot.position.lerp(Vector3(tx, 0.42 + sin(_anim_t * 4.5) * 0.015, 0.20), minf(1.0, delta * 10.0))
		_tb_mallet_pivot.rotation_degrees = _tb_mallet_pivot.rotation_degrees.lerp(Vector3(0.0, 0.0, -34.0), minf(1.0, delta * 10.0))


func _tick_train_steam(delta: float, reduced: bool) -> void:
	_ts_error_shake = maxf(0.0, _ts_error_shake - delta)
	_ts_slam_t = maxf(0.0, _ts_slam_t - delta)
	_g_train_steam.position.x = sin(_anim_t * 58.0) * 0.022 if _ts_error_shake > 0.0 else 0.0
	if _ts_boiler_pivot != null:
		var chug: float = 0.0 if reduced else sin(_anim_t * 20.0) * 0.008
		_ts_boiler_pivot.position.y = 0.165 + chug

	_ts_carriage.position.x = (_ts_cursor - 0.5) * 0.86
	var slam: float = sin((_ts_slam_t / 0.28) * PI) if _ts_slam_t > 0.0 else 0.0
	_ts_valve_lever.position.y = 0.105 - slam * 0.048

	for i: int in STEAM_COUNT:
		var ph: float = fmod(_anim_t * 1.15 + float(i) / float(STEAM_COUNT), 1.0)
		var p := Vector3(0.13 - ph * 0.22 + sin(_anim_t * 3.0 + float(i)) * 0.032, 0.44 + ph * 0.22, -0.10 + cos(float(i)) * 0.03)
		var sc: float = maxf(0.06, sin(ph * PI) * (1.1 + ph * 0.5))
		_ts_steam_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), p))


func _tick_heli_rotor(delta: float) -> void:
	_hr_error_shake = maxf(0.0, _hr_error_shake - delta)
	_hr_flash_t = maxf(0.0, _hr_flash_t - delta)
	_hr_clamp_t = maxf(0.0, _hr_clamp_t - delta)
	_g_heli_rotor.position.x = sin(_anim_t * 58.0) * 0.022 if _hr_error_shake > 0.0 else 0.0

	_hr_hub_pivot.rotation.y = -_hr_angle
	_hr_zone_arc.material_override = Palette.mat_lamp()
	var clamp_push: float = sin((_hr_clamp_t / 0.28) * PI) * 0.09 if _hr_clamp_t > 0.0 else 0.0
	_hr_clamp_pivot.position.z = 0.44 - clamp_push

	var any_in_zone: bool = false
	for i: int in 2:
		var locked: bool = _hr_bolt_locked[i]
		var cur_ang: float = wrapf(_hr_angle + _hr_bolt_angles[i], 0.0, TAU)
		var in_zone: bool = (not locked) and absf(angle_difference(cur_ang, PI * 0.5)) <= _hr_zone_half_rad
		if locked:
			_hr_bolts[i].mesh = _hr_mesh_bolt_green
			_hr_bolts[i].material_override = Palette.mat_matte()
			_hr_bolt_glows[i].visible = false
		elif in_zone:
			any_in_zone = true
			_hr_bolts[i].mesh = _hr_mesh_bolt_gold
			_hr_bolts[i].material_override = Palette.mat_lamp()
			_hr_bolt_glows[i].visible = true
		else:
			_hr_bolts[i].mesh = _hr_mesh_bolt_red
			_hr_bolts[i].material_override = Palette.mat_metal()
			_hr_bolt_glows[i].visible = false
	if _hr_guide_arrow != null:
		var a_sc: float = 1.10 if any_in_zone else 0.80
		_hr_guide_arrow.scale = Vector3(a_sc, a_sc, a_sc)
		_hr_guide_arrow.position.y = (0.20 if any_in_zone else 0.22) + sin(_anim_t * 10.0) * 0.025


func _tick_heli_balance(delta: float, reduced: bool) -> void:
	_hb_error_shake = maxf(0.0, _hb_error_shake - delta)
	_g_heli_balance.position.x = sin(_anim_t * 58.0) * 0.022 if _hb_error_shake > 0.0 else 0.0

	_hb_kick_vel = lerpf(_hb_kick_vel, 0.0, minf(1.0, delta * 9.0))
	_hb_kick_angle = lerpf(_hb_kick_angle + _hb_kick_vel * delta, 0.0, minf(1.0, delta * 7.0))
	var wobble: float = 0.0 if reduced else (1.0 - _hb_ratio) * sin(_anim_t * 9.5) * 0.24
	var tilt: float = wobble + _hb_kick_angle
	_hb_beam_pivot.rotation.z = tilt
	_hb_tail_rotor.rotation.z += delta * (14.0 + _hb_ratio * 10.0)
	_hb_bubble_ball.position.x = clampf(-tilt * 0.34, -0.095, 0.095)

	var pulse: float = 1.0 + sin(_anim_t * 11.0) * 0.14
	var bob: float = sin(_anim_t * 8.5) * 0.04
	_hb_left_ring.visible = _hb_expect_left
	_hb_right_ring.visible = not _hb_expect_left
	_hb_arrow_left.visible = _hb_expect_left
	_hb_arrow_right.visible = not _hb_expect_left
	if _hb_expect_left:
		_hb_left_ring.scale = Vector3(pulse, 1.0, pulse)
		_hb_arrow_left.position.y = 0.20 + bob
		_hb_arrow_left.scale = Vector3(1.15, 1.15, 1.15)
	else:
		_hb_right_ring.scale = Vector3(pulse, 1.0, pulse)
		_hb_arrow_right.position.y = 0.20 + bob
		_hb_arrow_right.scale = Vector3(1.15, 1.15, 1.15)


func _tick_drone_tape(delta: float, reduced: bool) -> void:
	_dt_error_shake = maxf(0.0, _dt_error_shake - delta)
	_dt_bump = _dt_bump.lerp(Vector3.ZERO, minf(1.0, delta * 11.0))
	var hover: Vector3 = Vector3.ZERO if reduced else Vector3(sin(_anim_t * 1.9) * 0.075, sin(_anim_t * 3.8) * 0.028, cos(_anim_t * 2.3) * 0.035)
	var shk: float = sin(_anim_t * 58.0) * 0.025 if _dt_error_shake > 0.0 else 0.0
	_dt_drone_pivot.position = Vector3(0.0 + shk, 0.24, 0.04) + hover + _dt_bump
	_dt_drone_pivot.rotation_degrees = Vector3(cos(_anim_t * 2.5) * 4.5, 0.0, -hover.x * 45.0)
	_dt_shadow.position = Vector3(_dt_drone_pivot.position.x, 0.016, _dt_drone_pivot.position.z)

	for i: int in 4:
		_dt_rotors[i].rotate_y(delta * 26.0 * (1.0 if i % 2 == 0 else -1.0))

	var pulse: float = 1.0 + sin(_anim_t * 12.0) * 0.14
	for i: int in 3:
		var fixed: bool = _dt_fixed[i]
		_dt_crack_beacon[i].visible = not fixed
		_dt_crack_tape[i].visible = fixed
		if not fixed:
			_dt_crack_beacon[i].scale = Vector3(pulse, 1.0, pulse)


func _tick_drone_cod(delta: float) -> void:
	_dc_error_shake = maxf(0.0, _dc_error_shake - delta)
	_dc_slam_t = maxf(0.0, _dc_slam_t - delta)
	_g_drone_cod.position.x = sin(_anim_t * 58.0) * 0.022 if _dc_error_shake > 0.0 else 0.0

	_dc_carriage.position.x = (_dc_cursor - 0.5) * 0.56
	var slam: float = sin((_dc_slam_t / 0.30) * PI) if _dc_slam_t > 0.0 else 0.0
	_dc_dispenser.position.y = -slam * 0.12
	_dc_tape_roll.rotate_z(-delta * 6.0)
	var bob: float = sin(_anim_t * 5.0) * 0.008
	_dc_box_pivot.position.y = 0.145 + bob


func _tick_plane_crank(delta: float) -> void:
	_pc_error_shake = maxf(0.0, _pc_error_shake - delta)
	_pc_pump_imp = maxf(0.0, _pc_pump_imp - delta * 4.5)
	_pc_crank_imp = maxf(0.0, _pc_crank_imp - delta * 4.0)
	_g_plane_crank.position.x = sin(_anim_t * 58.0) * 0.022 if _pc_error_shake > 0.0 else 0.0

	var spd: float = 4.5 + float(_pc_strokes) * 4.5
	_pc_prop_angle = wrapf(_pc_prop_angle + delta * spd, 0.0, TAU)
	_pc_prop_pivot.rotation.z = _pc_prop_angle
	_pc_nose_pivot.position.y = 0.175 + sin(_anim_t * (12.0 + float(_pc_strokes) * 3.0)) * 0.006

	_pc_pump_handle.position.y = 0.16 - sin(_pc_pump_imp * PI) * 0.068
	_pc_crank_arm.rotation.y += delta * (14.0 * _pc_crank_imp + (2.0 if not _pc_expect_left else 0.0))

	var pc_pulse: float = 1.0 + sin(_anim_t * 11.0) * 0.14
	var pc_bob: float = sin(_anim_t * 8.5) * 0.036
	_pc_ring_left.visible = _pc_expect_left
	_pc_arrow_left.visible = _pc_expect_left
	_pc_ring_right.visible = not _pc_expect_left
	_pc_arrow_right.visible = not _pc_expect_left
	if _pc_expect_left:
		_pc_ring_left.scale = Vector3(pc_pulse, 1.0, pc_pulse)
		_pc_arrow_left.position.y = 0.30 + pc_bob
	else:
		_pc_ring_right.scale = Vector3(pc_pulse, 1.0, pc_pulse)
		_pc_arrow_right.position.y = 0.30 + pc_bob

	for i: int in 4:
		_pc_pips[i].material_override = Palette.mat_lamp() if i < _pc_strokes else Palette.mat_matte()

	if _pc_smoke_mm_inst != null and _pc_smoke_mm_inst.visible:
		_pc_smoke_t += delta * 2.2
		if _pc_smoke_t >= 1.0:
			_pc_smoke_mm_inst.visible = false
		else:
			var sc: float = maxf(0.05, sin(_pc_smoke_t * PI) * 1.1)
			for i: int in SMOKE_COUNT:
				var side: float = -1.0 if i % 2 == 0 else 1.0
				var p := Vector3(side * (0.24 + _pc_smoke_t * 0.22 + float(i / 2) * 0.04), 0.16 + _pc_smoke_t * 0.22, -0.02 + float(i % 3 - 1) * 0.04)
				_pc_smoke_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), p))


func _tick_plane_launch(delta: float) -> void:
	_pl_error_shake = maxf(0.0, _pl_error_shake - delta)
	_g_plane_launch.position.x = sin(_anim_t * 58.0) * 0.022 if _pl_error_shake > 0.0 else 0.0

	_pl_prop_pivot.rotation.z = _pl_prop_angle
	var rumble: float = (0.004 + _pl_power * 0.014) if _pl_holding else 0.002
	_pl_nose_pivot.position = Vector3(-0.24 + sin(_anim_t * 60.0) * rumble, 0.175 + cos(_anim_t * 54.0) * rumble, 0.02)
	# Geser tuas ke belakang (z=+0.24) = 0%, geser ke depan/atas (z=+0.02) = 100%!
	_pl_throttle_pivot.position.z = lerpf(0.24, 0.02, _pl_power)
	_pl_throttle_pivot.rotation.x = lerpf(0.32, -0.32, _pl_power)
	var in_green: bool = (_pl_power >= _pl_zone_min and _pl_power <= _pl_zone_max + 0.06)
	if _pl_throttle_knob != null:
		_pl_throttle_knob.material_override = Palette.mat_lamp() if in_green else Palette.mat_matte()
	# Gelombang chevron maju di depan jalur tuas (dari belakang ke zona hijau)
	for ci: int in _pl_chevrons.size():
		var ch: MeshInstance3D = _pl_chevrons[ci]
		ch.visible = not in_green
		if not in_green:
			var wave: float = fmod(_anim_t * 2.2 - float(ci) * 0.28 + 10.0, 1.0)
			var active_w: float = clampf(1.0 - absf(wave - 0.25) * 2.6, 0.0, 1.0)
			var cs: float = 0.88 + active_w * 0.42
			ch.scale = Vector3(cs, 1.0, cs)
			ch.material_override = Palette.mat_lamp() if active_w > 0.35 else Palette.mat_matte()
	# Animasi bayangan hantu tuas meluncur maju ke zona hijau (72%) sebelum pemain mulai menggeser
	if _pl_ghost_pivot != null:
		var show_ghost: bool = (not _pl_holding) and (_pl_power < 0.22) and (not in_green)
		_pl_ghost_pivot.visible = show_ghost
		if show_ghost:
			var gp: float = ease(fmod(_anim_t * 0.85, 1.0), -1.6)
			var target_p: float = lerpf(_pl_power, (_pl_zone_min + _pl_zone_max) * 0.5, gp)
			_pl_ghost_pivot.position.z = lerpf(0.24, 0.02, target_p)
			_pl_ghost_pivot.rotation.x = lerpf(0.32, -0.32, target_p)
			var g_sc: float = clampf(sin(gp * PI) * 1.35, 0.05, 1.0)
			_pl_ghost_pivot.scale = Vector3(g_sc, 1.0, g_sc)
	var jitter: float = sin(_anim_t * 58.0) * 0.04 if _pl_holding else 0.0
	_pl_needle_pivot.rotation.z = PI * 1.25 - _pl_power * PI * 1.5 + jitter

	for i: int in SMOKE_COUNT:
		var ph: float = fmod(_anim_t * (1.2 + _pl_power * 2.2) + float(i) / float(SMOKE_COUNT), 1.0)
		var side: float = -1.0 if i % 2 == 0 else 1.0
		var p := Vector3(-0.24 + side * (0.18 + ph * 0.24), 0.14 + ph * 0.20, -0.04 - ph * 0.16)
		var sc: float = maxf(0.05, sin(ph * PI) * (0.55 + _pl_power * 0.9))
		_pl_smoke_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), p))


func _tick_ship_leaks(delta: float) -> void:
	_sl_error_shake = maxf(0.0, _sl_error_shake - delta)
	_g_ship_leaks.position.x = sin(_anim_t * 58.0) * 0.022 if _sl_error_shake > 0.0 else 0.0

	_sl_ship_pivot.rotation.z = sin(_anim_t * 2.4) * 0.045
	_sl_ship_pivot.position.y = 0.02 + cos(_anim_t * 3.1) * 0.010
	for r_i: int in _sl_ripples.size():
		_sl_ripples[r_i].position.x = fmod(_anim_t * 0.28 + float(r_i) * 0.30, 1.12) - 0.56

	var pulse: float = 1.0 + sin(_anim_t * 11.0) * 0.14
	for h_i: int in 3:
		var plugged: bool = _sl_plugged[h_i]
		_sl_rings[h_i].visible = not plugged
		_sl_patches[h_i].visible = plugged
		if not plugged:
			_sl_rings[h_i].scale = Vector3(pulse, 1.0, pulse)
		var base_p: Vector3 = SHIP_LEAK_LOCAL[h_i]
		for d_i: int in JET_DROPS_PER_HOLE:
			var inst_idx: int = h_i * JET_DROPS_PER_HOLE + d_i
			if plugged:
				_sl_jets_mm.set_instance_transform(inst_idx, Transform3D(Basis.IDENTITY.scaled(Vector3(0.001, 0.001, 0.001)), Vector3(0.0, -5.0, 0.0)))
			else:
				var ph: float = fmod(_anim_t * 2.1 + float(d_i) / float(JET_DROPS_PER_HOLE), 1.0)
				var spread: float = (float(d_i % 2) * 2.0 - 1.0) * 0.035
				var p := base_p + Vector3(spread * ph, sin(ph * PI) * 0.20, 0.03 + ph * 0.26)
				var sc: float = maxf(0.15, (1.0 - ph * 0.45) * 1.15)
				_sl_jets_mm.set_instance_transform(inst_idx, Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), p))


func _tick_ship_bail(delta: float) -> void:
	_sb_error_shake = maxf(0.0, _sb_error_shake - delta)
	_sb_stroke_imp = maxf(0.0, _sb_stroke_imp - delta * 5.0)
	_g_ship_bail.position.x = sin(_anim_t * 58.0) * 0.022 if _sb_error_shake > 0.0 else 0.0

	var remain: float = maxf(0.015, 1.0 - _sb_pct)
	_sb_water_block.scale.y = lerpf(_sb_water_block.scale.y, remain * 0.145, minf(1.0, delta * 12.0))
	_sb_water_block.visible = (_sb_pct < 0.99)
	_sb_duck.position.y = 0.165 + _sb_water_block.scale.y + sin(_anim_t * 5.0) * 0.006
	_sb_duck.rotation.z = sin(_anim_t * 3.8) * 0.12

	var plunge: float = 0.0
	if _sb_holding:
		plunge = 0.055 * (0.5 + 0.5 * sin(_anim_t * 16.0))
	elif _sb_stroke_imp > 0.01:
		plunge = 0.068 * sin(_sb_stroke_imp * PI)
	_sb_pump_pivot.position.y = 0.38 - plunge
	var sb_pulse: float = 1.0 + sin(_anim_t * 11.0) * 0.14
	if _sb_pump_ring != null:
		_sb_pump_ring.scale = Vector3(sb_pulse, 1.0, sb_pulse)
	if _sb_pump_arrow != null:
		_sb_pump_arrow.position.y = 0.58 + sin(_anim_t * 9.0) * 0.040

	if _sb_holding:
		_sb_fling_t = fmod(_sb_fling_t + delta * 2.2, 1.0)
		_sb_drops_mm_inst.visible = true
	elif _sb_drops_mm_inst.visible:
		_sb_fling_t += delta * 2.5
		if _sb_fling_t >= 1.0:
			_sb_drops_mm_inst.visible = false
	if _sb_drops_mm_inst.visible:
		for i: int in BAIL_DROP_COUNT:
			var ph: float = fmod(_sb_fling_t + float(i) / float(BAIL_DROP_COUNT), 1.0)
			var p := Vector3(0.40 + ph * 0.28, 0.32 + sin(ph * PI) * 0.16 - ph * 0.24, sin(float(i)) * 0.06)
			var sc: float = maxf(0.15, (1.0 - ph * 0.35) * 1.1)
			_sb_drops_mm.set_instance_transform(i, Transform3D(Basis.IDENTITY.scaled(Vector3(sc, sc, sc)), p))
