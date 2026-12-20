class_name WorkshopScene3D
extends Node3D

## Diorama 3D bengkel tambal ban bergaya Crumbtown (VISUAL_STYLE_GUIDE.md).
## - Mengatur WorldEnvironment (Filmic, warna latar #F5E6CA, tanpa shadow/SSAO/glow/fog).
## - Mengatur DirectionalLight3D (-52°, -135°, 0°) + OmniLight3D hangat tanpa bayangan.
## - Membangun bengkel pinggir jalan sejajar trotoar & jalan aspal (tanpa pola papan catur),
##   beratap kanopi bergelombang (4 varian upgrade kosmetik), dilengkapi meja kerja, kompresor,
##   rak ban, papan perkakas, ember air cek bocor, plang ban bekas di trotoar kiri, pohon pot, & lampu jalan.
## - Karakter chibi mekanik 0.90 m berdiri rapi di atas trotoar (tidak di lajur jalan aspal).
## - Menjalankan Shader Warmup & memegang MaterialKeep agar bebas stutter kompilasi GLES3.

class TireSignCanvas:
	extends Control

	var paint_col: Color = Color("F7F4EC")
	var outline_col: Color = Color("1E1A18")

	func _draw() -> void:
		var cx: float = size.x * 0.5
		var cy: float = size.y * 0.5
		var px_per_m: float = size.x / 0.94
		var r_px: float = 0.330 * px_per_m
		var disp_font: Font = Palette.font_display()
		if disp_font == null:
			return

		var top_letters: Array[String] = ["T", "A", "M", "B", "A", "L"]
		var top_angles_deg: Array[float] = [68.0, 41.0, 14.0, -14.0, -41.0, -68.0]
		var top_wobble: Array[float] = [2.2, -1.8, 1.4, -2.0, 1.6, -2.2]
		var top_fsz: int = int(round(48.0 * 0.0038 * px_per_m))
		var top_asc: float = disp_font.get_ascent(top_fsz)
		var top_desc: float = disp_font.get_descent(top_fsz)
		var top_off_y: float = (top_asc - top_desc) * 0.5
		for i: int in top_letters.size():
			var ang: float = deg_to_rad(top_angles_deg[i])
			var p2d := Vector2(cx - sin(ang) * r_px, cy - cos(ang) * r_px)
			var rot2d: float = -(ang + deg_to_rad(top_wobble[i]))
			var ch: String = top_letters[i]
			var sz: Vector2 = disp_font.get_string_size(ch, HORIZONTAL_ALIGNMENT_LEFT, -1, top_fsz)
			draw_set_transform(p2d, rot2d, Vector2.ONE)
			var dp := Vector2(-sz.x * 0.5, top_off_y)
			draw_string_outline(disp_font, dp, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, top_fsz, 8, outline_col)
			draw_string(disp_font, dp, ch, HORIZONTAL_ALIGNMENT_LEFT, -1, top_fsz, paint_col)

		var bot_letters: Array[String] = ["B", "A", "N"]
		var bot_angles_deg: Array[float] = [-35.0, 0.0, 35.0]
		var bot_wobble: Array[float] = [-2.0, 1.5, 2.2]
		var bot_fsz: int = int(round(50.0 * 0.0040 * px_per_m))
		var bot_asc: float = disp_font.get_ascent(bot_fsz)
		var bot_desc: float = disp_font.get_descent(bot_fsz)
		var bot_off_y: float = (bot_asc - bot_desc) * 0.5
		for j: int in bot_letters.size():
			var ang_b: float = deg_to_rad(bot_angles_deg[j])
			var p2d_b := Vector2(cx + sin(ang_b) * r_px, cy + cos(ang_b) * r_px)
			var rot2d_b: float = -(ang_b + deg_to_rad(bot_wobble[j]))
			var ch_b: String = bot_letters[j]
			var sz_b: Vector2 = disp_font.get_string_size(ch_b, HORIZONTAL_ALIGNMENT_LEFT, -1, bot_fsz)
			draw_set_transform(p2d_b, rot2d_b, Vector2.ONE)
			var dp_b := Vector2(-sz_b.x * 0.5, bot_off_y)
			draw_string_outline(disp_font, dp_b, ch_b, HORIZONTAL_ALIGNMENT_LEFT, -1, bot_fsz, 8, outline_col)
			draw_string(disp_font, dp_b, ch_b, HORIZONTAL_ALIGNMENT_LEFT, -1, bot_fsz, paint_col)

		var dot_fsz: int = int(round(36.0 * 0.0036 * px_per_m))
		var dot_asc: float = disp_font.get_ascent(dot_fsz)
		var dot_desc: float = disp_font.get_descent(dot_fsz)
		var dot_sz: Vector2 = disp_font.get_string_size("•", HORIZONTAL_ALIGNMENT_LEFT, -1, dot_fsz)
		var dot_dp := Vector2(-dot_sz.x * 0.5, (dot_asc - dot_desc) * 0.5)
		for side_s: float in [-1.0, 1.0]:
			var dp_pos := Vector2(cx + side_s * (r_px + 0.004 * px_per_m), cy + 0.04 * px_per_m)
			draw_set_transform(dp_pos, 0.0, Vector2.ONE)
			draw_string_outline(disp_font, dot_dp, "•", HORIZONTAL_ALIGNMENT_LEFT, -1, dot_fsz, 6, outline_col)
			draw_string(disp_font, dot_dp, "•", HORIZONTAL_ALIGNMENT_LEFT, -1, dot_fsz, paint_col)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


const POOL_SIZE: int = 6

const SLOT_POSITIONS: Array[Vector3] = [
	Vector3(0.30, 0.04, 2.90), # Slot 1: Area Kerja (kanan layar)
	Vector3(1.60, 0.04, 1.60), # Slot 2: Antrean 1 (tengah layar)
	Vector3(2.90, 0.04, 0.30), # Slot 3: Antrean 2 (kiri layar)
]
const SPAWN_ENTRY_POS: Vector3 = Vector3(4.8, 0.04, -1.6)
const EXIT_LEAVE_POS: Vector3 = Vector3(-1.6, 0.04, 4.8)

# Titik jangkar lokal bengkel (rotasi Y = -135 deg -> +X: kanan layar, +Z: arah jalan/kamera, -Z: masuk ke bengkel)
const WORKSHOP_ORIGIN_POS: Vector3 = Vector3(2.20, 0.0, 2.20)
const WORKSHOP_ROT_Y_DEG: float = -135.0

enum MechanicStage { IDLE = 0, BOLTS = 1, PATCH = 2, PUMP = 3 }

const MECH_POS_IDLE: Vector3 = Vector3(0.92, 0.025, -0.20)
const MECH_YAW_IDLE_DEG: float = 165.0

const MECH_POS_STAGE1: Vector3 = Vector3(1.10, 0.025, -0.04)
const MECH_YAW_STAGE1_DEG: float = -128.0 # Menghadap kanan-depan tepat ke roda kendaraan Slot 1

const MECH_POS_STAGE2: Vector3 = Vector3(0.06, 0.072, -1.10)
const MECH_YAW_STAGE2_DEG: float = -102.0 # Menghadap kanan ke ban kerja di alas karet depan meja kerja

const MECH_POS_STAGE3: Vector3 = Vector3(-0.34, 0.072, -1.06)
const MECH_YAW_STAGE3_DEG: float = -104.0 # Berdiri di kiri alas karet dengan kompresor & selang oranye terlihat jelas!

const WORK_TIRE_POS_PATCH: Vector3 = Vector3(0.46, 0.115, -1.08)
const WORK_TIRE_POS_PUMP: Vector3 = Vector3(0.14, 0.115, -1.10)
const COMPRESSOR_HOSE_ANCHOR: Vector3 = Vector3(-0.30, 0.34, -1.56)

const ROLLING_DOOR_TOP_POS: Vector3 = Vector3(0.0, 1.84, -1.50)
const ROLLING_DOOR_LENGTH: float = 2.006
const ROLLING_DOOR_TILT_RAD: float = -0.4877 # Miring rapi dari kotak gulungan bawah kanopi ke ambang depan bengkel

var camera_rig: CameraRig3D = null
var vehicle_pool: Array[Vehicle3D] = []

var _world_env: WorldEnvironment = null
var _sun: DirectionalLight3D = null
var _fill_light: DirectionalLight3D = null
var _lamp: OmniLight3D = null
var _lamp_glow_halo: MeshInstance3D = null
var _workshop_root: Node3D = null
var _material_keep: Node3D = null
var _warmup_holder: Node3D = null
var _tent_holder: Node3D = null
var _tent_meshes: Dictionary[String, Node3D] = {}
var _sign_pivot: Node3D = null
var _sign_text_vp: SubViewport = null
var _sign_text_canvas: TireSignCanvas = null
var _sign_text_quad: MeshInstance3D = null
var _sign_last_paint_col: Color = Color(0.0, 0.0, 0.0, 0.0)
var _sign_nodes: Dictionary[String, Node3D] = {}
var _decor_holder: Node3D = null
var _decor_nodes: Dictionary[String, Node3D] = {}
var _lamp_decor_holder: Node3D = null
var _lamp_nodes: Dictionary[String, Node3D] = {}

# Rolling Door 3D penutup bengkel di Main Menu (tergulung naik mulus saat shift / toko dibuka)
var _rolling_door_hood_mi: MeshInstance3D = null
var _rolling_door_pivot: Node3D = null
var _rolling_door_rails_mi: MeshInstance3D = null
var _rolling_door_slats_mi: MeshInstance3D = null
var _rolling_door_bottom_bar: Node3D = null
var _rolling_door_sign_node: Node3D = null
var _closed_sign_lbl: Label3D = null
var _rolling_door_closed_t: float = 1.0
var _rolling_door_target_t: float = 1.0

# Elemen sungai 3D hidup di belakang bengkel (riak arus dalam 1 MultiMesh + perahu kayu mengapung lembut)
var _river_ripples: Array[Dictionary] = []
var _river_ripples_mm_inst: MultiMeshInstance3D = null
var _river_ripples_mm: MultiMesh = null
var _river_boat_node: Node3D = null
var _river_boat_x: float = -1.75
var _reduced_motion_cached: bool = false

# Karakter chibi mekanik 0.90 m (tanpa skeleton) + 5 varian seragam kosmetik + state machine animasi per step
var _char_root: Node3D = null
var _char_body: Node3D = null
var _char_head: Node3D = null
var _char_arm_l: Node3D = null
var _char_arm_r: Node3D = null
var _char_leg_l: Node3D = null
var _char_leg_r: Node3D = null
var _char_body_mi: MeshInstance3D = null
var _char_head_mi: MeshInstance3D = null
var _char_arm_l_mi: MeshInstance3D = null
var _char_arm_r_mi: MeshInstance3D = null
var _char_wrench_mi: MeshInstance3D = null
var _char_mallet_mi: MeshInstance3D = null
var _char_nozzle_mi: MeshInstance3D = null
var _char_carried_tire_mi: MeshInstance3D = null
var _work_tire_node: Node3D = null
var _work_tire_mesh: MeshInstance3D = null
var _work_tire_patch_mi: MeshInstance3D = null
var _air_hose_seg1: MeshInstance3D = null
var _air_hose_seg2: MeshInstance3D = null
var _outfit_meshes: Dictionary[String, Dictionary] = {}

var _mechanic_working: bool = false
var _mechanic_stage: int = MechanicStage.IDLE
var _anim_t: float = 0.0
var _run_t: float = 0.0
var _bolt_punch_t: float = 0.0
var _patch_slam_t: float = 0.0
var _pump_stroke_t: float = 0.0
var _mistake_flinch_t: float = 0.0
var _celebrate_t: float = 0.0
var _squash_amp: float = 0.0
var _pump_psi_norm: float = 0.0
var _is_pumping_active: bool = false
var _patch_applied_visual: bool = false

# Peliharaan bengkel (4 peliharaan aktif + opsi kosong)
var _pet_cat_node: Node3D = null
var _pet_rooster_node: Node3D = null
var _pet_rooster_head: Node3D = null
var _pet_shiba_node: Node3D = null
var _pet_shiba_tail: Node3D = null
var _pet_parrot_node: Node3D = null
var _pet_parrot_body: Node3D = null

# Partikel ledakan ban, percikan baut/selesai, & semburan angin pompa (CPUParticles3D hemat HP kentang)
var _smoke_particles: CPUParticles3D = null
var _spark_particles: CPUParticles3D = null
var _air_puff_particles: CPUParticles3D = null


func _ready() -> void:
	_setup_lighting_and_env()
	_setup_camera()
	_build_workshop_root()
	_build_static_diorama()
	_build_river_animated_props()
	_build_prop_shadows()
	_build_tent_variants()
	_build_rolling_door()
	_build_sign_variants()
	_build_decor_variants()
	_build_lamp_variants()
	_build_chibi_mechanic()
	_build_pets()
	_build_particles()
	_build_vehicle_pool()
	_build_material_keep_and_warmup()

	if GameManager != null:
		_reduced_motion_cached = GameManager.is_reduced_motion()
		apply_all_cosmetics()
		if not GameManager.cosmetic_changed.is_connected(_on_cosmetic_changed):
			GameManager.cosmetic_changed.connect(_on_cosmetic_changed)
		if not GameManager.settings_changed.is_connected(_on_settings_changed):
			GameManager.settings_changed.connect(_on_settings_changed)
		if not GameManager.language_changed.is_connected(_on_language_changed):
			GameManager.language_changed.connect(_on_language_changed)
	else:
		apply_cosmetics("tent_default", "pet_none")


func _on_settings_changed() -> void:
	if GameManager != null:
		_reduced_motion_cached = GameManager.is_reduced_motion()


func _on_language_changed(_lang_code: String) -> void:
	if _closed_sign_lbl != null:
		_closed_sign_lbl.text = Loc.t("sign_closed")


func _setup_lighting_and_env() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.BG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Palette.SUN
	env.ambient_light_energy = 0.44
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.25
	env.glow_enabled = false
	env.ssao_enabled = false
	env.fog_enabled = false
	env.adjustment_enabled = false

	_world_env = WorldEnvironment.new()
	_world_env.name = "WorldEnvironment"
	_world_env.environment = env
	add_child(_world_env)

	# Matahari keemasan sedikit miring (off-axis 22 deg dari kamera) agar bevel kiri-kanan punya volume 3D tegas
	_sun = DirectionalLight3D.new()
	_sun.name = "SunLight"
	_sun.light_color = Palette.SUN
	_sun.light_energy = 1.02
	_sun.shadow_enabled = false
	_sun.rotation_degrees = Vector3(-48.0, -158.0, 0.0)
	add_child(_sun)

	# Pantulan cahaya langit lembut dari arah berlawanan agar sisi bayangan tetap hangat & hidup (tanpa shadow map)
	_fill_light = DirectionalLight3D.new()
	_fill_light.name = "SkyFillLight"
	_fill_light.light_color = Color("DCE6F7")
	_fill_light.light_energy = 0.24
	_fill_light.shadow_enabled = false
	_fill_light.rotation_degrees = Vector3(-28.0, 35.0, 0.0)
	add_child(_fill_light)

	_lamp = OmniLight3D.new()
	_lamp.name = "WorkshopLamp"
	_lamp.light_color = Palette.LAMP
	_lamp.light_energy = 0.58
	_lamp.omni_range = 5.2
	_lamp.shadow_enabled = false
	_lamp.position = Vector3(3.05, 1.55, 3.05)
	add_child(_lamp)


func _setup_camera() -> void:
	camera_rig = CameraRig3D.new()
	camera_rig.name = "CameraRig3D"
	camera_rig.base_focus = Vector3(2.35, 0.45, 2.35)
	add_child(camera_rig)


func _build_workshop_root() -> void:
	# Node induk sejajar jalan/trotoar:
	# Local +X = Kanan layar, Local +Y = Atas, Local +Z = Maju ke jalan/kamera, Local -Z = Masuk ke bengkel
	_workshop_root = Node3D.new()
	_workshop_root.name = "WorkshopAlignedRoot"
	_workshop_root.position = WORKSHOP_ORIGIN_POS
	_workshop_root.rotation_degrees = Vector3(0.0, WORKSHOP_ROT_Y_DEG, 0.0)
	add_child(_workshop_root)


func _build_static_diorama() -> void:
	var base_mesh: ArrayMesh = MeshFactory.get_or_build("workshop_static_base_v8_river", func(b: MeshFactory.MeshBuilder) -> void:
		# 1. Lingkungan Sekitar (Taman depan, trotoar, kanstin, jalan aspal, & latar belakang SUNGAI khas pinggir kali Indonesia!)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.15, 6.40)), Vector3(11.6, 0.22, 8.60), 0.06, Palette.GRASS_SOFT)
		# Jalur setapak batu taman di seberang jalan (z = +3.65) + batu pijakan halus
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, 3.65)), Vector3(11.0, 0.05, 0.86), 0.02, Color("DDD0B8"))
		for st_i: int in range(-4, 5):
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(float(st_i) * 1.05, 0.008, 3.65)), Vector3(0.68, 0.02, 0.56), 0.01, Color("E7DCC6"))

		# Trotoar bengkel utama (z = -2.65 .. +0.16) & trotoar seberang jalan (z = +1.68 .. +2.50)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.05, -1.24)), Vector3(10.6, 0.14, 2.86), 0.04, Palette.SIDEWALK_CREAM)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.05, 2.09)), Vector3(10.6, 0.14, 0.84), 0.03, Palette.SIDEWALK_CREAM)
		# Pola ubin trotoar dua warna lembut + garis nat halus (depan bengkel & seberang jalan)
		for sw_i: int in range(-4, 5):
			var tx: float = float(sw_i) * 0.92
			if sw_i % 2 == 0:
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(tx, 0.021, -0.22)), Vector3(0.88, 0.004, 0.68), Palette.SIDEWALK_TILE_ALT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(tx + 0.46, 0.021, 2.08)), Vector3(0.88, 0.004, 0.64), Palette.SIDEWALK_TILE_ALT)
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(tx + 0.46, 0.023, -0.22)), Vector3(0.022, 0.004, 0.72), Color("C6B090"))
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(tx, 0.023, 2.08)), Vector3(0.022, 0.004, 0.68), Color("C6B090"))

		# Kanstin Trotoar Khas Indonesia (blok selang-seling krem & cokelat arang yang rapi!)
		for k_i: int in range(-9, 10):
			var kx: float = float(k_i) * 0.52
			var k_col: Color = Palette.CURB_LIGHT if posmod(k_i, 2) == 0 else Palette.CURB_DARK
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(kx, 0.030, 0.16)), Vector3(0.50, 0.075, 0.14), 0.018, k_col)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(kx, 0.028, 1.68)), Vector3(0.50, 0.072, 0.14), 0.018, k_col)

		# Pita jalan aspal hangat (z = +0.20 .. +1.64, pusat di z = +0.92) + jejak ban halus + marka tepi & tengah
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.014, 0.92)), Vector3(10.6, 0.04, 1.46), 0.015, Palette.ASPHALT_WARM)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.035, 0.64)), Vector3(10.4, 0.004, 0.24), Palette.ASPHALT_TRACK)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.035, 1.20)), Vector3(10.4, 0.004, 0.24), Palette.ASPHALT_TRACK)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.036, 0.28)), Vector3(10.4, 0.004, 0.032), Color("B8AA96"))
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.036, 1.56)), Vector3(10.4, 0.004, 0.032), Color("B8AA96"))
		for m_i: int in range(-4, 5):
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(float(m_i) * 1.08, 0.038, 0.92)), Vector3(0.46, 0.008, 0.078), Palette.BUTTER)
		for gx: float in [-1.85, 1.75]:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(gx, 0.036, 0.25)), Vector3(0.28, 0.008, 0.12), 0.003, Palette.CURB_DARK)

		# Pagar kayu taman & rumpun semak-bunga organik bervariasi di seberang jalan (z = +2.66 .. +3.10)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.26, 2.66)), Vector3(10.2, 0.045, 0.045), 0.012, Palette.PINE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.14, 2.66)), Vector3(10.2, 0.040, 0.040), 0.010, Palette.PINE)
		for f_i: int in range(-5, 6):
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(float(f_i) * 0.92, 0.20, 2.66)), Vector3(0.075, 0.36, 0.075), 0.015, Palette.CARAMEL)
		# Rumpun semak organik asimetris (ukuran & posisi bervariasi agar tampak alami!)
		var bush_clusters: Array[Array] = [
			[-2.95, 2.94, 1.15, true],
			[-2.35, 3.00, 0.82, false],
			[-1.18, 2.96, 1.00, true],
			[0.35, 2.98, 0.92, false],
			[0.88, 2.94, 0.78, true],
			[2.28, 2.96, 1.12, true],
			[2.92, 3.02, 0.88, false],
		]
		for bc: Array in bush_clusters:
			var bx: float = float(bc[0])
			var bz: float = float(bc[1])
			var sc: float = float(bc[2])
			var has_fl: bool = bool(bc[3])
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(bx, 0.16 * sc, bz)), Vector3(0.28, 0.20, 0.24) * sc, Palette.LEAF_DEEP)
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(bx - 0.14 * sc, 0.14 * sc, bz + 0.05)), Vector3(0.19, 0.16, 0.18) * sc, Palette.HEDGE_GREEN)
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(bx + 0.13 * sc, 0.18 * sc, bz - 0.04)), Vector3(0.18, 0.16, 0.18) * sc, Palette.LEAF_MID)
			if has_fl:
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(bx + 0.02, 0.29 * sc, bz + 0.05)), Vector3(0.044, 0.044, 0.044), Palette.BUTTER if bx < 0.0 else Palette.STRAWBERRY)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(bx - 0.11 * sc, 0.23 * sc, bz + 0.09)), Vector3(0.036, 0.036, 0.036), Palette.FLOUR_WHITE)

		# Tanggul batu kali, pagar pembatas pinggir sungai, & pemandangan SUNGAI 3D penuh di belakang bengkel!
		# 1a. Tanggul & parapet pinggir kali di sisi kiri-kanan bengkel (z = -2.58 .. -3.28)
		for side_s: float in [-1.0, 1.0]:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(side_s * 3.40, 0.24, -2.58)), Vector3(3.45, 0.44, 0.14), 0.025, Palette.NEIGHBOR_CREAM)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(side_s * 3.40, 0.48, -2.58)), Vector3(3.52, 0.065, 0.19), 0.018, Color("B5A58E"))
			# Pagar besi pembatas pinggir kali agar aman & autentik
			b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(side_s * 3.40, 0.66, -2.58)), 0.018, 0.018, 3.40, Palette.STEEL_GRAY, 6)
			for p_i: int in 4:
				var px: float = side_s * (2.05 + float(p_i) * 0.85)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(px, 0.58, -2.58)), 0.022, 0.024, 0.22, Color("6B7780"), 6)
		# Talud miring batu kali & rumput tepi sungai dekat (z = -2.65 .. -3.28)
		b.add_rounded_slab(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-24.0)), Vector3(0.0, -0.02, -2.92)), Vector3(13.2, 0.22, 0.72), 0.03, Color("B2A490"))
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.11, -3.28)), Vector3(13.2, 0.14, 0.26), 0.03, Palette.HEDGE_GREEN)
		# Rumpun semak tepi kali di sisi kiri & kanan bengkel
		for rb: Array in [[-2.35, -2.95, 0.92], [-3.15, -3.02, 1.05], [2.38, -2.95, 0.90], [3.18, -3.04, 1.04]]:
			var rbx: float = float(rb[0])
			var rbz: float = float(rb[1])
			var rbs: float = float(rb[2])
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(rbx, 0.36 * rbs, rbz)), Vector3(0.38, 0.28, 0.30) * rbs, Palette.LEAF_DEEP)
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(rbx + 0.16 * rbs, 0.44 * rbs, rbz - 0.06)), Vector3(0.28, 0.24, 0.26) * rbs, Palette.LEAF_MID)

		# 1b. Permukaan Air Sungai 3D yang Luas, Segar & Berlapis Gradasi (z = -3.18 .. -8.25, y = -0.18)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.22, -5.75)), Vector3(13.6, 0.08, 5.20), Color("6CBDD2"))
		# Kanal arus tengah sedikit lebih dalam agar berdimensi
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.176, -5.65)), Vector3(13.6, 0.012, 2.55), Color("58ABC2"))
		# Tepi air dangkal & buih tipis di sepanjang pinggir tanggul dekat & seberang sungai
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.174, -3.48)), Vector3(13.6, 0.010, 0.56), Color("94D7E3"))
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.170, -3.32)), Vector3(13.6, 0.008, 0.10), Color("E6F7F8"))
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.174, -7.85)), Vector3(13.6, 0.010, 0.64), Color("94D7E3"))
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.170, -8.06)), Vector3(13.6, 0.008, 0.10), Color("E6F7F8"))

		# Batu kali berlumut & daun teratai/eceng gondok manis di pinggir sungai
		for rk: Array in [
			[-2.78, -3.95, 0.26, 0.16],
			[-2.42, -4.18, 0.18, 0.12],
			[2.72, -4.22, 0.28, 0.17],
			[2.34, -3.96, 0.19, 0.12],
			[-1.92, -7.62, 0.26, 0.16],
			[2.10, -7.56, 0.24, 0.15],
		]:
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(float(rk[0]), -0.14, float(rk[1]))), Vector3(float(rk[2]), float(rk[3]), float(rk[2]) * 0.85), Color("8E8A80"))
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(float(rk[0]) + 0.04, -0.14 + float(rk[3]) * 0.45, float(rk[1]) - 0.03)), Vector3(float(rk[2]) * 0.58, float(rk[3]) * 0.45, float(rk[2]) * 0.52), Palette.HEDGE_GREEN)
		for lp: Array in [[-2.02, -4.68, true], [2.46, -4.92, false], [1.18, -7.32, true], [-0.95, -7.45, false]]:
			var lpx: float = float(lp[0])
			var lpz: float = float(lp[1])
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(lpx, -0.168, lpz)), 0.14, 0.14, 0.016, Palette.LEAF_MID, 8)
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(lpx + 0.19, -0.168, lpz - 0.09)), 0.10, 0.10, 0.016, Palette.HEDGE_GREEN, 8)
			if bool(lp[2]):
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(lpx, -0.138, lpz)), Vector3(0.048, 0.042, 0.048), Palette.STRAWBERRY)

		# 1c. Seberang Sungai (Tepi Berpasir, Padang Rumput Hangat, Dermaga Mini, & Pohon Seberang — penuh hingga tepi atas layar!)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.10, -8.38)), Vector3(13.6, 0.16, 0.62), 0.04, Color("E5D4B3"))
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, -11.40)), Vector3(14.0, 0.24, 5.80), 0.06, Color("BFD6A2"))
		# Jalur tanah lembut & dermaga kayu mungil di tepi seberang kanan
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.102, -9.25)), Vector3(13.4, 0.02, 0.52), 0.01, Color("DFD1B5"))
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(1.55, -0.02, -8.02)), Vector3(0.62, 0.055, 0.78), 0.012, Palette.PINE)
		for dp_x: float in [1.30, 1.80]:
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(dp_x, -0.06, -7.68)), 0.036, 0.040, 0.34, Palette.CARAMEL, 6)
		# Pohon & rumpun semak seberang sungai (ditempatkan seimbang di kiri & kanan agar teks HUD atas tetap lapang!)
		for ft: Array in [[-2.92, -8.85, 1.05], [-2.12, -9.25, 0.85], [2.42, -8.95, 1.00], [3.15, -9.35, 0.88]]:
			var ftx: float = float(ft[0])
			var ftz: float = float(ft[1])
			var fts: float = float(ft[2])
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(ftx, 0.26 * fts, ftz)), 0.055 * fts, 0.075 * fts, 0.48 * fts, Palette.CARAMEL, 8)
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(ftx, 0.58 * fts, ftz)), Vector3(0.36, 0.28, 0.34) * fts, Palette.LEAF_DEEP)
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(ftx - 0.16 * fts, 0.62 * fts, ftz + 0.08)), Vector3(0.25, 0.22, 0.24) * fts, Palette.LEAF_MID)
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(ftx + 0.14 * fts, 0.72 * fts, ftz - 0.05)), Vector3(0.24, 0.20, 0.24) * fts, Palette.LEAF_LIGHT)
		for fb: Array in [[-1.18, -8.65, 0.78], [0.15, -8.72, 0.72], [0.95, -8.78, 0.80]]:
			var fbx: float = float(fb[0])
			var fbz: float = float(fb[1])
			var fbs: float = float(fb[2])
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(fbx, 0.16 * fbs, fbz)), Vector3(0.30, 0.20, 0.26) * fbs, Palette.HEDGE_GREEN)
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(fbx + 0.15 * fbs, 0.19 * fbs, fbz - 0.04)), Vector3(0.22, 0.17, 0.20) * fbs, Palette.LEAF_LIGHT)

		# 2. Lantai Beton Bengkel yang Rapi & Kontras Hangat (z = -2.38 .. -0.58, x = -1.66 .. +1.66) — TANPA papan catur!
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.036, -1.48)), Vector3(3.38, 0.06, 1.84), 0.025, Color("CFC1AC"))
		# Garis nat lantai beton, lis keselamatan kuning lembut, & alas karet kerja berbingkai di tengah bengkel
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.067, -1.48)), Vector3(3.24, 0.004, 0.02), Color("B09F86"))
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.067, -1.48)), Vector3(0.02, 0.004, 1.72), Color("B09F86"))
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.08, 0.068, -1.16)), Vector3(1.34, 0.010, 0.68), 0.005, Color("8C7E6E"))
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.08, 0.072, -1.16)), Vector3(1.24, 0.010, 0.58), 0.005, Color("A69887"))
		# Bibir ramp masuk beton di depan garasi (z = -0.55)
		b.add_rounded_slab(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(9.0)), Vector3(0.0, 0.027, -0.55)), Vector3(3.24, 0.038, 0.15), 0.01, Color("B9AA95"))

		# 3. Struktur Bangunan Bengkel Cutaway Terbuka (Sejajar Jalan, Tanpa Balok Depan Menghalangi Interior)
		# Dinding belakang utama (z = -2.38, lebar 3.46 m, tinggi 2.02 m — masuk rapi di bawah atap miring)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.03, -2.38)), Vector3(3.46, 2.00, 0.14), 0.03, Palette.FLOUR_WHITE)
		# Panel kayu wainscoting bawah dinding belakang dengan alur papan vertikal & lis tengah
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.28, -2.30)), Vector3(3.26, 0.46, 0.04), 0.015, Palette.PINE)
		for w_i: int in range(-4, 5):
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(float(w_i) * 0.36, 0.28, -2.278)), Vector3(0.016, 0.44, 0.01), Palette.CARAMEL)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, -2.29)), Vector3(3.28, 0.055, 0.065), 0.015, Palette.CARAMEL)
		# Balok top-plate atas & kaso plafon kayu yang terlihat hangat di bawah atap
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 2.02, -2.36)), Vector3(3.50, 0.09, 0.18), 0.02, Palette.DARK_BROWN)
		for raf_x: float in [-1.10, -0.36, 0.36, 1.10]:
			b.add_rounded_slab(Transform3D(Basis(Vector3.RIGHT, deg_to_rad(13.0)), Vector3(raf_x, 1.98, -1.96)), Vector3(0.065, 0.07, 0.92), 0.012, Palette.CARAMEL)

		# Dinding samping kiri (x = -1.66) & kanan (x = +1.66) model Dollhouse Cutaway yang mulus
		for side_sign: float in [-1.0, 1.0]:
			var sx: float = side_sign * 1.66
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 0.98, -2.00)), Vector3(0.14, 1.88, 0.78), 0.025, Palette.FLOUR_WHITE)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx - side_sign * 0.07, 0.28, -2.00)), Vector3(0.04, 0.46, 0.70), 0.015, Palette.PINE)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 1.02, -2.36)), Vector3(0.17, 1.98, 0.17), 0.025, Palette.CARAMEL)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 0.98, -1.62)), Vector3(0.15, 1.90, 0.15), 0.025, Palette.CARAMEL)
			b.add_rounded_slab(
				Transform3D(Basis(Vector3.RIGHT, deg_to_rad(-38.0)), Vector3(sx, 1.76, -1.53)),
				Vector3(0.08, 0.07, 0.24), 0.015, Palette.DARK_BROWN
			)
			# Tembok rendah depan cutaway dengan aksen bata terakota hangat & lis kayu
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 0.30, -1.13)), Vector3(0.14, 0.50, 0.98), 0.025, Palette.PINE)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 0.12, -1.13)), Vector3(0.16, 0.14, 1.00), 0.02, Color("B59F84"))
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 0.57, -1.13)), Vector3(0.18, 0.06, 1.02), 0.02, Palette.CARAMEL)
			# Tiang gerbang pendek depan bengkel (z = -0.62) dengan alas batu & topi kayu
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 0.11, -0.62)), Vector3(0.20, 0.16, 0.20), 0.02, Color("B59F84"))
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 0.42, -0.62)), Vector3(0.16, 0.70, 0.16), 0.025, Palette.CARAMEL)
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, 0.79, -0.62)), Vector3(0.21, 0.07, 0.21), 0.02, Palette.DARK_BROWN)

		# 4. Papan Gantungan Perkakas (Pegboard) di Dinding Belakang Kiri (x = -0.86, y = 1.02, z = -2.29)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.86, 1.02, -2.29)), Vector3(0.98, 0.58, 0.05), 0.015, Palette.CARAMEL)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.86, 1.02, -2.26)), Vector3(0.88, 0.48, 0.03), 0.01, Color("C2925A"))
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-1.12, 1.04, -2.24)), Vector3(0.06, 0.28, 0.03), 0.01, Palette.CHROME_WARM)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.90, 1.02, -2.24)), Vector3(0.06, 0.24, 0.03), 0.01, Palette.TENT_BAJA_RED)
		b.add_torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.62, 1.03, -2.23)), 0.055, 0.095, Palette.ACCENT_GOLD)

		# Rak kecil botol oli & kaleng lem + poster mini daftar harga di tengah dinding belakang
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.02, 0.84, -2.25)), Vector3(0.46, 0.05, 0.14), 0.015, Palette.CARAMEL)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.96, -2.25)), 0.045, 0.045, 0.18, Palette.TENT_BAJA_RED, 8)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.14, 1.06, -2.25)), 0.022, 0.022, 0.03, Palette.FLOUR_WHITE, 8)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.02, 0.94, -2.25)), 0.042, 0.042, 0.14, Palette.TENT_BLUE, 8)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.02, 1.02, -2.25)), 0.020, 0.020, 0.03, Palette.BUTTER, 8)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.10, 0.95, -2.25)), 0.044, 0.044, 0.16, Palette.GOLD_CRUST, 8)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.02, 1.24, -2.29)), Vector3(0.42, 0.24, 0.03), 0.01, Palette.BUTTER)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.02, 1.29, -2.27)), Vector3(0.32, 0.03, 0.01), Palette.TENT_BAJA_RED)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.02, 1.22, -2.27)), Vector3(0.28, 0.022, 0.01), Palette.DARK_BROWN)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.02, 1.17, -2.27)), Vector3(0.24, 0.022, 0.01), Palette.DARK_BROWN)

		# 5. Jendela Kaca Bengkel Berkilau + Tanaman Kaktus Mini di Ambang Jendela (x = +0.82, y = 1.03, z = -2.29)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.82, 1.03, -2.29)), Vector3(0.94, 0.60, 0.06), 0.02, Palette.CARAMEL)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.82, 1.03, -2.26)), Vector3(0.82, 0.48, 0.03), 0.01, Color("8EB8C9"))
		# Pantulan cahaya diagonal di kaca jendela
		b.add_box(Transform3D(Basis(Vector3.FORWARD, 0.55), Vector3(0.64, 1.11, -2.242)), Vector3(0.055, 0.28, 0.01), Color("D7EEF5"))
		b.add_box(Transform3D(Basis(Vector3.FORWARD, 0.55), Vector3(0.98, 0.96, -2.242)), Vector3(0.045, 0.24, 0.01), Color("D7EEF5"))
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.82, 1.03, -2.238)), Vector3(0.04, 0.48, 0.03), Palette.FLOUR_WHITE)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.82, 1.03, -2.238)), Vector3(0.82, 0.04, 0.03), Palette.FLOUR_WHITE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.82, 0.71, -2.24)), Vector3(1.00, 0.07, 0.10), 0.02, Palette.DARK_BROWN)
		# Pot tanaman mungil di ambang jendela kanan
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(1.12, 0.79, -2.23)), 0.048, 0.038, 0.08, Palette.TERRACOTTA, 8)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(1.12, 0.86, -2.23)), Vector3(0.055, 0.055, 0.055), Palette.LEAF_MID)

		# 6. Perabot Interior Bengkel (Tertata Rapi, Detail & 100% Terlihat)
		for rx: float in [-1.42, -0.92]:
			for rz: float in [-2.02, -1.68]:
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(rx, 0.36, rz)), 0.025, 0.025, 0.66, Palette.DARK_BROWN, 8)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-1.17, 0.14, -1.85)), Vector3(0.58, 0.04, 0.38), 0.012, Palette.CARAMEL)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-1.17, 0.44, -1.85)), Vector3(0.58, 0.04, 0.38), 0.012, Palette.CARAMEL)
		b.add_torus(Transform3D(Basis.IDENTITY, Vector3(-1.17, 0.24, -1.84)), 0.072, 0.165, Palette.RUBBER_DARK)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-1.17, 0.24, -1.84)), 0.085, 0.085, 0.055, Palette.CHROME_WARM, 10)
		var tire_display_rot := Basis(Vector3.RIGHT, deg_to_rad(68.0))
		for d_i: int in 2:
			var dx: float = -1.30 + float(d_i) * 0.26
			b.add_torus(Transform3D(tire_display_rot, Vector3(dx, 0.61, -1.84)), 0.056, 0.132, Palette.RUBBER_DARK)
			b.add_cylinder(Transform3D(tire_display_rot, Vector3(dx, 0.61, -1.84)), 0.072, 0.072, 0.045, Palette.ACCENT_GOLD if d_i == 1 else Palette.CHROME_WARM, 10)
		for st_i: int in 2:
			var sy: float = 0.14 + float(st_i) * 0.14
			b.add_torus(Transform3D(Basis.IDENTITY, Vector3(-1.34, sy, -1.34)), 0.072, 0.165, Palette.RUBBER_DARK)
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-1.34, sy, -1.34)), 0.08, 0.08, 0.05, Palette.CHROME_WARM, 10)

		# Tabung Kompresor Angin Oranye beroda + katup pengaman merah & pegangan dorong
		var comp_xform := Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.30, 0.30, -1.78))
		b.add_capsule(comp_xform, 0.165, 0.62, Palette.GOLD_CRUST)
		for cw_x: float in [-0.46, -0.14]:
			b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(cw_x, 0.12, -1.78)), 0.075, 0.075, 0.05, Palette.RUBBER_DARK, 10)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.30, 0.50, -1.78)), Vector3(0.22, 0.14, 0.18), 0.03, Palette.DARK_BROWN)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.12, 0.48, -1.78)), 0.030, 0.030, 0.08, Palette.TENT_BAJA_RED, 8)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.30, 0.56, -1.68)), Vector3(0.055, 0.055, 0.03), Palette.FLOUR_WHITE)
		b.add_box(Transform3D(Basis(Vector3.FORWARD, 0.4), Vector3(-0.30, 0.56, -1.65)), Vector3(0.035, 0.012, 0.01), Palette.TENT_BAJA_RED)
		b.add_torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.30, 0.30, -1.58)), 0.062, 0.105, Palette.TERRACOTTA)

		# Meja Kerja Kayu 0.42 m lengkap dengan laci depan, rak bawah, & kotak tambal
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.62, 0.41, -1.58)), Vector3(1.04, 0.08, 0.52), 0.03, Palette.PINE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.62, 0.31, -1.56)), Vector3(0.86, 0.12, 0.44), 0.018, Palette.CARAMEL)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.42, 0.31, -1.33)), Vector3(0.024, 0.024, 0.024), Palette.ACCENT_GOLD)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.82, 0.31, -1.33)), Vector3(0.024, 0.024, 0.024), Palette.ACCENT_GOLD)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.62, 0.15, -1.58)), Vector3(0.90, 0.04, 0.40), 0.012, Palette.PINE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.45, 0.21, -1.54)), Vector3(0.24, 0.09, 0.22), 0.018, Palette.BUTTER)
		for lx: float in [-0.44, 0.44]:
			for lz: float in [-0.19, 0.19]:
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.62 + lx, 0.21, -1.58 + lz)), 0.036, 0.036, 0.36, Palette.CARAMEL, 8)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.32, 0.51, -1.60)), Vector3(0.30, 0.12, 0.19), 0.025, Palette.TENT_BAJA_RED)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.32, 0.58, -1.60)), Vector3(0.12, 0.025, 0.03), 0.008, Palette.CHROME_WARM)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.60, 0.49, -1.52)), 0.045, 0.045, 0.09, Palette.ACCENT_GOLD, 8)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.88, 0.50, -1.58)), Vector3(0.19, 0.10, 0.19), 0.02, Palette.STEEL_GRAY)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.88, 0.60, -1.58)), 0.026, 0.026, 0.14, Palette.GOLD_CRUST, 8)

		# Ember Air Cek Bocor Ban di sudut kanan depan dalam bengkel (x = +1.30, z = -0.94)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(1.30, 0.19, -0.94)), 0.21, 0.16, 0.24, Palette.TENT_BLUE, 12)
		b.add_torus(Transform3D(Basis.IDENTITY, Vector3(1.30, 0.31, -0.94)), 0.018, 0.212, Color("3A678C"))
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(1.30, 0.30, -0.94)), 0.185, 0.185, 0.02, Palette.MINT, 12)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(1.27, 0.32, -0.93)), Vector3(0.032, 0.025, 0.032), Palette.FLOUR_WHITE)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(1.34, 0.315, -0.90)), Vector3(0.022, 0.018, 0.022), Palette.FLOUR_WHITE)

		# 7. Area Trotoar Kiri dibiarkan terbuka untuk plang ban bekas "TAMBAL BAN" (_sign_pivot di x = -2.76, z = -0.36).

		# 8. 2 Pohon Bulat Rimbuan Berlapis dalam Pot Terakota Berbibir di sisi kiri & kanan bengkel
		for tree_pos: Vector3 in [Vector3(-2.66, 0.02, -1.42), Vector3(2.66, 0.02, -1.42)]:
			b.add_cylinder(Transform3D(Basis.IDENTITY, tree_pos + Vector3(0.0, 0.15, 0.0)), 0.20, 0.15, 0.30, Palette.TERRACOTTA, 10)
			b.add_cylinder(Transform3D(Basis.IDENTITY, tree_pos + Vector3(0.0, 0.30, 0.0)), 0.225, 0.215, 0.055, Color("B55A32"), 10)
			b.add_cylinder(Transform3D(Basis.IDENTITY, tree_pos + Vector3(0.0, 0.32, 0.0)), 0.18, 0.18, 0.02, Palette.DARK_BROWN, 10)
			b.add_cylinder(Transform3D(Basis.IDENTITY, tree_pos + Vector3(0.0, 0.50, 0.0)), 0.055, 0.075, 0.44, Palette.CARAMEL, 8)
			# Tajuk dedaunan 5 bola bertingkat (gelap di bawah, sedang di tengah, cerah terkena matahari di puncak!)
			b.add_sphere(Transform3D(Basis.IDENTITY, tree_pos + Vector3(0.0, 0.78, 0.0)), Vector3(0.32, 0.24, 0.32), Palette.LEAF_DEEP)
			b.add_sphere(Transform3D(Basis.IDENTITY, tree_pos + Vector3(-0.18, 0.80, 0.12)), Vector3(0.22, 0.19, 0.22), Palette.LEAF_MID)
			b.add_sphere(Transform3D(Basis.IDENTITY, tree_pos + Vector3(0.18, 0.82, -0.08)), Vector3(0.21, 0.18, 0.21), Palette.LEAF_MID)
			b.add_sphere(Transform3D(Basis.IDENTITY, tree_pos + Vector3(-0.04, 0.96, 0.04)), Vector3(0.25, 0.21, 0.25), Palette.LEAF_LIGHT)
			b.add_sphere(Transform3D(Basis.IDENTITY, tree_pos + Vector3(0.12, 0.92, 0.10)), Vector3(0.16, 0.15, 0.16), Palette.LEAF_LIGHT)

		# 9. Tiang Lampu Jalan Hangat di tepi trotoar kanan (x = +2.44, z = -0.28) dengan umpak alas klasik
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(2.44, 0.09, -0.28)), 0.075, 0.095, 0.16, Palette.DARK_BROWN, 8)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(2.44, 0.86, -0.28)), 0.035, 0.05, 1.60, Palette.DARK_BROWN, 8)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(2.30, 1.67, -0.28)), Vector3(0.32, 0.06, 0.09), 0.02, Palette.DARK_BROWN)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(2.18, 1.65, -0.28)), 0.065, 0.095, 0.04, Palette.DARK_BROWN, 10)
	)

	var inst := MeshInstance3D.new()
	inst.name = "WorkshopBaseMesh"
	inst.mesh = base_mesh
	inst.material_override = Palette.mat_matte()
	_workshop_root.add_child(inst)

	# Penanda bengkel ikonik Indonesia: Ban Bekas berdiri di trotoar kiri bertuliskan cat putih "TAMBAL" (atas) & "BAN" (bawah)!
	_sign_pivot = Node3D.new()
	_sign_pivot.name = "SignPivot"
	_sign_pivot.position = Vector3(-2.76, 0.448, -0.36)
	_sign_pivot.rotation_degrees = Vector3(-14.0, 10.0, 0.0)
	_sign_pivot.scale = Vector3(0.94, 0.94, 0.94)
	_workshop_root.add_child(_sign_pivot)

	_build_tire_sign_lettering()

	# Bohlam lampu jalan emissive + pendar cahaya lembut palsu (tanpa bloom/glow mahal!)
	var lamp_bulb := MeshInstance3D.new()
	lamp_bulb.name = "StreetLampBulb"
	lamp_bulb.mesh = MeshFactory.get_or_build("street_lamp_bulb_v3", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.075, 0.075, 0.075), Palette.LAMP)
	)
	lamp_bulb.material_override = Palette.mat_lamp()
	lamp_bulb.position = Vector3(2.18, 1.57, -0.28)
	_workshop_root.add_child(lamp_bulb)

	_lamp_glow_halo = MeshInstance3D.new()
	_lamp_glow_halo.name = "StreetLampGlowHalo"
	_lamp_glow_halo.mesh = MeshFactory.get_glow_disc(16, 0.30, Color("FFD478"), 0.36)
	_lamp_glow_halo.material_override = Palette.mat_unshaded_alpha()
	_lamp_glow_halo.position = Vector3(2.18, 1.57, -0.18)
	_workshop_root.add_child(_lamp_glow_halo)


func _build_river_animated_props() -> void:
	# 8 riak arus putih tipis dalam 1 MultiMesh (1 draw call!) + 1 perahu kayu sampan mengapung santai!
	_river_ripples.clear()

	var ripple_mesh: ArrayMesh = MeshFactory.get_or_build("river_ripple_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_box(Transform3D.IDENTITY, Vector3(0.68, 0.012, 0.075), Color("EBF9FA"))
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.46, 0.0, 0.095)), Vector3(0.28, 0.010, 0.050), Color("D7F2F5"))
	)
	var ripple_specs: Array[Array] = [
		[-3.10, -4.15, 0.85, 0.24],
		[-0.65, -4.65, 1.05, 0.29],
		[2.15, -4.35, 0.80, 0.25],
		[-2.40, -5.55, 1.15, 0.34],
		[0.95, -5.85, 0.95, 0.31],
		[3.20, -5.30, 0.90, 0.33],
		[-1.30, -6.75, 1.00, 0.27],
		[2.05, -7.05, 0.88, 0.23],
	]
	_river_ripples_mm = MultiMesh.new()
	_river_ripples_mm.transform_format = MultiMesh.TRANSFORM_3D
	_river_ripples_mm.mesh = ripple_mesh
	_river_ripples_mm.instance_count = ripple_specs.size()
	_river_ripples_mm_inst = MultiMeshInstance3D.new()
	_river_ripples_mm_inst.name = "RiverRipplesMultiMesh"
	_river_ripples_mm_inst.multimesh = _river_ripples_mm
	_river_ripples_mm_inst.material_override = Palette.mat_matte()
	_workshop_root.add_child(_river_ripples_mm_inst)

	for i: int in ripple_specs.size():
		var sp: Array = ripple_specs[i]
		var rx: float = float(sp[0])
		var rz: float = float(sp[1])
		var sx: float = float(sp[2])
		_river_ripples.append({
			"x": rx,
			"z": rz,
			"sx": sx,
			"speed": float(sp[3]),
		})
		_river_ripples_mm.set_instance_transform(
			i,
			Transform3D(Basis.from_scale(Vector3(sx, 1.0, 1.0)), Vector3(rx, -0.164, rz))
		)

	# Perahu sampan kayu mungil khas sungai Indonesia melaju pelan di jalur sungai belakang atap
	_river_boat_node = Node3D.new()
	_river_boat_node.name = "RiverWoodenBoat"
	_river_boat_x = -1.65
	_river_boat_node.position = Vector3(_river_boat_x, -0.145, -7.28)
	_workshop_root.add_child(_river_boat_node)

	var boat_mi := MeshInstance3D.new()
	boat_mi.name = "RiverBoatHullMesh"
	boat_mi.mesh = MeshFactory.get_or_build("river_wooden_boat_v2", func(b: MeshFactory.MeshBuilder) -> void:
		# Profil lambung sampan lengkung sejati (7 stasiun X dari buritan -0.58 ke haluan +0.62)
		var xs: Array[float] = [-0.58, -0.44, -0.22, 0.0, 0.24, 0.46, 0.62]
		var half_bot: Array[float] = [0.008, 0.085, 0.138, 0.152, 0.136, 0.072, 0.006]
		var half_top: Array[float] = [0.012, 0.145, 0.215, 0.232, 0.212, 0.128, 0.010]
		var y_bot: Array[float] = [0.115, 0.032, 0.000, -0.005, 0.000, 0.038, 0.135]
		var y_top: Array[float] = [0.225, 0.158, 0.138, 0.135, 0.142, 0.175, 0.258]

		var col_keel: Color = Color("5C3216")
		var col_hull: Color = Palette.CARAMEL
		var col_inner: Color = Color("6B3B1B")
		var col_gunwale: Color = Palette.PINE
		var col_stripe: Color = Palette.FLOUR_WHITE
		var col_red: Color = Palette.TENT_BAJA_RED

		for si: int in xs.size() - 1:
			var x0: float = xs[si]
			var x1: float = xs[si + 1]
			var hb0: float = half_bot[si]
			var hb1: float = half_bot[si + 1]
			var ht0: float = half_top[si]
			var ht1: float = half_top[si + 1]
			var yb0: float = y_bot[si]
			var yb1: float = y_bot[si + 1]
			var yt0: float = y_top[si]
			var yt1: float = y_top[si + 1]
			var ym0: float = lerpf(yb0, yt0, 0.56)
			var ym1: float = lerpf(yb1, yt1, 0.56)
			var hm0: float = lerpf(hb0, ht0, 0.56)
			var hm1: float = lerpf(hb1, ht1, 0.56)
			var t_thick: float = 0.022

			# Dasar lambung luar (bawah)
			b.add_quad(
				Vector3(x0, yb0, hb0), Vector3(x1, yb1, hb1),
				Vector3(x1, yb1, -hb1), Vector3(x0, yb0, -hb0),
				Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, Vector3.DOWN, col_keel
			)
			# Sisi luar kanan (+Z) & kiri (-Z) dengan lis sabuk putih-merah
			for side_f: float in [1.0, -1.0]:
				var n_out := Vector3(0.0, 0.25, side_f).normalized()
				var n_in := Vector3(0.0, 0.25, -side_f).normalized()
				var c_lo: Color = col_red if (si >= 1 and si <= 4) else col_keel
				b.add_quad(
					Vector3(x0, yb0, side_f * hb0), Vector3(x0, ym0, side_f * hm0),
					Vector3(x1, ym1, side_f * hm1), Vector3(x1, yb1, side_f * hb1),
					n_out, n_out, n_out, n_out, c_lo
				)
				b.add_quad(
					Vector3(x0, ym0, side_f * hm0), Vector3(x0, yt0, side_f * ht0),
					Vector3(x1, yt1, side_f * ht1), Vector3(x1, ym1, side_f * hm1),
					n_out, n_out, n_out, n_out, col_hull
				)
				# Lis putih tipis mengikuti lengkung lambung
				var ys0: float = lerpf(yb0, yt0, 0.72)
				var ys1: float = lerpf(yb1, yt1, 0.72)
				var hs0: float = lerpf(hb0, ht0, 0.72) + 0.004
				var hs1: float = lerpf(hb1, ht1, 0.72) + 0.004
				b.add_quad(
					Vector3(x0, ys0 - 0.012, side_f * hs0), Vector3(x0, ys0 + 0.014, side_f * hs0),
					Vector3(x1, ys1 + 0.014, side_f * hs1), Vector3(x1, ys1 - 0.012, side_f * hs1),
					n_out, n_out, n_out, n_out, col_stripe
				)
				# Dinding dalam perahu + bibir atas papan kayu (gunwale)
				var hti0: float = maxf(0.0, ht0 - t_thick)
				var hti1: float = maxf(0.0, ht1 - t_thick)
				var hbi0: float = maxf(0.0, hb0 - t_thick * 0.7)
				var hbi1: float = maxf(0.0, hb1 - t_thick * 0.7)
				b.add_quad(
					Vector3(x0, yb0 + 0.032, side_f * hbi0), Vector3(x1, yb1 + 0.032, side_f * hbi1),
					Vector3(x1, yt1, side_f * hti1), Vector3(x0, yt0, side_f * hti0),
					n_in, n_in, n_in, n_in, col_inner
				)
				b.add_quad(
					Vector3(x0, yt0, side_f * hti0), Vector3(x1, yt1, side_f * hti1),
					Vector3(x1, yt1, side_f * ht1), Vector3(x0, yt0, side_f * ht0),
					Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, col_gunwale
				)
			# Lantai papan bagian dalam perahu
			var hbi0f: float = maxf(0.0, hb0 - 0.014)
			var hbi1f: float = maxf(0.0, hb1 - 0.014)
			b.add_quad(
				Vector3(x0, yb0 + 0.034, -hbi0f), Vector3(x1, yb1 + 0.034, -hbi1f),
				Vector3(x1, yb1 + 0.034, hbi1f), Vector3(x0, yb0 + 0.034, hbi0f),
				Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, Color("8C5B32")
			)

		# Bangku kayu depan & belakang terselip rapi di dalam lambung
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.24, 0.118, 0.0)), Vector3(0.11, 0.024, 0.36), 0.006, Palette.PINE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.28, 0.118, 0.0)), Vector3(0.11, 0.024, 0.33), 0.006, Palette.PINE)

		# Atap gedek / kanopi melengkung mungil khas perahu getek sungai Indonesia
		var roof_segs: int = 6
		var arch_r: float = 0.175
		for ri: int in roof_segs:
			var a0: float = 0.15 + float(ri) * (PI - 0.30) / float(roof_segs)
			var a1: float = 0.15 + float(ri + 1) * (PI - 0.30) / float(roof_segs)
			var rc: Color = Palette.TENT_BLUE if (ri % 2 == 0) else Palette.FLOUR_WHITE
			var p00 := Vector3(-0.23, 0.145 + sin(a0) * arch_r, cos(a0) * 0.215)
			var p10 := Vector3(0.11, 0.145 + sin(a0) * arch_r, cos(a0) * 0.215)
			var p11 := Vector3(0.11, 0.145 + sin(a1) * arch_r, cos(a1) * 0.215)
			var p01 := Vector3(-0.23, 0.145 + sin(a1) * arch_r, cos(a1) * 0.215)
			var rn := Vector3(0.0, sin((a0 + a1) * 0.5), cos((a0 + a1) * 0.5)).normalized()
			b.add_quad(p00, p10, p11, p01, rn, rn, rn, rn, rc)
			# Sisi dalam kanopi agar terlihat solid dari segala sudut kamera
			var p00i := p00 - rn * 0.016
			var p10i := p10 - rn * 0.016
			var p11i := p11 - rn * 0.016
			var p01i := p01 - rn * 0.016
			b.add_quad(p01i, p11i, p10i, p00i, -rn, -rn, -rn, -rn, Color("6B4728"))
		# Tiang penopang kanopi bambu
		for px: float in [-0.21, 0.09]:
			for pz: float in [-0.185, 0.185]:
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(px, 0.155, pz)), 0.012, 0.012, 0.09, Palette.DARK_BROWN, 6)

		# Lentera amber mungil di ujung haluan + gagang dayung rapi di sisi buritan
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -0.35), Vector3(0.54, 0.275, 0.0)), 0.011, 0.013, 0.13, Palette.DARK_BROWN, 6)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.57, 0.345, 0.0)), Vector3(0.036, 0.040, 0.036), Palette.ACCENT_GOLD)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, 1.48), Vector3(-0.34, 0.145, 0.07)), 0.010, 0.010, 0.36, Palette.PINE, 6)
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, 0.12), Vector3(-0.50, 0.140, 0.07)), Vector3(0.11, 0.014, 0.046), 0.005, Palette.CUSTARD)
	)
	boat_mi.material_override = Palette.mat_matte()
	_river_boat_node.add_child(boat_mi)

	# Jejak riak air transparan lembut di belakang buritan perahu
	var wake_mi := MeshInstance3D.new()
	wake_mi.name = "RiverBoatWakeMesh"
	wake_mi.mesh = MeshFactory.get_or_build("river_boat_wake_v2", func(b: MeshFactory.MeshBuilder) -> void:
		var wc := Color(0.95, 0.99, 1.0, 0.56)
		var wc_fade := Color(0.95, 0.99, 1.0, 0.0)
		b.add_quad(
			Vector3(-0.54, -0.008, -0.04), Vector3(-0.54, -0.008, 0.04),
			Vector3(-1.18, -0.008, 0.22), Vector3(-1.18, -0.008, -0.22),
			Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, wc
		)
		b.add_quad(
			Vector3(-1.18, -0.009, -0.22), Vector3(-1.18, -0.009, 0.22),
			Vector3(-1.42, -0.009, 0.28), Vector3(-1.42, -0.009, -0.28),
			Vector3.UP, Vector3.UP, Vector3.UP, Vector3.UP, wc_fade
		)
	)
	wake_mi.material_override = Palette.mat_unshaded_alpha()
	_river_boat_node.add_child(wake_mi)


func _update_river_animation(delta: float, reduced_motion: bool) -> void:
	if reduced_motion:
		return
	if _river_ripples_mm != null:
		for i: int in _river_ripples.size():
			var r_data: Dictionary = _river_ripples[i]
			var rx: float = float(r_data["x"]) + float(r_data["speed"]) * delta
			if rx > 4.6:
				rx = -4.6
			r_data["x"] = rx
			var ry: float = -0.164 + sin(_anim_t * 2.2 + float(i) * 1.1) * 0.003
			var sx: float = float(r_data["sx"])
			_river_ripples_mm.set_instance_transform(
				i,
				Transform3D(Basis.from_scale(Vector3(sx, 1.0, 1.0)), Vector3(rx, ry, float(r_data["z"])))
			)
	if _river_boat_node != null:
		_river_boat_x += 0.16 * delta
		if _river_boat_x > 4.6:
			_river_boat_x = -4.6
		_river_boat_node.position.x = _river_boat_x
		_river_boat_node.position.y = -0.145 + sin(_anim_t * 2.4) * 0.014
		_river_boat_node.rotation.z = sin(_anim_t * 1.9) * 0.045
		_river_boat_node.rotation.x = cos(_anim_t * 1.5) * 0.025


func _build_prop_shadows() -> void:
	# Seluruh 9 bayangan cakram statis + 4 pita AO dinding digabung ke 1 MeshInstance3D (menghemat 12 draw call transparan!)
	var shadows_mi := MeshInstance3D.new()
	shadows_mi.name = "WorkshopStaticShadows"
	shadows_mi.mesh = MeshFactory.get_or_build("workshop_static_shadows_batched_v1", func(b: MeshFactory.MeshBuilder) -> void:
		var shadow_specs: Array[Dictionary] = [
			{"pos": Vector3(0.62, 0.070, -1.58), "r": 0.64}, # Meja kerja
			{"pos": Vector3(-0.30, 0.070, -1.78), "r": 0.48}, # Kompresor
			{"pos": Vector3(-1.18, 0.070, -1.85), "r": 0.46}, # Rak ban
			{"pos": Vector3(-1.34, 0.070, -1.34), "r": 0.26}, # Tumpukan ban serep
			{"pos": Vector3(1.30, 0.070, -0.94), "r": 0.28}, # Ember air
			{"pos": Vector3(-2.76, 0.025, -0.36), "r": 0.44}, # Plang ban bekas trotoar kiri
			{"pos": Vector3(-2.66, 0.025, -1.42), "r": 0.36}, # Pohon kiri
			{"pos": Vector3(2.66, 0.025, -1.42), "r": 0.36}, # Pohon kanan
			{"pos": Vector3(2.44, 0.025, -0.28), "r": 0.20}, # Tiang lampu jalan
		]
		for sp: Dictionary in shadow_specs:
			b.add_shadow_disc(Transform3D(Basis.IDENTITY, sp["pos"] as Vector3), 18, float(sp["r"]), 0.42)
		b.add_ao_strip(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.071, -2.28)), 3.22, 0.32, 0.28)
		b.add_ao_strip(Transform3D(Basis(Vector3.UP, deg_to_rad(90.0)), Vector3(-1.58, 0.071, -1.46)), 1.74, 0.26, 0.25)
		b.add_ao_strip(Transform3D(Basis(Vector3.UP, deg_to_rad(-90.0)), Vector3(1.58, 0.071, -1.46)), 1.74, 0.26, 0.25)
		b.add_ao_strip(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.025, -0.52)), 3.40, 0.22, 0.22)
	)
	shadows_mi.material_override = Palette.mat_unshaded_alpha()
	_workshop_root.add_child(shadows_mi)


func _build_tent_variants() -> void:
	# Holder kosong; tiap varian atap dibangun lazy saat dipasang agar startup tidak membakar waktu membangun 6 atap tak terpakai.
	_tent_holder = Node3D.new()
	_tent_holder.name = "TentHolder"
	_workshop_root.add_child(_tent_holder)


func _ensure_tent_built(tent_id: String) -> Node3D:
	var valid_id: String = tent_id if tent_id in SaveManager.VALID_TENTS else "tent_default"
	if _tent_meshes.has(valid_id):
		return _tent_meshes[valid_id]
	var col_main: Color = Palette.TENT_BLUE
	var col_rib: Color = Color("3B6A8F")
	var trim_col: Color = Palette.CARAMEL
	var valance_col: Color = Color("3B6A8F")
	var has_crown: bool = false
	var has_mini_trophy: bool = false
	var is_retro: bool = false
	var is_racing: bool = false
	match valid_id:
		"tent_emerald":
			col_main = Palette.TENT_EMERALD
			col_rib = Palette.TENT_EMERALD_ALT
			trim_col = Palette.PINE
			valance_col = Color("3E7350")
		"tent_pecel":
			col_main = Palette.TENT_PECEL_ORANGE
			col_rib = Palette.TENT_PECEL_YELLOW
			trim_col = Palette.GOLD_CRUST
			valance_col = Palette.TENT_PECEL_YELLOW
		"tent_baja":
			col_main = Palette.TENT_BAJA_RED
			col_rib = Color("A3352B")
			trim_col = Palette.STEEL_GRAY
			valance_col = Palette.STEEL_GRAY
		"tent_retro":
			col_main = Palette.TENT_RETRO_MINT
			col_rib = Palette.TENT_RETRO_CORAL
			trim_col = Palette.FLOUR_WHITE
			valance_col = Palette.TENT_RETRO_CORAL
			is_retro = true
		"tent_sultan":
			col_main = Palette.TENT_SULTAN_DARK
			col_rib = Palette.TENT_SULTAN_GOLD
			trim_col = Palette.ACCENT_GOLD
			valance_col = Palette.ACCENT_GOLD
			has_crown = true
		"tent_balap":
			col_main = Palette.TENT_BALAP_RED
			col_rib = Color("9A2620")
			trim_col = Palette.TENT_BALAP_CREAM
			valance_col = Palette.ACCENT_GOLD
			has_mini_trophy = true
			is_racing = true

	var mesh: ArrayMesh = MeshFactory.get_or_build("mesh_roof_v4_" + valid_id, func(b: MeshFactory.MeshBuilder) -> void:
		var roof_tilt := Basis(Vector3.RIGHT, deg_to_rad(13.0))
		var roof_center := Vector3(0.0, 2.11, -2.01)
		b.add_rounded_slab(Transform3D(roof_tilt, roof_center + Vector3(0.0, -0.055, 0.0)), Vector3(3.72, 0.05, 1.06), 0.015, Palette.DARK_BROWN)
		b.add_rounded_slab(Transform3D(roof_tilt, roof_center), Vector3(3.78, 0.08, 1.12), 0.025, col_main)
		for rib_i: int in range(-6, 7):
			var rx: float = float(rib_i) * 0.28
			var r_col: Color = col_rib
			if is_retro:
				var m3: int = posmod(rib_i, 3)
				r_col = Palette.TENT_RETRO_CORAL if m3 == 0 else (Palette.FLOUR_WHITE if m3 == 1 else Palette.CUSTARD)
			elif is_racing:
				if absi(rib_i) == 1:
					r_col = Palette.TENT_BALAP_CREAM
				elif absi(rib_i) == 2:
					r_col = Palette.ACCENT_GOLD
			b.add_rounded_slab(
				Transform3D(roof_tilt, roof_center + Vector3(rx, 0.048, 0.0)),
				Vector3(0.10, 0.032, 1.08), 0.012, r_col
			)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.96, -1.46)), Vector3(3.80, 0.11, 0.08), 0.02, trim_col)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.88, -1.45)), Vector3(3.76, 0.05, 0.06), 0.015, valance_col)

		if has_crown:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 2.04, -1.45)), Vector3(0.68, 0.10, 0.10), 0.025, Palette.ACCENT_GOLD)
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 2.13, -1.45)), Vector3(0.075, 0.075, 0.075), Palette.ACCENT_GOLD)
		elif has_mini_trophy:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 2.02, -1.45)), Vector3(0.42, 0.06, 0.10), 0.015, Palette.DARK_BROWN)
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 2.10, -1.45)), 0.03, 0.05, 0.08, Palette.ACCENT_GOLD, 8)
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 2.18, -1.45)), 0.085, 0.055, 0.10, Palette.ACCENT_GOLD, 10)
	)
	var mi := MeshInstance3D.new()
	mi.name = valid_id
	mi.mesh = mesh
	mi.material_override = Palette.mat_metal() if (valid_id == "tent_sultan" or valid_id == "tent_balap") else Palette.mat_matte()
	mi.visible = false
	_tent_holder.add_child(mi)
	_tent_meshes[valid_id] = mi
	return mi


func _build_rolling_door() -> void:
	# Kotak gulungan rolling door di bawah lis atap (terpasang permanen di belakang bendera & lampu kafe)
	_rolling_door_hood_mi = MeshInstance3D.new()
	_rolling_door_hood_mi.name = "RollingDoorHood"
	_rolling_door_hood_mi.mesh = MeshFactory.get_or_build("workshop_rolling_door_hood_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.86, -1.56)), Vector3(3.36, 0.14, 0.18), 0.025, Color("566670"))
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.80, -1.48)), Vector3(3.38, 0.04, 0.06), 0.01, Color("3D4850"))
		for sx: float in [-1.62, 1.62]:
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(sx, 1.86, -1.56)), Vector3(0.10, 0.16, 0.21), Color("3D4850"))
	)
	_rolling_door_hood_mi.material_override = Palette.mat_matte()
	_workshop_root.add_child(_rolling_door_hood_mi)

	# Pivot daun rolling door di tepi atas (y = 0 atas -> y = -ROLLING_DOOR_LENGTH ambang lantai)
	_rolling_door_pivot = Node3D.new()
	_rolling_door_pivot.name = "RollingDoorPivot"
	_rolling_door_pivot.position = ROLLING_DOOR_TOP_POS
	_rolling_door_pivot.rotation = Vector3(ROLLING_DOOR_TILT_RAD, 0.0, 0.0)
	_workshop_root.add_child(_rolling_door_pivot)

	# Rel besi pemandu kiri & kanan (tampak saat pintu menutup/bergerak, tersembunyi rapi saat terbuka penuh)
	_rolling_door_rails_mi = MeshInstance3D.new()
	_rolling_door_rails_mi.name = "RollingDoorRails"
	_rolling_door_rails_mi.mesh = MeshFactory.get_or_build("workshop_rolling_door_rails_v1", func(b: MeshFactory.MeshBuilder) -> void:
		for sx: float in [-1.61, 1.61]:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(sx, -ROLLING_DOOR_LENGTH * 0.5, 0.0)), Vector3(0.09, ROLLING_DOOR_LENGTH, 0.085), 0.015, Color("445058"))
	)
	_rolling_door_rails_mi.material_override = Palette.mat_matte()
	_rolling_door_pivot.add_child(_rolling_door_rails_mi)

	# Daun bilah besi bergelombang (13 bilah horizontal hangat yang tergulung ke atas melalui scale.y)
	_rolling_door_slats_mi = MeshInstance3D.new()
	_rolling_door_slats_mi.name = "RollingDoorSlats"
	_rolling_door_slats_mi.mesh = MeshFactory.get_or_build("workshop_rolling_door_slats_v1", func(b: MeshFactory.MeshBuilder) -> void:
		var slat_count: int = 13
		var slat_span: float = ROLLING_DOOR_LENGTH - 0.11
		var slat_h: float = slat_span / float(slat_count)
		# Pelat dasar tipis agar tidak pernah ada celah tembus pandang antar bilah
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -slat_span * 0.5, -0.015)), Vector3(3.16, slat_span, 0.025), Color("6B7D86"))
		for i: int in slat_count:
			var cy: float = -(float(i) + 0.5) * slat_h
			var slat_col: Color = Color("B8C8CE") if (i % 2 == 0) else Color("A7B8BF")
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, cy, 0.012)), Vector3(3.14, slat_h * 0.84, 0.042), 0.010, slat_col)
			# Alur bayangan tipis antar bilah
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, cy - slat_h * 0.45, 0.024)), Vector3(3.12, 0.014, 0.016), Color("6A7B84"))
		# Lis tepi kiri & kanan daun rolling door
		for sx: float in [-1.54, 1.54]:
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(sx, -slat_span * 0.5, 0.025)), Vector3(0.055, slat_span, 0.032), Color("7F929B"))
	)
	_rolling_door_slats_mi.material_override = Palette.mat_matte()
	_rolling_door_pivot.add_child(_rolling_door_slats_mi)

	# Palang bawah kaku + gagang tarik kembar + gembok kuningan emas (tidak ikut gepeng saat digulung!)
	_rolling_door_bottom_bar = Node3D.new()
	_rolling_door_bottom_bar.name = "RollingDoorBottomBar"
	_rolling_door_pivot.add_child(_rolling_door_bottom_bar)

	var bar_mi := MeshInstance3D.new()
	bar_mi.mesh = MeshFactory.get_or_build("workshop_rolling_door_bar_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.015)), Vector3(3.18, 0.115, 0.075), 0.018, Color("4D5B63"))
		# 2 gagang tarik krom di kiri & kanan bawah
		for hx: float in [-0.88, 0.88]:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(hx, 0.005, 0.065)), Vector3(0.30, 0.032, 0.028), 0.008, Palette.CHROME_WARM)
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(hx - 0.12, 0.005, 0.048)), Vector3(0.032, 0.030, 0.035), Palette.STEEL_GRAY)
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(hx + 0.12, 0.005, 0.048)), Vector3(0.032, 0.030, 0.035), Palette.STEEL_GRAY)
		# Dudukan kait kunci tengah
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.010, 0.058)), Vector3(0.16, 0.085, 0.030), 0.010, Color("38434A"))
	)
	bar_mi.material_override = Palette.mat_matte()
	_rolling_door_bottom_bar.add_child(bar_mi)

	var padlock_mi := MeshInstance3D.new()
	padlock_mi.mesh = MeshFactory.get_or_build("workshop_rolling_door_padlock_v1", func(b: MeshFactory.MeshBuilder) -> void:
		# Badan gembok emas + lengkung pengait krom
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.045, 0.085)), Vector3(0.115, 0.110, 0.050), 0.016, Palette.ACCENT_GOLD)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.045, 0.112)), Vector3(0.022, 0.044, 0.008), Palette.DARK_BROWN)
		b.add_torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.012, 0.085)), 0.024, 0.046, Palette.CHROME_WARM)
	)
	padlock_mi.material_override = Palette.mat_metal()
	_rolling_door_bottom_bar.add_child(padlock_mi)

	# Plang gantung mungil "TUTUP" di tengah daun rolling door saat bengkel tutup
	_rolling_door_sign_node = Node3D.new()
	_rolling_door_sign_node.name = "RollingDoorClosedSign"
	_rolling_door_sign_node.position = Vector3(0.0, -0.88, 0.055)
	_rolling_door_pivot.add_child(_rolling_door_sign_node)

	var sign_board := MeshInstance3D.new()
	sign_board.mesh = MeshFactory.get_or_build("workshop_rolling_door_sign_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0)), Vector3(0.92, 0.34, 0.036), 0.014, Palette.FLOUR_WHITE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.012)), Vector3(0.84, 0.26, 0.028), 0.010, Palette.UI_CORAL)
		# Tali gantungan V & paku di atas papan
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -0.52), Vector3(-0.10, 0.23, 0.0)), 0.010, 0.010, 0.20, Palette.DARK_BROWN, 6)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, 0.52), Vector3(0.10, 0.23, 0.0)), 0.010, 0.010, 0.20, Palette.DARK_BROWN, 6)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.31, 0.01)), Vector3(0.026, 0.026, 0.022), Palette.ACCENT_GOLD)
	)
	sign_board.material_override = Palette.mat_matte()
	_rolling_door_sign_node.add_child(sign_board)

	var closed_lbl := Label3D.new()
	closed_lbl.name = "ClosedSignLabel"
	closed_lbl.text = Loc.t("sign_closed")
	closed_lbl.font = Palette.font_display()
	closed_lbl.pixel_size = 0.0042
	closed_lbl.font_size = 46
	closed_lbl.outline_size = 6
	closed_lbl.modulate = Palette.FLOUR_WHITE
	closed_lbl.outline_modulate = Palette.UI_ESPRESSO
	closed_lbl.position = Vector3(0.0, 0.0, 0.034)
	_rolling_door_sign_node.add_child(closed_lbl)
	_closed_sign_lbl = closed_lbl

	_apply_rolling_door_pose()


func set_rolling_door_closed(closed: bool, instant: bool = false) -> void:
	_rolling_door_target_t = 1.0 if closed else 0.0
	if instant or (GameManager != null and GameManager.is_reduced_motion()):
		_rolling_door_closed_t = _rolling_door_target_t
		_apply_rolling_door_pose()


func is_rolling_door_closed() -> bool:
	return _rolling_door_target_t >= 0.5


func _apply_rolling_door_pose() -> void:
	var t: float = clampf(_rolling_door_closed_t, 0.0, 1.0)
	var is_open_fully: bool = t <= 0.005
	if _rolling_door_rails_mi != null:
		_rolling_door_rails_mi.visible = not is_open_fully
	if _rolling_door_slats_mi != null:
		_rolling_door_slats_mi.visible = not is_open_fully
		_rolling_door_slats_mi.scale = Vector3(1.0, maxf(0.001, t), 1.0)
	if _rolling_door_bottom_bar != null:
		_rolling_door_bottom_bar.visible = not is_open_fully
		_rolling_door_bottom_bar.position = Vector3(0.0, -(ROLLING_DOOR_LENGTH - 0.055) * t, 0.0)
	if _rolling_door_sign_node != null:
		_rolling_door_sign_node.visible = t > 0.62
		if _rolling_door_sign_node.visible:
			var s_vis: float = clampf((t - 0.62) / 0.38, 0.0, 1.0)
			_rolling_door_sign_node.scale = Vector3(s_vis, s_vis, 1.0)
			_rolling_door_sign_node.position = Vector3(0.0, -0.88 * t, 0.055)


func _update_rolling_door(delta: float, reduced_motion: bool) -> void:
	if is_equal_approx(_rolling_door_closed_t, _rolling_door_target_t):
		if _rolling_door_sign_node != null and _rolling_door_sign_node.visible and not reduced_motion:
			_rolling_door_sign_node.rotation.z = sin(_anim_t * 2.1) * 0.035
		return
	if reduced_motion:
		_rolling_door_closed_t = _rolling_door_target_t
	else:
		_rolling_door_closed_t = move_toward(_rolling_door_closed_t, _rolling_door_target_t, delta * 2.6)
	_apply_rolling_door_pose()


func _build_tire_sign_lettering() -> void:
	# Tulisan cat kuas melengkung "TAMBAL • BAN" dipanggang 1x lewat SubViewport 2D -> 1 QuadMesh (hemat 10-21 draw call!)
	_sign_text_vp = SubViewport.new()
	_sign_text_vp.name = "TireSignTextViewport"
	_sign_text_vp.size = Vector2i(256, 256)
	_sign_text_vp.disable_3d = true
	_sign_text_vp.msaa_3d = Viewport.MSAA_DISABLED
	_sign_text_vp.transparent_bg = true
	_sign_text_vp.handle_input_locally = false
	_sign_text_vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	_sign_pivot.add_child(_sign_text_vp)

	_sign_text_canvas = TireSignCanvas.new()
	_sign_text_canvas.name = "TireSignCanvas"
	_sign_text_canvas.size = Vector2(256.0, 256.0)
	_sign_text_canvas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sign_text_vp.add_child(_sign_text_canvas)

	var qm := QuadMesh.new()
	qm.size = Vector2(0.94, 0.94)
	var mat := StandardMaterial3D.new()
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.albedo_texture = _sign_text_vp.get_texture()
	mat.cull_mode = BaseMaterial3D.CULL_BACK
	mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS

	_sign_text_quad = MeshInstance3D.new()
	_sign_text_quad.name = "TireSignTextQuad"
	_sign_text_quad.mesh = qm
	_sign_text_quad.material_override = mat
	_sign_text_quad.position = Vector3(0.0, 0.0, 0.146)
	_sign_pivot.add_child(_sign_text_quad)


func _update_tire_sign_paint(paint_col: Color) -> void:
	if _sign_text_canvas == null or _sign_text_vp == null:
		return
	if _sign_last_paint_col.is_equal_approx(paint_col):
		return
	_sign_last_paint_col = paint_col
	_sign_text_canvas.paint_col = paint_col
	_sign_text_canvas.queue_redraw()
	_sign_text_vp.render_target_update_mode = SubViewport.UPDATE_ONCE


static func _append_used_tire_sign_mesh(
	b: MeshFactory.MeshBuilder,
	rubber_outer: Color,
	sidewall_col: Color,
	inner_col: Color,
	stand_col: Color,
	whitewall_col: Color = Color(0, 0, 0, 0)
) -> void:
	# Profil ban bekas realistis berdiri di trotoar (putar +90 deg X agar sisi depan +Y menghadap +Z ke kamera)
	var tire_xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
	var profile := PackedVector2Array([
		Vector2(0.450, -0.112),
		Vector2(0.475, -0.062),
		Vector2(0.475, 0.062),
		Vector2(0.450, 0.112),
		Vector2(0.405, 0.132),
		Vector2(0.258, 0.132),
		Vector2(0.212, 0.106),
		Vector2(0.195, 0.062),
		Vector2(0.195, -0.062),
		Vector2(0.212, -0.106),
		Vector2(0.258, -0.126),
		Vector2(0.405, -0.126),
		Vector2(0.450, -0.112),
	])
	var has_ww: bool = whitewall_col.a > 0.1
	var rim_front_col: Color = whitewall_col if has_ww else inner_col
	var seg_cols := PackedColorArray([
		rubber_outer,
		rubber_outer,
		rubber_outer,
		rubber_outer,
		sidewall_col,
		rim_front_col,
		inner_col,
		inner_col,
		inner_col,
		inner_col,
		sidewall_col,
		rubber_outer,
	])
	b.add_lathe(tire_xf, profile, seg_cols, 24)

	# 18 blok kembang ban (tread lugs) di sekeliling luar agar siluet ban bekas langsung kentara
	var lug_col: Color = rubber_outer.darkened(0.14)
	for t_i: int in 18:
		var ang: float = TAU * float(t_i) / 18.0
		var lug_pos := Vector3(cos(ang) * 0.478, sin(ang) * 0.478, 0.0)
		var lug_basis := Basis(Vector3.BACK, ang)
		b.add_rounded_slab(Transform3D(lug_basis, lug_pos), Vector3(0.036, 0.070, 0.205), 0.008, lug_col)

	# Ganjalan rendah ringkas di kiri-kanan dasar ban agar menapak mantap di trotoar tanpa menutupi siluet bulat ban
	b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.468, -0.01)), Vector3(0.38, 0.036, 0.23), 0.010, stand_col)
	b.add_rounded_slab(Transform3D(Basis(Vector3.BACK, deg_to_rad(-28.0)), Vector3(-0.19, -0.440, 0.0)), Vector3(0.085, 0.056, 0.19), 0.010, stand_col.lightened(0.06))
	b.add_rounded_slab(Transform3D(Basis(Vector3.BACK, deg_to_rad(28.0)), Vector3(0.19, -0.440, 0.0)), Vector3(0.085, 0.056, 0.19), 0.010, stand_col.lightened(0.06))


func _build_sign_variants() -> void:
	# Varian penanda ban bekas dibangun lazy saat dipakai agar startup tidak membangun 3 varian tersembunyi.
	pass


func _ensure_sign_built(sign_id: String) -> Node3D:
	if _sign_pivot == null:
		return null
	var valid_id: String = sign_id if sign_id in SaveManager.VALID_SIGNS else "sign_wood"
	if _sign_nodes.has(valid_id):
		return _sign_nodes[valid_id]
	match valid_id:
		"sign_wood":
			var s_wood := MeshInstance3D.new()
			s_wood.name = "sign_wood"
			s_wood.mesh = MeshFactory.get_or_build("sign_tire_classic_v8", func(b: MeshFactory.MeshBuilder) -> void:
				_append_used_tire_sign_mesh(b, Color("2A2523"), Color("38312E"), Color("1E1A18"), Palette.CURB_DARK)
			)
			s_wood.material_override = Palette.mat_matte()
			s_wood.visible = false
			_sign_pivot.add_child(s_wood)
			_sign_nodes["sign_wood"] = s_wood
		"sign_retro":
			var s_retro := MeshInstance3D.new()
			s_retro.name = "sign_retro"
			s_retro.mesh = MeshFactory.get_or_build("sign_tire_retro_v8", func(b: MeshFactory.MeshBuilder) -> void:
				_append_used_tire_sign_mesh(b, Color("2B2624"), Color("354A61"), Color("1D2A38"), Palette.STEEL_GRAY, Palette.FLOUR_WHITE)
				for k: int in 4:
					var a: float = PI * 0.25 + float(k) * PI * 0.5
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(cos(a) * 0.236, sin(a) * 0.236, 0.136)), Vector3(0.022, 0.022, 0.016), Palette.CHROME_WARM)
			)
			s_retro.material_override = Palette.mat_matte()
			s_retro.visible = false
			_sign_pivot.add_child(s_retro)
			_sign_nodes["sign_retro"] = s_retro
		"sign_neon":
			var s_neon := Node3D.new()
			s_neon.name = "sign_neon"
			s_neon.visible = false
			_sign_pivot.add_child(s_neon)
			var neon_body := MeshInstance3D.new()
			neon_body.mesh = MeshFactory.get_or_build("sign_tire_neon_body_v8", func(b: MeshFactory.MeshBuilder) -> void:
				_append_used_tire_sign_mesh(b, Color("221E1C"), Color("322824"), Color("1B1614"), Palette.TENT_SULTAN_DARK)
			)
			neon_body.material_override = Palette.mat_matte()
			s_neon.add_child(neon_body)
			var neon_glow := MeshInstance3D.new()
			neon_glow.mesh = MeshFactory.get_or_build("sign_tire_neon_glow_v8", func(b: MeshFactory.MeshBuilder) -> void:
				var ring_xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.136))
				b.add_torus(ring_xf, 0.204, 0.238, Palette.LAMP)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.485, 0.0, 0.05)), Vector3(0.052, 0.052, 0.045), Palette.LAMP)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.485, 0.0, 0.05)), Vector3(0.052, 0.052, 0.045), Palette.LAMP)
			)
			neon_glow.material_override = Palette.mat_lamp()
			s_neon.add_child(neon_glow)
			_sign_nodes["sign_neon"] = s_neon
		"sign_sultan":
			var s_sultan := Node3D.new()
			s_sultan.name = "sign_sultan"
			s_sultan.visible = false
			_sign_pivot.add_child(s_sultan)
			var sul_bg := MeshInstance3D.new()
			sul_bg.mesh = MeshFactory.get_or_build("sign_tire_sultan_bg_v8", func(b: MeshFactory.MeshBuilder) -> void:
				_append_used_tire_sign_mesh(b, Color("1D1A18"), Color("2A2421"), Color("151210"), Palette.TENT_SULTAN_DARK)
			)
			sul_bg.material_override = Palette.mat_matte()
			s_sultan.add_child(sul_bg)
			var sul_gold := MeshInstance3D.new()
			sul_gold.mesh = MeshFactory.get_or_build("sign_tire_sultan_gold_v8", func(b: MeshFactory.MeshBuilder) -> void:
				var ring_xf := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, 0.136))
				b.add_torus(ring_xf, 0.202, 0.240, Palette.ACCENT_GOLD)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.485, 0.0, 0.05)), Vector3(0.050, 0.050, 0.04), Palette.ACCENT_GOLD)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.485, 0.0, 0.05)), Vector3(0.050, 0.050, 0.04), Palette.ACCENT_GOLD)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.52, 0.0)), Vector3(0.30, 0.072, 0.09), 0.015, Palette.ACCENT_GOLD)
				for cx: float in [-0.105, 0.0, 0.105]:
					var h_spike: float = 0.090 if absf(cx) < 0.01 else 0.068
					b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(cx, 0.55 + h_spike * 0.5, 0.0)), 0.008, 0.030, h_spike, Palette.ACCENT_GOLD, 6)
			)
			sul_gold.material_override = Palette.mat_metal()
			s_sultan.add_child(sul_gold)
			_sign_nodes["sign_sultan"] = s_sultan
	return _sign_nodes.get(valid_id, null) as Node3D


func _build_decor_variants() -> void:
	# Holder kosong; tiap dekor dibangun lazy hanya saat dipasang!
	_decor_holder = Node3D.new()
	_decor_holder.name = "DecorHolder"
	_workshop_root.add_child(_decor_holder)


func _ensure_decor_built(decor_id: String) -> Node3D:
	if decor_id == "decor_none" or _decor_holder == null:
		return null
	if _decor_nodes.has(decor_id):
		return _decor_nodes[decor_id]
	match decor_id:
		"decor_pennant":
			var d_pennant := MeshInstance3D.new()
			d_pennant.name = "decor_pennant"
			d_pennant.mesh = MeshFactory.get_or_build("decor_pennant_v4", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.855, -1.45)), Vector3(3.48, 0.018, 0.018), Palette.DARK_BROWN)
				var flag_cols: Array[Color] = [
					Palette.TENT_BAJA_RED, Palette.BUTTER, Palette.TENT_BLUE, Palette.TENT_PECEL_ORANGE, Palette.TENT_RETRO_MINT,
				]
				for f_i: int in 11:
					var t: float = float(f_i) / 10.0
					var fx: float = lerpf(-1.55, 1.55, t)
					var sag: float = -sin(t * PI) * 0.055
					var col: Color = flag_cols[f_i % flag_cols.size()]
					b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, PI * 0.25), Vector3(fx, 1.805 + sag, -1.45)), Vector3(0.11, 0.11, 0.022), 0.01, col)
			)
			d_pennant.material_override = Palette.mat_matte()
			d_pennant.visible = false
			_decor_holder.add_child(d_pennant)
			_decor_nodes["decor_pennant"] = d_pennant
		"decor_bensin":
			var d_bensin := Node3D.new()
			d_bensin.name = "decor_bensin"
			d_bensin.visible = false
			_decor_holder.add_child(d_bensin)
			var bensin_shadow := MeshInstance3D.new()
			bensin_shadow.mesh = MeshFactory.get_shadow_disc(16, 0.36, 0.36)
			bensin_shadow.material_override = Palette.mat_unshaded_alpha()
			bensin_shadow.position = Vector3(-2.06, 0.026, -1.00)
			d_bensin.add_child(bensin_shadow)
			var bensin_mi := MeshInstance3D.new()
			bensin_mi.mesh = MeshFactory.get_or_build("decor_bensin_v4", func(b: MeshFactory.MeshBuilder) -> void:
				var ox: float = -2.06
				var oz: float = -1.00
				for lx: float in [-0.24, 0.24]:
					for lz: float in [-0.14, 0.14]:
						b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(ox + lx, 0.34, oz + lz)), 0.022, 0.022, 0.66, Palette.CARAMEL, 8)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(ox, 0.16, oz)), Vector3(0.56, 0.04, 0.34), 0.01, Palette.PINE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(ox, 0.44, oz)), Vector3(0.56, 0.04, 0.34), 0.01, Palette.PINE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(ox, 0.72, oz - 0.10)), Vector3(0.58, 0.14, 0.045), 0.015, Palette.TENT_BAJA_RED)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(ox, 0.72, oz - 0.075)), Vector3(0.46, 0.06, 0.02), 0.008, Palette.BUTTER)
				for row_y: float in [0.27, 0.55]:
					for b_i: int in 3:
						var bx: float = ox - 0.15 + float(b_i) * 0.15
						b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(bx, row_y, oz + 0.02)), 0.044, 0.046, 0.16, Palette.BENSIN_AMBER, 8)
						b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(bx, row_y + 0.10, oz + 0.02)), 0.018, 0.026, 0.06, Palette.FLOUR_WHITE, 8)
						b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(bx, row_y + 0.135, oz + 0.02)), 0.022, 0.022, 0.025, Palette.TENT_BAJA_RED, 8)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(ox + 0.25, 0.52, oz + 0.06)), 0.055, 0.014, 0.11, Palette.TENT_BAJA_RED, 8)
			)
			bensin_mi.material_override = Palette.mat_matte()
			d_bensin.add_child(bensin_mi)
			_decor_nodes["decor_bensin"] = d_bensin
		"decor_coffee":
			var d_coffee := Node3D.new()
			d_coffee.name = "decor_coffee"
			d_coffee.visible = false
			_decor_holder.add_child(d_coffee)
			var cof_shadow := MeshInstance3D.new()
			cof_shadow.mesh = MeshFactory.get_shadow_disc(16, 0.42, 0.36)
			cof_shadow.material_override = Palette.mat_unshaded_alpha()
			cof_shadow.position = Vector3(-2.10, 0.026, -0.96)
			d_coffee.add_child(cof_shadow)
			var cof_mi := MeshInstance3D.new()
			cof_mi.mesh = MeshFactory.get_or_build("decor_coffee_v4", func(b: MeshFactory.MeshBuilder) -> void:
				var ox: float = -2.10
				var oz: float = -0.96
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(ox, 0.28, oz)), Vector3(0.68, 0.40, 0.42), 0.025, Palette.CARAMEL)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(ox, 0.50, oz)), Vector3(0.74, 0.06, 0.48), 0.02, Palette.PINE)
				for wx: float in [-0.26, 0.26]:
					b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(ox + wx, 0.10, oz + 0.20)), 0.09, 0.09, 0.04, Palette.RUBBER_DARK, 10)
				for px: float in [-0.30, 0.30]:
					b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(ox + px, 0.78, oz - 0.14)), 0.022, 0.022, 0.56, Palette.DARK_BROWN, 8)
				var mini_tilt := Basis(Vector3.RIGHT, deg_to_rad(14.0))
				b.add_rounded_slab(Transform3D(mini_tilt, Vector3(ox, 1.05, oz)), Vector3(0.84, 0.055, 0.56), 0.02, Palette.TENT_RETRO_MINT)
				for s_i: int in [-2, 0, 2]:
					b.add_rounded_slab(Transform3D(mini_tilt, Vector3(ox + float(s_i) * 0.14, 1.08, oz)), Vector3(0.08, 0.02, 0.52), 0.008, Palette.FLOUR_WHITE)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(ox - 0.18, 0.66, oz)), 0.065, 0.07, 0.26, Palette.CHROME_WARM, 10)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(ox - 0.18, 0.80, oz)), 0.048, 0.055, 0.05, Palette.TENT_BAJA_RED, 8)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(ox + 0.14, 0.64, oz)), 0.09, 0.09, 0.22, Palette.CUSTARD, 10)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(ox + 0.14, 0.76, oz)), 0.095, 0.095, 0.035, Palette.TENT_BLUE, 10)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(ox - 0.02, 0.58, oz + 0.12)), 0.035, 0.030, 0.08, Palette.FLOUR_WHITE, 8)
			)
			cof_mi.material_override = Palette.mat_matte()
			d_coffee.add_child(cof_mi)
			_decor_nodes["decor_coffee"] = d_coffee
		"decor_trophy":
			var d_trophy := Node3D.new()
			d_trophy.name = "decor_trophy"
			d_trophy.visible = false
			_decor_holder.add_child(d_trophy)
			var tr_cloth := MeshInstance3D.new()
			tr_cloth.mesh = MeshFactory.get_or_build("decor_trophy_banners_v5", func(b: MeshFactory.MeshBuilder) -> void:
				for side_sign: float in [-1.0, 1.0]:
					var sx: float = side_sign * 1.66
					b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(sx, 0.98, -1.12)), 0.022, 0.026, 0.80, Palette.DARK_BROWN, 8)
					var bx: float = sx + side_sign * 0.15
					b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(bx, 1.32, -1.12)), 0.015, 0.015, 0.28, Palette.DARK_BROWN, 6)
					b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(bx, 1.13, -1.12)), Vector3(0.24, 0.34, 0.036), 0.01, Palette.TENT_BALAP_RED)
					b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(bx, 1.13, -1.10)), Vector3(0.16, 0.11, 0.025), 0.008, Palette.ACCENT_GOLD)
			)
			tr_cloth.material_override = Palette.mat_matte()
			d_trophy.add_child(tr_cloth)
			var tr_gold := MeshInstance3D.new()
			tr_gold.mesh = MeshFactory.get_or_build("decor_trophy_gold_v4", func(b: MeshFactory.MeshBuilder) -> void:
				for sx: float in [-1.66, 1.66]:
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 1.40, -1.12)), Vector3(0.055, 0.055, 0.055), Palette.ACCENT_GOLD)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.58, 0.48, -1.68)), Vector3(0.14, 0.06, 0.14), 0.015, Palette.DARK_BROWN)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.58, 0.56, -1.68)), 0.025, 0.045, 0.11, Palette.ACCENT_GOLD, 8)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.58, 0.67, -1.68)), 0.088, 0.052, 0.13, Palette.ACCENT_GOLD, 10)
				b.add_torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.58, 0.67, -1.68)), 0.016, 0.095, Palette.ACCENT_GOLD)
			)
			tr_gold.material_override = Palette.mat_metal()
			d_trophy.add_child(tr_gold)
			_decor_nodes["decor_trophy"] = d_trophy
	return _decor_nodes.get(decor_id, null) as Node3D


func _build_lamp_variants() -> void:
	# Holder kosong; tiap varian lampu dibangun lazy hanya saat dipasang!
	_lamp_decor_holder = Node3D.new()
	_lamp_decor_holder.name = "LampDecorHolder"
	_workshop_root.add_child(_lamp_decor_holder)


func _ensure_lamp_built(lamp_id: String) -> Node3D:
	if lamp_id == "lamp_default" or _lamp_decor_holder == null:
		return null
	if _lamp_nodes.has(lamp_id):
		return _lamp_nodes[lamp_id]
	match lamp_id:
		"lamp_string":
			var l_string := Node3D.new()
			l_string.name = "lamp_string"
			l_string.visible = false
			_lamp_decor_holder.add_child(l_string)
			var wire_mi := MeshInstance3D.new()
			wire_mi.mesh = MeshFactory.get_or_build("lamp_string_wire_v4", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 1.91, -1.39)), Vector3(3.52, 0.018, 0.018), Palette.DARK_BROWN)
				for i: int in 7:
					var t: float = float(i) / 6.0
					var bx: float = lerpf(-1.52, 1.52, t)
					b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(bx, 1.88, -1.39)), 0.012, 0.012, 0.06, Palette.DARK_BROWN, 6)
			)
			wire_mi.material_override = Palette.mat_matte()
			l_string.add_child(wire_mi)
			var bulbs_mi := MeshInstance3D.new()
			bulbs_mi.mesh = MeshFactory.get_or_build("lamp_string_bulbs_v4", func(b: MeshFactory.MeshBuilder) -> void:
				for i: int in 7:
					var t: float = float(i) / 6.0
					var bx: float = lerpf(-1.52, 1.52, t)
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(bx, 1.83, -1.39)), Vector3(0.048, 0.052, 0.048), Palette.LAMP)
			)
			bulbs_mi.material_override = Palette.mat_lamp()
			l_string.add_child(bulbs_mi)
			_lamp_nodes["lamp_string"] = l_string
		"lamp_lantern":
			var l_lantern := Node3D.new()
			l_lantern.name = "lamp_lantern"
			l_lantern.visible = false
			_lamp_decor_holder.add_child(l_lantern)
			var lant_caps := MeshInstance3D.new()
			lant_caps.mesh = MeshFactory.get_or_build("lamp_lantern_caps_v4", func(b: MeshFactory.MeshBuilder) -> void:
				for pos: Vector3 in [
					Vector3(-1.66, 0.96, -0.62), Vector3(1.66, 0.96, -0.62),
					Vector3(-1.74, 1.74, -1.48), Vector3(1.74, 1.74, -1.48),
				]:
					b.add_cylinder(Transform3D(Basis.IDENTITY, pos + Vector3(0.0, 0.125, 0.0)), 0.068, 0.068, 0.032, Palette.DARK_BROWN, 8)
					b.add_cylinder(Transform3D(Basis.IDENTITY, pos + Vector3(0.0, -0.125, 0.0)), 0.062, 0.062, 0.032, Palette.DARK_BROWN, 8)
					b.add_cylinder(Transform3D(Basis.IDENTITY, pos + Vector3(0.0, -0.18, 0.0)), 0.018, 0.026, 0.08, Palette.ACCENT_GOLD, 6)
			)
			lant_caps.material_override = Palette.mat_matte()
			l_lantern.add_child(lant_caps)
			var lant_glow := MeshInstance3D.new()
			lant_glow.mesh = MeshFactory.get_or_build("lamp_lantern_glow_v4", func(b: MeshFactory.MeshBuilder) -> void:
				for pos: Vector3 in [
					Vector3(-1.66, 0.96, -0.62), Vector3(1.66, 0.96, -0.62),
					Vector3(-1.74, 1.74, -1.48), Vector3(1.74, 1.74, -1.48),
				]:
					b.add_sphere(Transform3D(Basis.IDENTITY, pos), Vector3(0.115, 0.11, 0.115), Palette.LANTERN_RED)
			)
			lant_glow.material_override = Palette.mat_lamp()
			l_lantern.add_child(lant_glow)
			_lamp_nodes["lamp_lantern"] = l_lantern
		"lamp_spot":
			var l_spot := Node3D.new()
			l_spot.name = "lamp_spot"
			l_spot.visible = false
			_lamp_decor_holder.add_child(l_spot)
			var spot_metal := MeshInstance3D.new()
			spot_metal.mesh = MeshFactory.get_or_build("lamp_spot_metal_v4", func(b: MeshFactory.MeshBuilder) -> void:
				for sx: float in [-1.24, -0.56, 0.56, 1.24]:
					var tilt := Basis(Vector3.RIGHT, deg_to_rad(32.0))
					b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(sx, 2.02, -1.43)), 0.02, 0.02, 0.10, Palette.STEEL_GRAY, 6)
					b.add_cylinder(Transform3D(tilt, Vector3(sx, 1.98, -1.36)), 0.068, 0.046, 0.14, Palette.CHROME_WARM, 10)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(2.58, 1.66, -0.28)), Vector3(0.32, 0.06, 0.09), 0.02, Palette.CHROME_WARM)
			)
			spot_metal.material_override = Palette.mat_metal()
			l_spot.add_child(spot_metal)
			var spot_lens := MeshInstance3D.new()
			spot_lens.mesh = MeshFactory.get_or_build("lamp_spot_lens_v4", func(b: MeshFactory.MeshBuilder) -> void:
				for sx: float in [-1.24, -0.56, 0.56, 1.24]:
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(sx, 1.94, -1.32)), Vector3(0.052, 0.045, 0.04), Palette.LAMP)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(2.70, 1.59, -0.28)), Vector3(0.075, 0.075, 0.075), Palette.LAMP)
			)
			spot_lens.material_override = Palette.mat_lamp()
			l_spot.add_child(spot_lens)
			_lamp_nodes["lamp_spot"] = l_spot
	return _lamp_nodes.get(lamp_id, null) as Node3D


func _build_chibi_mechanic() -> void:
	# Karakter chibi mekanik tinggi 0.90 m berdiri RAPI DI ATAS TROTOAR (local z = -0.20, di belakang kerb z = +0.16!)
	# Posisi di depan gerbang kanan bengkel (celah terbuka di antara kartu Slot 1 & Slot 2 saat antrean penuh!)
	_char_root = Node3D.new()
	_char_root.name = "ChibiMechanic"
	_char_root.position = Vector3(0.92, 0.025, -0.20)
	_char_root.rotation_degrees = Vector3(0.0, 165.0, 0.0) # Chibi menghadap -Z lokal -> putar ke arah jalan/Slot 1 & kamera
	_workshop_root.add_child(_char_root)

	var shadow := MeshInstance3D.new()
	shadow.name = "ShadowBlob"
	shadow.mesh = MeshFactory.get_shadow_disc(14, 0.22, 0.30)
	shadow.material_override = Palette.mat_unshaded_alpha()
	shadow.position = Vector3(0.0, 0.004, 0.0)
	_char_root.add_child(shadow)

	var leg_mesh: ArrayMesh = MeshFactory.get_or_build("chibi_leg", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_capsule(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.09, 0.0)), 0.058, 0.17, Palette.DARK_BROWN)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.19, -0.03)), Vector3(0.068, 0.048, 0.085), Palette.RUBBER_DARK)
	)
	_char_leg_l = Node3D.new()
	_char_leg_l.position = Vector3(-0.066, 0.25, 0.0)
	_char_root.add_child(_char_leg_l)
	var leg_l_mesh := MeshInstance3D.new()
	leg_l_mesh.mesh = leg_mesh
	leg_l_mesh.material_override = Palette.mat_soft()
	_char_leg_l.add_child(leg_l_mesh)

	_char_leg_r = Node3D.new()
	_char_leg_r.position = Vector3(0.066, 0.25, 0.0)
	_char_root.add_child(_char_leg_r)
	var leg_r_mesh := MeshInstance3D.new()
	leg_r_mesh.mesh = leg_mesh
	leg_r_mesh.material_override = Palette.mat_soft()
	_char_leg_r.add_child(leg_r_mesh)

	_char_body = Node3D.new()
	_char_body.position = Vector3(0.0, 0.25, 0.0)
	_char_root.add_child(_char_body)

	_char_body_mi = MeshInstance3D.new()
	_char_body_mi.material_override = Palette.mat_soft()
	_char_body.add_child(_char_body_mi)

	_char_arm_l = Node3D.new()
	_char_arm_l.position = Vector3(-0.142, 0.19, 0.0)
	_char_body.add_child(_char_arm_l)
	_char_arm_l_mi = MeshInstance3D.new()
	_char_arm_l_mi.material_override = Palette.mat_soft()
	_char_arm_l.add_child(_char_arm_l_mi)

	_char_arm_r = Node3D.new()
	_char_arm_r.position = Vector3(0.142, 0.19, 0.0)
	_char_body.add_child(_char_arm_r)
	_char_arm_r_mi = MeshInstance3D.new()
	_char_arm_r_mi.material_override = Palette.mat_soft()
	_char_arm_r.add_child(_char_arm_r_mi)

	_char_wrench_mi = MeshInstance3D.new()
	_char_wrench_mi.name = "ToolWrench"
	_char_wrench_mi.material_override = Palette.mat_metal()
	_char_wrench_mi.position = Vector3(0.0, -0.155, 0.0)
	_char_arm_r.add_child(_char_wrench_mi)

	# Palu karet tambal ban untuk Tahap 2 (Tambal Ban)
	_char_mallet_mi = MeshInstance3D.new()
	_char_mallet_mi.name = "ToolPatchMallet"
	_char_mallet_mi.mesh = MeshFactory.get_or_build("chibi_tool_mallet_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.0, -0.095)), 0.016, 0.018, 0.19, Palette.CARAMEL, 6)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.0, -0.185)), 0.044, 0.044, 0.12, Palette.TENT_BAJA_RED, 8)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.0, -0.185)), 0.047, 0.047, 0.026, Palette.ACCENT_GOLD, 8)
	)
	_char_mallet_mi.material_override = Palette.mat_matte()
	_char_mallet_mi.position = Vector3(0.0, -0.155, 0.0)
	_char_mallet_mi.visible = false
	_char_arm_r.add_child(_char_mallet_mi)

	# Nozzle / pistol angin kompresor untuk Tahap 3 (Pompa Angin)
	_char_nozzle_mi = MeshInstance3D.new()
	_char_nozzle_mi.name = "ToolAirNozzle"
	_char_nozzle_mi.mesh = MeshFactory.get_or_build("chibi_tool_nozzle_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.02, -0.04)), Vector3(0.036, 0.075, 0.045), Palette.RUBBER_DARK)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.0, 0.015, -0.115)), 0.018, 0.022, 0.16, Palette.ACCENT_GOLD, 6)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.055, -0.075)), Vector3(0.032, 0.032, 0.020), Palette.FLOUR_WHITE)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.012, -0.08)), Vector3(0.016, 0.042, 0.030), Palette.TENT_BAJA_RED)
	)
	_char_nozzle_mi.material_override = Palette.mat_matte()
	_char_nozzle_mi.position = Vector3(0.0, -0.155, 0.0)
	_char_nozzle_mi.visible = false
	_char_arm_r.add_child(_char_nozzle_mi)

	# Ban mini yang digendong mekanik saat berlari dari kendaraan menuju alas kerja bengkel
	_char_carried_tire_mi = MeshInstance3D.new()
	_char_carried_tire_mi.name = "CarriedMiniTire"
	_char_carried_tire_mi.mesh = MeshFactory.get_or_build("chibi_carried_tire_v1", func(b: MeshFactory.MeshBuilder) -> void:
		var rot_x := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
		b.add_torus(rot_x, 0.082, 0.172, Palette.RUBBER_DARK)
		b.add_cylinder(rot_x, 0.090, 0.090, 0.068, Palette.CHROME_WARM, 10)
		b.add_cylinder(rot_x, 0.036, 0.036, 0.080, Palette.CARAMEL, 8)
	)
	_char_carried_tire_mi.material_override = Palette.mat_matte()
	_char_carried_tire_mi.position = Vector3(0.0, 0.145, -0.235)
	_char_carried_tire_mi.visible = false
	_char_body.add_child(_char_carried_tire_mi)

	_char_head = Node3D.new()
	_char_head.position = Vector3(0.0, 0.265, 0.0)
	_char_body.add_child(_char_head)

	_char_head_mi = MeshInstance3D.new()
	_char_head_mi.material_override = Palette.mat_soft()
	_char_head.add_child(_char_head_mi)

	_build_workstation_live_props()
	_build_outfit_mesh_cache()


func _build_workstation_live_props() -> void:
	# Ban kerja 3D di atas alas karet bengkel (muncul saat Tahap 2 Tambal & mengembang saat Tahap 3 Pompa!)
	_work_tire_node = Node3D.new()
	_work_tire_node.name = "ActiveWorkTire"
	_work_tire_node.position = WORK_TIRE_POS_PATCH
	_work_tire_node.visible = false
	_workshop_root.add_child(_work_tire_node)

	var wt_shadow := MeshInstance3D.new()
	wt_shadow.mesh = MeshFactory.get_shadow_disc(16, 0.26, 0.34)
	wt_shadow.material_override = Palette.mat_unshaded_alpha()
	wt_shadow.position = Vector3(0.0, -0.038, 0.0)
	_work_tire_node.add_child(wt_shadow)

	_work_tire_mesh = MeshInstance3D.new()
	_work_tire_mesh.name = "WorkTireMesh"
	_work_tire_mesh.mesh = MeshFactory.get_or_build("workshop_active_tire_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_torus(Transform3D.IDENTITY, 0.095, 0.215, Palette.RUBBER_DARK)
		b.add_cylinder(Transform3D.IDENTITY, 0.105, 0.105, 0.075, Palette.CHROME_WARM, 10)
		b.add_cylinder(Transform3D.IDENTITY, 0.042, 0.042, 0.090, Palette.CARAMEL, 8)
	)
	_work_tire_mesh.material_override = Palette.mat_matte()
	_work_tire_node.add_child(_work_tire_mesh)

	_work_tire_patch_mi = MeshInstance3D.new()
	_work_tire_patch_mi.name = "WorkTirePatch"
	_work_tire_patch_mi.mesh = MeshFactory.get_or_build("workshop_active_patch_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.105, 0.024, 0.105), 0.008, Palette.TENT_BAJA_RED)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.012, 0.0)), Vector3(0.068, 0.008, 0.068), Palette.ACCENT_GOLD)
	)
	_work_tire_patch_mi.material_override = Palette.mat_matte()
	_work_tire_patch_mi.position = Vector3(0.0, 0.064, 0.125)
	_work_tire_patch_mi.visible = false
	_work_tire_node.add_child(_work_tire_patch_mi)

	# Selang udara kompresor oranye lentur (2 segmen dinamis dari tabung kompresor ke tangan mekanik saat Tahap 3)
	var hose_mesh: ArrayMesh = MeshFactory.get_or_build("workshop_air_hose_unit_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D.IDENTITY, 0.022, 0.022, 1.0, Palette.TERRACOTTA, 6)
	)
	_air_hose_seg1 = MeshInstance3D.new()
	_air_hose_seg1.name = "CompressorHoseSeg1"
	_air_hose_seg1.mesh = hose_mesh
	_air_hose_seg1.material_override = Palette.mat_matte()
	_air_hose_seg1.visible = false
	_workshop_root.add_child(_air_hose_seg1)

	_air_hose_seg2 = MeshInstance3D.new()
	_air_hose_seg2.name = "CompressorHoseSeg2"
	_air_hose_seg2.mesh = hose_mesh
	_air_hose_seg2.material_override = Palette.mat_matte()
	_air_hose_seg2.visible = false
	_workshop_root.add_child(_air_hose_seg2)


func _build_outfit_mesh_cache() -> void:
	# Seragam mekanik dibangun lazy saat dipasang agar startup hanya membangun 1 seragam aktif!
	pass


func _ensure_outfit_built(outfit_id: String) -> Dictionary:
	var oid: String = outfit_id if outfit_id in SaveManager.VALID_OUTFITS else "outfit_default"
	if _outfit_meshes.has(oid):
		return _outfit_meshes[oid] as Dictionary

	var pants_c: Color = Palette.DENIM_BLUE
	var shirt_c: Color = Palette.TENT_PECEL_ORANGE
	var apron_c: Color = Palette.CARAMEL
	var pocket_c: Color = Palette.GOLD_CRUST
	var cap_c: Color = Palette.TENT_BLUE
	var visor_c: Color = Palette.ACCENT_GOLD
	var has_headset: bool = false
	var has_crown: bool = false
	var use_gold_wrench: bool = false
	match oid:
		"outfit_denim":
			pants_c = Palette.DARK_BROWN
			shirt_c = Palette.DENIM_BLUE
			apron_c = Palette.DARK_BROWN
			pocket_c = Palette.PINE
			cap_c = Palette.TENT_BAJA_RED
			visor_c = Palette.FLOUR_WHITE
		"outfit_ojol":
			pants_c = Palette.RUBBER_DARK
			shirt_c = Palette.OJOL_GREEN
			apron_c = Palette.RUBBER_DARK
			pocket_c = Palette.BUTTER
			cap_c = Palette.OJOL_GREEN
			visor_c = Palette.BUTTER
		"outfit_racing":
			pants_c = Palette.TENT_BALAP_RED
			shirt_c = Palette.TENT_BALAP_RED
			apron_c = Palette.TENT_BALAP_CREAM
			pocket_c = Palette.ACCENT_GOLD
			cap_c = Palette.TENT_BALAP_RED
			visor_c = Palette.TENT_BALAP_CREAM
			has_headset = true
			use_gold_wrench = true
		"outfit_sultan":
			pants_c = Palette.TENT_SULTAN_DARK
			shirt_c = Palette.TENT_SULTAN_DARK
			apron_c = Palette.FLOUR_WHITE
			pocket_c = Palette.ACCENT_GOLD
			cap_c = Palette.TENT_SULTAN_DARK
			visor_c = Palette.ACCENT_GOLD
			has_crown = true
			use_gold_wrench = true

	var wrench_m: ArrayMesh
	if use_gold_wrench:
		wrench_m = MeshFactory.get_or_build("chibi_wrench_gold", func(b: MeshFactory.MeshBuilder) -> void:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.08)), Vector3(0.036, 0.028, 0.19), 0.008, Palette.ACCENT_GOLD)
			b.add_torus(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.175)), 0.024, 0.052, Palette.ACCENT_GOLD)
		)
	else:
		wrench_m = MeshFactory.get_or_build("chibi_wrench_chrome", func(b: MeshFactory.MeshBuilder) -> void:
			b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.08)), Vector3(0.034, 0.026, 0.18), 0.008, Palette.CHROME_WARM)
			b.add_torus(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.17)), 0.022, 0.050, Palette.CHROME_WARM)
		)

	var body_m: ArrayMesh = MeshFactory.get_or_build("chibi_body_" + oid, func(b: MeshFactory.MeshBuilder) -> void:
		var prof := PackedVector2Array([
			Vector2(0.01, 0.0), Vector2(0.145, 0.01), Vector2(0.16, 0.09),
			Vector2(0.15, 0.18), Vector2(0.135, 0.25), Vector2(0.075, 0.275), Vector2(0.01, 0.28),
		])
		var cols := PackedColorArray([pants_c, pants_c, shirt_c, shirt_c, shirt_c, Palette.SKIN_WARM])
		b.add_lathe(Transform3D.IDENTITY, prof, cols, 12)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, -0.142)), Vector3(0.18, 0.19, 0.05), 0.018, apron_c)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.10, -0.168)), Vector3(0.11, 0.08, 0.02), 0.008, pocket_c)
	)
	var arm_m: ArrayMesh = MeshFactory.get_or_build("chibi_arm_" + oid, func(b: MeshFactory.MeshBuilder) -> void:
		b.add_capsule(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.075, 0.0)), 0.046, 0.15, shirt_c)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.155, 0.0)), Vector3(0.052, 0.052, 0.052), Palette.SKIN_WARM)
	)
	var head_m: ArrayMesh = MeshFactory.get_or_build("chibi_head_" + oid, func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.19, 0.0)), Vector3(0.205, 0.19, 0.196), Palette.SKIN_WARM)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.198, 0.18, 0.0)), Vector3(0.038, 0.042, 0.032), Palette.SKIN_WARM)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.198, 0.18, 0.0)), Vector3(0.038, 0.042, 0.032), Palette.SKIN_WARM)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.115, 0.145, -0.168)), Vector3(0.044, 0.028, 0.022), Palette.CHEEK)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.115, 0.145, -0.168)), Vector3(0.044, 0.028, 0.022), Palette.CHEEK)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.072, 0.172, -0.186)), Vector3(0.030, 0.036, 0.022), Palette.DARK_BROWN)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.072, 0.172, -0.186)), Vector3(0.030, 0.036, 0.022), Palette.DARK_BROWN)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.062, 0.184, -0.203)), Vector3(0.009, 0.010, 0.008), Palette.FLOUR_WHITE)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.082, 0.184, -0.203)), Vector3(0.009, 0.010, 0.008), Palette.FLOUR_WHITE)
		b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, -0.12), Vector3(-0.072, 0.224, -0.184)), Vector3(0.048, 0.014, 0.018), 0.004, Palette.DARK_BROWN)
		b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, 0.12), Vector3(0.072, 0.224, -0.184)), Vector3(0.048, 0.014, 0.018), 0.004, Palette.DARK_BROWN)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.126, -0.188)), Vector3(0.046, 0.014, 0.016), 0.005, Palette.CARAMEL)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.255, 0.03)), Vector3(0.212, 0.14, 0.195), Palette.DARK_BROWN)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.258, -0.165)), Vector3(0.22, 0.036, 0.06), 0.012, Palette.DARK_BROWN)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.295, 0.01)), Vector3(0.214, 0.115, 0.202), cap_c)
		b.add_rounded_slab(Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0.0, 0.285, -0.195)), Vector3(0.23, 0.028, 0.12), 0.01, visor_c)
		if has_headset:
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.225, 0.19, 0.0)), Vector3(0.045, 0.062, 0.055), Palette.RUBBER_DARK)
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.225, 0.19, 0.0)), Vector3(0.045, 0.062, 0.055), Palette.RUBBER_DARK)
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.245, 0.19, 0.0)), Vector3(0.025, 0.038, 0.035), Palette.ACCENT_GOLD)
			b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.245, 0.19, 0.0)), Vector3(0.025, 0.038, 0.035), Palette.ACCENT_GOLD)
		if has_crown:
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.415, 0.0)), 0.105, 0.088, 0.065, Palette.ACCENT_GOLD, 8)
			for cx: float in [-0.065, 0.0, 0.065]:
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(cx, 0.46, -0.05)), Vector3(0.026, 0.026, 0.026), Palette.ACCENT_GOLD)
	)
	var entry: Dictionary = {
		"body": body_m,
		"arm": arm_m,
		"head": head_m,
		"wrench": wrench_m,
	}
	_outfit_meshes[oid] = entry
	return entry


func _apply_outfit(outfit_id: String) -> void:
	var entry: Dictionary = _ensure_outfit_built(outfit_id)
	if entry.is_empty():
		return
	if _char_body_mi != null:
		_char_body_mi.mesh = entry["body"] as ArrayMesh
	if _char_arm_l_mi != null:
		_char_arm_l_mi.mesh = entry["arm"] as ArrayMesh
	if _char_arm_r_mi != null:
		_char_arm_r_mi.mesh = entry["arm"] as ArrayMesh
	if _char_head_mi != null:
		_char_head_mi.mesh = entry["head"] as ArrayMesh
	if _char_wrench_mi != null:
		_char_wrench_mi.mesh = entry["wrench"] as ArrayMesh


func _build_pets() -> void:
	# Hewan peliharaan dibangun lazy saat dipasang agar startup tidak membangun 4 hewan yang belum dibeli!
	pass


func _ensure_pet_built(pet_id: String) -> void:
	match pet_id:
		"pet_cat_oyen":
			if _pet_cat_node != null:
				return
			_pet_cat_node = Node3D.new()
			_pet_cat_node.name = "PetCatOyen"
			_pet_cat_node.position = Vector3(-0.98, 0.068, -0.96)
			_pet_cat_node.rotation_degrees = Vector3(0.0, 155.0, 0.0)
			_pet_cat_node.visible = false
			_workshop_root.add_child(_pet_cat_node)
			var cat_shadow := MeshInstance3D.new()
			cat_shadow.mesh = MeshFactory.get_shadow_disc(14, 0.19, 0.32)
			cat_shadow.material_override = Palette.mat_unshaded_alpha()
			cat_shadow.position = Vector3(0.0, 0.004, 0.0)
			_pet_cat_node.add_child(cat_shadow)
			var cat_mesh := MeshInstance3D.new()
			cat_mesh.mesh = MeshFactory.get_or_build("pet_cat_oyen_mesh", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.11, 0.0)), Vector3(0.16, 0.11, 0.18), Palette.GOLD_CRUST)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.17, -0.14)), Vector3(0.115, 0.105, 0.105), Palette.GOLD_CRUST)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.072, 0.26, -0.13)), Vector3(0.036, 0.048, 0.026), Palette.TERRACOTTA)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.072, 0.26, -0.13)), Vector3(0.036, 0.048, 0.026), Palette.TERRACOTTA)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, -0.235)), Vector3(0.026, 0.022, 0.022), Palette.CHEEK)
				b.add_capsule(Transform3D(Basis(Vector3.FORWARD, 0.8), Vector3(0.12, 0.09, 0.10)), 0.032, 0.22, Palette.CUSTARD)
			)
			cat_mesh.material_override = Palette.mat_soft()
			_pet_cat_node.add_child(cat_mesh)
		"pet_rooster":
			if _pet_rooster_node != null:
				return
			_pet_rooster_node = Node3D.new()
			_pet_rooster_node.name = "PetRooster"
			_pet_rooster_node.position = Vector3(-0.98, 0.068, -0.96)
			_pet_rooster_node.rotation_degrees = Vector3(0.0, 155.0, 0.0)
			_pet_rooster_node.visible = false
			_workshop_root.add_child(_pet_rooster_node)
			var rooster_shadow := MeshInstance3D.new()
			rooster_shadow.mesh = MeshFactory.get_shadow_disc(14, 0.19, 0.32)
			rooster_shadow.material_override = Palette.mat_unshaded_alpha()
			rooster_shadow.position = Vector3(0.0, 0.004, 0.0)
			_pet_rooster_node.add_child(rooster_shadow)
			var rooster_body := MeshInstance3D.new()
			rooster_body.mesh = MeshFactory.get_or_build("pet_rooster_body", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.18, 0.02)), Vector3(0.12, 0.11, 0.16), Palette.FLOUR_WHITE)
				b.add_capsule(Transform3D(Basis(Vector3.RIGHT, -0.6), Vector3(0.0, 0.25, 0.16)), 0.045, 0.18, Palette.CARAMEL)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.045, 0.06, 0.0)), 0.015, 0.015, 0.12, Palette.ACCENT_GOLD, 6)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.045, 0.06, 0.0)), 0.015, 0.015, 0.12, Palette.ACCENT_GOLD, 6)
			)
			rooster_body.material_override = Palette.mat_soft()
			_pet_rooster_node.add_child(rooster_body)
			_pet_rooster_head = Node3D.new()
			_pet_rooster_head.position = Vector3(0.0, 0.25, -0.10)
			_pet_rooster_node.add_child(_pet_rooster_head)
			var rooster_head_mi := MeshInstance3D.new()
			rooster_head_mi.mesh = MeshFactory.get_or_build("pet_rooster_head", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.06, 0.0)), Vector3(0.075, 0.075, 0.075), Palette.FLOUR_WHITE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.14, 0.0)), Vector3(0.03, 0.055, 0.09), 0.01, Palette.TENT_BAJA_RED)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, -0.09)), Vector3(0.035, 0.03, 0.06), 0.008, Palette.ACCENT_GOLD)
			)
			rooster_head_mi.material_override = Palette.mat_soft()
			_pet_rooster_head.add_child(rooster_head_mi)
		"pet_shiba":
			if _pet_shiba_node != null:
				return
			_pet_shiba_node = Node3D.new()
			_pet_shiba_node.name = "PetShiba"
			_pet_shiba_node.position = Vector3(-0.98, 0.068, -0.96)
			_pet_shiba_node.rotation_degrees = Vector3(0.0, 155.0, 0.0)
			_pet_shiba_node.visible = false
			_workshop_root.add_child(_pet_shiba_node)
			var shiba_shadow := MeshInstance3D.new()
			shiba_shadow.mesh = MeshFactory.get_shadow_disc(14, 0.20, 0.32)
			shiba_shadow.material_override = Palette.mat_unshaded_alpha()
			shiba_shadow.position = Vector3(0.0, 0.004, 0.0)
			_pet_shiba_node.add_child(shiba_shadow)
			var shiba_mi := MeshInstance3D.new()
			shiba_mi.mesh = MeshFactory.get_or_build("pet_shiba_body_v4", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.15, 0.02)), Vector3(0.135, 0.14, 0.155), Palette.SHIBA_TAN)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.13, -0.07)), Vector3(0.095, 0.105, 0.085), Palette.FLOUR_WHITE)
				b.add_capsule(Transform3D(Basis.IDENTITY, Vector3(-0.06, 0.07, -0.10)), 0.034, 0.12, Palette.FLOUR_WHITE)
				b.add_capsule(Transform3D(Basis.IDENTITY, Vector3(0.06, 0.07, -0.10)), 0.034, 0.12, Palette.FLOUR_WHITE)
				b.add_torus(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.24, -0.04)), 0.022, 0.092, Palette.TENT_BAJA_RED)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.22, -0.13)), Vector3(0.028, 0.028, 0.028), Palette.ACCENT_GOLD)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.32, -0.08)), Vector3(0.125, 0.115, 0.115), Palette.SHIBA_TAN)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.295, -0.17)), Vector3(0.065, 0.05, 0.055), Palette.FLOUR_WHITE)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.31, -0.22)), Vector3(0.022, 0.018, 0.018), Palette.DARK_BROWN)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.052, 0.335, -0.18)), Vector3(0.018, 0.022, 0.016), Palette.DARK_BROWN)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.052, 0.335, -0.18)), Vector3(0.018, 0.022, 0.016), Palette.DARK_BROWN)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.425, -0.07)), Vector3(0.036, 0.055, 0.028), Palette.SHIBA_TAN)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.08, 0.425, -0.07)), Vector3(0.036, 0.055, 0.028), Palette.SHIBA_TAN)
			)
			shiba_mi.material_override = Palette.mat_soft()
			_pet_shiba_node.add_child(shiba_mi)
			_pet_shiba_tail = Node3D.new()
			_pet_shiba_tail.position = Vector3(0.0, 0.18, 0.14)
			_pet_shiba_node.add_child(_pet_shiba_tail)
			var shiba_tail_mi := MeshInstance3D.new()
			shiba_tail_mi.mesh = MeshFactory.get_or_build("pet_shiba_tail_v4", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_capsule(Transform3D(Basis(Vector3.RIGHT, -0.65), Vector3(0.0, 0.07, 0.05)), 0.034, 0.14, Palette.SHIBA_TAN)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.13, 0.08)), Vector3(0.038, 0.038, 0.038), Palette.FLOUR_WHITE)
			)
			shiba_tail_mi.material_override = Palette.mat_soft()
			_pet_shiba_tail.add_child(shiba_tail_mi)
		"pet_parrot":
			if _pet_parrot_node != null:
				return
			_pet_parrot_node = Node3D.new()
			_pet_parrot_node.name = "PetParrot"
			_pet_parrot_node.position = Vector3(-0.98, 0.068, -0.96)
			_pet_parrot_node.rotation_degrees = Vector3(0.0, 155.0, 0.0)
			_pet_parrot_node.visible = false
			_workshop_root.add_child(_pet_parrot_node)
			var par_shadow := MeshInstance3D.new()
			par_shadow.mesh = MeshFactory.get_shadow_disc(14, 0.18, 0.32)
			par_shadow.material_override = Palette.mat_unshaded_alpha()
			par_shadow.position = Vector3(0.0, 0.004, 0.0)
			_pet_parrot_node.add_child(par_shadow)
			var perch_mi := MeshInstance3D.new()
			perch_mi.mesh = MeshFactory.get_or_build("pet_parrot_perch_v4", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.0)), 0.13, 0.14, 0.04, Palette.CARAMEL, 10)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.18, 0.0)), 0.022, 0.026, 0.30, Palette.DARK_BROWN, 8)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.0, 0.33, 0.0)), 0.020, 0.020, 0.28, Palette.PINE, 8)
			)
			perch_mi.material_override = Palette.mat_matte()
			_pet_parrot_node.add_child(perch_mi)
			_pet_parrot_body = Node3D.new()
			_pet_parrot_body.position = Vector3(0.0, 0.35, 0.0)
			_pet_parrot_node.add_child(_pet_parrot_body)
			var par_body_mi := MeshInstance3D.new()
			par_body_mi.mesh = MeshFactory.get_or_build("pet_parrot_body_v4", func(b: MeshFactory.MeshBuilder) -> void:
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.11, 0.0)), Vector3(0.088, 0.12, 0.095), Palette.PARROT_TEAL)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.095, -0.055)), Vector3(0.062, 0.085, 0.055), Palette.BUTTER)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.11, 0.02)), Vector3(0.032, 0.09, 0.07), Palette.TENT_RETRO_CORAL)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.08, 0.11, 0.02)), Vector3(0.032, 0.09, 0.07), Palette.TENT_RETRO_CORAL)
				b.add_capsule(Transform3D(Basis(Vector3.RIGHT, 0.55), Vector3(0.0, -0.02, 0.10)), 0.026, 0.18, Palette.TENT_BLUE)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.24, -0.02)), Vector3(0.078, 0.078, 0.082), Palette.PARROT_TEAL)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.32, 0.0)), Vector3(0.028, 0.048, 0.08), 0.01, Palette.TENT_BAJA_RED)
				b.add_rounded_slab(Transform3D(Basis(Vector3.RIGHT, 0.35), Vector3(0.0, 0.225, -0.105)), Vector3(0.038, 0.045, 0.06), 0.01, Palette.ACCENT_GOLD)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.048, 0.255, -0.08)), Vector3(0.016, 0.018, 0.014), Palette.DARK_BROWN)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.048, 0.255, -0.08)), Vector3(0.016, 0.018, 0.014), Palette.DARK_BROWN)
			)
			par_body_mi.material_override = Palette.mat_soft()
			_pet_parrot_body.add_child(par_body_mi)


func _build_particles() -> void:
	var smoke_mat := Palette.mat_matte()
	var puff_mesh := SphereMesh.new()
	puff_mesh.radius = 0.11
	puff_mesh.height = 0.22
	puff_mesh.radial_segments = 8
	puff_mesh.rings = 4
	puff_mesh.material = smoke_mat

	_smoke_particles = CPUParticles3D.new()
	_smoke_particles.name = "TireExplosionParticles"
	_smoke_particles.emitting = false
	_smoke_particles.one_shot = true
	_smoke_particles.explosiveness = 0.92
	_smoke_particles.amount = 14
	_smoke_particles.lifetime = 0.55
	_smoke_particles.mesh = puff_mesh
	_smoke_particles.direction = Vector3(0.0, 1.0, 0.0)
	_smoke_particles.spread = 65.0
	_smoke_particles.initial_velocity_min = 1.6
	_smoke_particles.initial_velocity_max = 3.2
	_smoke_particles.gravity = Vector3(0.0, -2.5, 0.0)
	_smoke_particles.scale_amount_min = 0.5
	_smoke_particles.scale_amount_max = 1.2
	_smoke_particles.color = Palette.FLOUR_WHITE
	_smoke_particles.position = SLOT_POSITIONS[0] + Vector3(0.0, 0.35, 0.0)
	add_child(_smoke_particles)

	var spark_mesh := BoxMesh.new()
	spark_mesh.size = Vector3(0.06, 0.06, 0.06)
	spark_mesh.material = Palette.mat_lamp()

	_spark_particles = CPUParticles3D.new()
	_spark_particles.name = "RepairSparkParticles"
	_spark_particles.emitting = false
	_spark_particles.one_shot = true
	_spark_particles.explosiveness = 0.9
	_spark_particles.amount = 12
	_spark_particles.lifetime = 0.45
	_spark_particles.mesh = spark_mesh
	_spark_particles.direction = Vector3(0.0, 1.0, 0.0)
	_spark_particles.spread = 70.0
	_spark_particles.initial_velocity_min = 1.8
	_spark_particles.initial_velocity_max = 3.4
	_spark_particles.gravity = Vector3(0.0, -5.0, 0.0)
	_spark_particles.color = Palette.ACCENT_GOLD
	_spark_particles.position = SLOT_POSITIONS[0] + Vector3(0.0, 0.45, 0.0)
	add_child(_spark_particles)

	var air_mesh := SphereMesh.new()
	air_mesh.radius = 0.055
	air_mesh.height = 0.11
	air_mesh.radial_segments = 6
	air_mesh.rings = 4
	air_mesh.material = smoke_mat

	_air_puff_particles = CPUParticles3D.new()
	_air_puff_particles.name = "AirPuffParticles"
	_air_puff_particles.emitting = false
	_air_puff_particles.one_shot = true
	_air_puff_particles.explosiveness = 0.9
	_air_puff_particles.amount = 6
	_air_puff_particles.lifetime = 0.28
	_air_puff_particles.mesh = air_mesh
	_air_puff_particles.direction = Vector3(0.0, 1.0, 0.0)
	_air_puff_particles.spread = 55.0
	_air_puff_particles.initial_velocity_min = 0.8
	_air_puff_particles.initial_velocity_max = 1.6
	_air_puff_particles.gravity = Vector3(0.0, 0.3, 0.0)
	_air_puff_particles.scale_amount_min = 0.4
	_air_puff_particles.scale_amount_max = 0.9
	_air_puff_particles.color = Palette.FLOUR_WHITE
	_air_puff_particles.position = SLOT_POSITIONS[0] + Vector3(0.0, 0.35, 0.0)
	add_child(_air_puff_particles)


func _build_vehicle_pool() -> void:
	for i: int in POOL_SIZE:
		var v := Vehicle3D.new()
		v.name = "PooledVehicle_%d" % i
		add_child(v)
		vehicle_pool.append(v)


func get_river_ship_spawn_pos() -> Vector3:
	return _workshop_root.to_global(SpecialVehicle3D.RIVER_SHIP_SPAWN_LOCAL) if _workshop_root != null else Vector3(4.5, -0.14, -4.5)


func get_river_ship_rest_pos() -> Vector3:
	return _workshop_root.to_global(SpecialVehicle3D.RIVER_SHIP_REST_LOCAL) if _workshop_root != null else Vector3(6.6, -0.14, 6.6)


func get_river_ship_exit_pos() -> Vector3:
	return _workshop_root.to_global(SpecialVehicle3D.RIVER_SHIP_EXIT_LOCAL) if _workshop_root != null else Vector3(-2.5, -0.14, 6.5)


func acquire_vehicle(cfg: Dictionary) -> Vehicle3D:
	var vid: String = str(cfg.get("id", "V02"))
	for v: Vehicle3D in vehicle_pool:
		if not v.is_active_in_queue and not v.is_departing:
			if vid == "V12":
				var river_dir := _workshop_root.global_basis.x.normalized() if _workshop_root != null else Vector3(-1.0, 0.0, 1.0).normalized()
				v.activate_from_pool(cfg, get_river_ship_spawn_pos(), Vector3(river_dir.z, 0.0, -river_dir.x))
				v.rotation_degrees = Vector3(0.0, WORKSHOP_ROT_Y_DEG, 0.0)
			else:
				v.activate_from_pool(cfg, SPAWN_ENTRY_POS, get_lane_forward_dir())
			return v
	return null


func _build_material_keep_and_warmup() -> void:
	_material_keep = Node3D.new()
	_material_keep.name = "MaterialKeep"
	_material_keep.position = Vector3(0.0, -50.0, 0.0)
	add_child(_material_keep)

	_warmup_holder = Node3D.new()
	_warmup_holder.name = "ShaderWarmupHolder"
	_warmup_holder.position = Vector3(2.35, 0.48, 2.35)
	add_child(_warmup_holder)

	var mats: Array[Material] = Palette.get_all_shared_materials()
	var tiny_box := BoxMesh.new()
	tiny_box.size = Vector3(0.01, 0.01, 0.01)
	for i: int in mats.size():
		var m_keep := MeshInstance3D.new()
		m_keep.name = "KeepMat_%d" % i
		m_keep.mesh = tiny_box
		m_keep.material_override = mats[i]
		_material_keep.add_child(m_keep)

		var m_warm := MeshInstance3D.new()
		m_warm.name = "WarmMat_%d" % i
		m_warm.mesh = tiny_box
		m_warm.material_override = mats[i]
		_warmup_holder.add_child(m_warm)


func finish_shader_warmup() -> void:
	if _warmup_holder != null:
		_warmup_holder.visible = false


func _on_cosmetic_changed(_category: String, _item_id: String) -> void:
	apply_all_cosmetics()


func apply_all_cosmetics() -> void:
	if GameManager == null:
		apply_cosmetics("tent_default", "pet_none")
		return
	apply_cosmetics(
		GameManager.get_equipped_cosmetic("tent"),
		GameManager.get_equipped_cosmetic("pet"),
		GameManager.get_equipped_cosmetic("sign"),
		GameManager.get_equipped_cosmetic("outfit"),
		GameManager.get_equipped_cosmetic("decor"),
		GameManager.get_equipped_cosmetic("lamp")
	)


func apply_cosmetics(
	tent_id: String,
	pet_id: String,
	sign_id: String = "sign_wood",
	outfit_id: String = "outfit_default",
	decor_id: String = "decor_none",
	lamp_id: String = "lamp_default"
) -> void:
	# 1. Atap / Kanopi (lazy build hanya saat dipakai)
	var active_tent: String = tent_id if tent_id in SaveManager.VALID_TENTS else "tent_default"
	_ensure_tent_built(active_tent)
	for k: String in _tent_meshes.keys():
		(_tent_meshes[k] as Node3D).visible = (k == active_tent)

	# 2. Penanda Ban Bekas "TAMBAL BAN"
	var active_sign: String = sign_id if sign_id in SaveManager.VALID_SIGNS else "sign_wood"
	_ensure_sign_built(active_sign)
	for sk: String in _sign_nodes.keys():
		(_sign_nodes[sk] as Node3D).visible = (sk == active_sign)
	var paint_col: Color = Color("F7F4EC")
	match active_sign:
		"sign_retro":
			paint_col = Palette.FLOUR_WHITE
		"sign_neon":
			paint_col = Color("FFE69A")
		"sign_sultan":
			paint_col = Palette.ACCENT_GOLD
	_update_tire_sign_paint(paint_col)

	# 3. Seragam & Topi Mekanik
	_apply_outfit(outfit_id)

	# 4. Hewan Peliharaan
	if pet_id != "pet_none":
		_ensure_pet_built(pet_id)
	if _pet_cat_node != null:
		_pet_cat_node.visible = (pet_id == "pet_cat_oyen")
	if _pet_rooster_node != null:
		_pet_rooster_node.visible = (pet_id == "pet_rooster")
	if _pet_shiba_node != null:
		_pet_shiba_node.visible = (pet_id == "pet_shiba")
	if _pet_parrot_node != null:
		_pet_parrot_node.visible = (pet_id == "pet_parrot")

	# 5. Hiasan Bengkel & Trotoar
	_ensure_decor_built(decor_id)
	for dk: String in _decor_nodes.keys():
		(_decor_nodes[dk] as Node3D).visible = (dk == decor_id)

	# 6. Lampu & Suasana Malam
	_ensure_lamp_built(lamp_id)
	for lk: String in _lamp_nodes.keys():
		(_lamp_nodes[lk] as Node3D).visible = (lk == lamp_id)
	if _lamp != null:
		match lamp_id:
			"lamp_string":
				_lamp.light_energy = 0.65
			"lamp_lantern":
				_lamp.light_energy = 0.68
			"lamp_spot":
				_lamp.light_energy = 0.74
			_:
				_lamp.light_energy = 0.55


func get_lane_forward_dir() -> Vector3:
	return (SLOT_POSITIONS[0] - SLOT_POSITIONS[2]).normalized()


func set_mechanic_working(working: bool) -> void:
	_mechanic_working = working
	if not working:
		set_mechanic_stage(MechanicStage.IDLE)
	elif _mechanic_stage == MechanicStage.IDLE:
		set_mechanic_stage(MechanicStage.BOLTS)


func get_mechanic_stage() -> int:
	return _mechanic_stage


func set_mechanic_stage(stage: int, _vehicle_id: String = "") -> void:
	var clamped: int = clampi(stage, MechanicStage.IDLE, MechanicStage.PUMP)
	var prev: int = _mechanic_stage
	_mechanic_stage = clamped
	_mechanic_working = (clamped != MechanicStage.IDLE)
	if clamped != MechanicStage.PUMP:
		_is_pumping_active = false
	if clamped == MechanicStage.PATCH:
		_patch_applied_visual = false
	elif clamped == MechanicStage.PUMP:
		_patch_applied_visual = true
		_pump_psi_norm = 0.0
	elif clamped == MechanicStage.IDLE:
		_patch_applied_visual = false
		_pump_psi_norm = 0.0
	if clamped != prev and clamped != MechanicStage.IDLE:
		_squash_amp = maxf(_squash_amp, 0.14)


func reset_mechanic_to_idle() -> void:
	_mechanic_stage = MechanicStage.IDLE
	_mechanic_working = false
	_bolt_punch_t = 0.0
	_patch_slam_t = 0.0
	_pump_stroke_t = 0.0
	_mistake_flinch_t = 0.0
	_celebrate_t = 0.0
	_squash_amp = 0.0
	_pump_psi_norm = 0.0
	_is_pumping_active = false
	_patch_applied_visual = false
	if _char_root != null:
		_char_root.position = MECH_POS_IDLE
		_char_root.rotation_degrees = Vector3(0.0, MECH_YAW_IDLE_DEG, 0.0)
		_char_root.scale = Vector3.ONE
	if _work_tire_node != null:
		_work_tire_node.visible = false
	if _air_hose_seg1 != null:
		_air_hose_seg1.visible = false
	if _air_hose_seg2 != null:
		_air_hose_seg2.visible = false
	if _char_carried_tire_mi != null:
		_char_carried_tire_mi.visible = false


func trigger_mechanic_bolt_turn() -> void:
	_bolt_punch_t = 0.24
	_squash_amp = maxf(_squash_amp, 0.22)
	if _spark_particles != null and not (GameManager != null and GameManager.is_reduced_motion()):
		var scale_mul: float = GameManager.get_particle_scale_multiplier() if GameManager != null else 1.0
		_spark_particles.global_position = SLOT_POSITIONS[0] + Vector3(0.0, 0.30, 0.0)
		_spark_particles.amount = maxi(3, int(round(5.0 * scale_mul)))
		_spark_particles.restart()
		_spark_particles.emitting = true


func trigger_mechanic_patch_slam(is_perfect: bool) -> void:
	_patch_slam_t = 0.34
	_patch_applied_visual = true
	_squash_amp = maxf(_squash_amp, 0.28 if is_perfect else 0.20)
	if _spark_particles != null and _work_tire_node != null and _workshop_root != null:
		var scale_mul: float = GameManager.get_particle_scale_multiplier() if GameManager != null else 1.0
		_spark_particles.global_position = _workshop_root.to_global(WORK_TIRE_POS_PATCH + Vector3(0.0, 0.16, 0.0))
		_spark_particles.amount = maxi(3, int(round((11.0 if is_perfect else 6.0) * scale_mul)))
		_spark_particles.restart()
		_spark_particles.emitting = true


func update_mechanic_pump(psi_norm: float, is_pumping: bool) -> void:
	_pump_psi_norm = clampf(psi_norm, 0.0, 1.0)
	_is_pumping_active = is_pumping


func trigger_mechanic_pump_stroke() -> void:
	_pump_stroke_t = 0.20
	_squash_amp = maxf(_squash_amp, 0.16)
	if _air_puff_particles != null and _workshop_root != null and not (GameManager != null and GameManager.is_reduced_motion()):
		var scale_mul: float = GameManager.get_particle_scale_multiplier() if GameManager != null else 1.0
		_air_puff_particles.global_position = _workshop_root.to_global(WORK_TIRE_POS_PUMP + Vector3(0.0, 0.12, 0.0))
		_air_puff_particles.amount = maxi(2, int(round(5.0 * scale_mul)))
		_air_puff_particles.restart()
		_air_puff_particles.emitting = true


func trigger_mechanic_mistake() -> void:
	_mistake_flinch_t = 0.36
	_squash_amp = maxf(_squash_amp, 0.20)


func trigger_mechanic_celebrate() -> void:
	_celebrate_t = 0.56
	_squash_amp = maxf(_squash_amp, 0.26)
	if _spark_particles != null:
		var scale_mul: float = GameManager.get_particle_scale_multiplier() if GameManager != null else 1.0
		_spark_particles.global_position = _char_root.global_position + Vector3(0.0, 0.72, 0.0) if (_char_root != null and _char_root.is_inside_tree()) else (SLOT_POSITIONS[0] + Vector3(0.0, 0.45, 0.0))
		_spark_particles.amount = maxi(3, int(round(12.0 * scale_mul)))
		_spark_particles.restart()
		_spark_particles.emitting = true


func trigger_tire_explosion_fx() -> void:
	_mistake_flinch_t = 0.62
	_pump_psi_norm = 0.0
	_is_pumping_active = false
	_squash_amp = maxf(_squash_amp, 0.30)
	if _smoke_particles != null:
		var scale_mul: float = GameManager.get_particle_scale_multiplier() if GameManager != null else 1.0
		if _mechanic_stage == MechanicStage.PUMP and _workshop_root != null and _workshop_root.is_inside_tree():
			_smoke_particles.global_position = _workshop_root.to_global(WORK_TIRE_POS_PUMP + Vector3(0.0, 0.16, 0.0))
		else:
			_smoke_particles.global_position = SLOT_POSITIONS[0] + Vector3(0.0, 0.35, 0.0)
		_smoke_particles.amount = maxi(4, int(round(14.0 * scale_mul)))
		_smoke_particles.restart()
		_smoke_particles.emitting = true
	if camera_rig != null:
		camera_rig.trigger_micro_shake(0.75)


func _get_station_target_pos() -> Vector3:
	match _mechanic_stage:
		MechanicStage.BOLTS:
			return MECH_POS_STAGE1
		MechanicStage.PATCH:
			return MECH_POS_STAGE2
		MechanicStage.PUMP:
			return MECH_POS_STAGE3
		_:
			return MECH_POS_IDLE


func _get_station_target_yaw_rad() -> float:
	match _mechanic_stage:
		MechanicStage.BOLTS:
			return deg_to_rad(MECH_YAW_STAGE1_DEG)
		MechanicStage.PATCH:
			return deg_to_rad(MECH_YAW_STAGE2_DEG)
		MechanicStage.PUMP:
			return deg_to_rad(MECH_YAW_STAGE3_DEG)
		_:
			return deg_to_rad(MECH_YAW_IDLE_DEG)


static func _place_hose_segment(seg: MeshInstance3D, p_a: Vector3, p_b: Vector3) -> void:
	var diff: Vector3 = p_b - p_a
	var length: float = diff.length()
	if length < 0.01:
		seg.visible = false
		return
	seg.visible = true
	var y_axis: Vector3 = diff / length
	var ref_v: Vector3 = Vector3.RIGHT if absf(y_axis.dot(Vector3.RIGHT)) < 0.9 else Vector3.FORWARD
	var z_axis: Vector3 = ref_v.cross(y_axis).normalized()
	var x_axis: Vector3 = y_axis.cross(z_axis).normalized()
	seg.transform = Transform3D(Basis(x_axis, y_axis * length, z_axis), (p_a + p_b) * 0.5)


func _update_mechanic_animation(delta: float, reduced_motion: bool) -> void:
	if _char_root == null or _char_body == null:
		return

	_bolt_punch_t = maxf(0.0, _bolt_punch_t - delta)
	_patch_slam_t = maxf(0.0, _patch_slam_t - delta)
	_pump_stroke_t = maxf(0.0, _pump_stroke_t - delta)
	_mistake_flinch_t = maxf(0.0, _mistake_flinch_t - delta)
	_celebrate_t = maxf(0.0, _celebrate_t - delta)
	_squash_amp = maxf(0.0, _squash_amp - delta * 1.45)

	var target_pos: Vector3 = _get_station_target_pos()
	var target_yaw: float = _get_station_target_yaw_rad()

	if reduced_motion:
		_char_root.position = target_pos
		_char_root.rotation = Vector3(0.0, target_yaw, 0.0)
		_char_root.scale = Vector3.ONE
		_char_body.position = Vector3(0.0, 0.25, 0.0)
		_char_body.rotation = Vector3.ZERO
		_char_head.rotation = Vector3.ZERO
		_char_leg_l.rotation = Vector3.ZERO
		_char_leg_r.rotation = Vector3.ZERO
		var rm_arm_x: float = 0.0 if _mechanic_stage == MechanicStage.IDLE else 1.05
		_char_arm_l.rotation = Vector3(rm_arm_x * 0.75, 0.0, 0.0)
		_char_arm_r.rotation = Vector3(rm_arm_x, 0.0, 0.0)
		_sync_mechanic_props(false)
		return

	# 1. Lokomosi antar stasiun (berlari lincah dengan ayunan kaki & arah hadap)
	var to_target: Vector3 = target_pos - _char_root.position
	var horiz_dist: float = Vector2(to_target.x, to_target.z).length()
	var is_moving: bool = horiz_dist > 0.045
	if is_moving:
		var step_dist: float = minf(horiz_dist, 3.8 * delta)
		var dir_xz := Vector2(to_target.x, to_target.z) / maxf(0.0001, horiz_dist)
		_char_root.position.x += dir_xz.x * step_dist
		_char_root.position.z += dir_xz.y * step_dist
		_char_root.position.y = lerpf(_char_root.position.y, target_pos.y, minf(1.0, delta * 14.0))
		var move_yaw: float = atan2(-dir_xz.x, -dir_xz.y)
		_char_root.rotation.y = lerp_angle(_char_root.rotation.y, move_yaw, minf(1.0, delta * 16.0))
		_run_t += delta * 19.0
	else:
		_char_root.position = _char_root.position.lerp(target_pos, minf(1.0, delta * 16.0))
		_char_root.rotation.y = lerp_angle(_char_root.rotation.y, target_yaw, minf(1.0, delta * 13.0))

	# 2. Target pose tulang per state (satu pemilik tunggal agar tidak saling tabrak!)
	var breath: float = sin(_anim_t * 1.9)
	var body_y: float = 0.25 + breath * 0.012
	var body_rot := Vector3.ZERO
	var head_rot := Vector3(breath * 0.03, 0.0, 0.0)
	var arm_l_rot := Vector3(breath * 0.06, 0.0, 0.0)
	var arm_r_rot := Vector3(-breath * 0.06, 0.0, 0.0)
	var leg_l_rot := Vector3.ZERO
	var leg_r_rot := Vector3.ZERO

	if is_moving:
		# Lari kecil ceria menuju stasiun berikutnya
		var stride: float = sin(_run_t)
		body_y = 0.25 + absf(stride) * 0.055
		body_rot = Vector3(-0.18, 0.0, stride * 0.07)
		head_rot = Vector3(0.06, 0.0, -stride * 0.05)
		leg_l_rot = Vector3(stride * 0.85, 0.0, 0.0)
		leg_r_rot = Vector3(-stride * 0.85, 0.0, 0.0)
		if _mechanic_stage == MechanicStage.PATCH:
			# Menggendong ban mini dengan kedua tangan ke atas alas kerja
			arm_l_rot = Vector3(1.18, 0.0, 0.22)
			arm_r_rot = Vector3(1.18, 0.0, -0.22)
		else:
			arm_l_rot = Vector3(-stride * 0.72, 0.0, 0.0)
			arm_r_rot = Vector3(stride * 0.72, 0.0, 0.0)
	else:
		match _mechanic_stage:
			MechanicStage.IDLE:
				# Siaga ramah di trotoar depan sambil menoleh kiri-kanan menanti pelanggan
				head_rot = Vector3(breath * 0.03, sin(_anim_t * 1.05) * 0.30, 0.0)
				arm_l_rot = Vector3(0.08 + breath * 0.05, 0.0, 0.05)
				arm_r_rot = Vector3(0.18 - breath * 0.05, 0.0, -0.05)

			MechanicStage.BOLTS:
				# Tahap 1: Membungkuk di sisi roda Slot 1 memutar kunci pas pada tiap baut
				var w_osc: float = sin(_anim_t * 9.5)
				var punch: float = _bolt_punch_t / 0.24
				body_y = 0.205 + absf(w_osc) * 0.012 - punch * 0.025
				body_rot = Vector3(-0.30 - punch * 0.14, punch * 0.24, -punch * 0.08)
				head_rot = Vector3(-0.16, -0.10 + punch * 0.12, 0.0)
				leg_l_rot = Vector3(0.24, 0.0, 0.06)
				leg_r_rot = Vector3(-0.22, 0.0, -0.06)
				arm_l_rot = Vector3(0.82, 0.0, 0.14)
				arm_r_rot = Vector3(1.30 + w_osc * 0.24 + punch * 0.65, 0.0, -0.14 - punch * 0.48)

			MechanicStage.PATCH:
				# Tahap 2: Berlutut condong di samping ban kerja mengetuk/menggosok & menekan karet tambal dengan palu karet
				var tap_osc: float = sin(_anim_t * 11.0)
				var slam: float = _patch_slam_t / 0.34
				body_y = 0.195 + absf(tap_osc) * 0.014 - slam * 0.035
				body_rot = Vector3(-0.36 - slam * 0.18, sin(_anim_t * 4.5) * 0.08, 0.0)
				head_rot = Vector3(-0.18, sin(_anim_t * 4.5) * 0.16, 0.0)
				leg_l_rot = Vector3(0.28, 0.0, 0.08)
				leg_r_rot = Vector3(-0.26, 0.0, -0.08)
				arm_l_rot = Vector3(1.02, 0.0, 0.18)
				var mallet_swing: float = 1.48 + tap_osc * 0.44
				if slam > 0.0:
					mallet_swing = lerpf(0.95, 2.15, clampf((slam - 0.55) / 0.45, 0.0, 1.0)) if slam > 0.55 else 0.92
				arm_r_rot = Vector3(mallet_swing, 0.0, -0.10)

			MechanicStage.PUMP:
				# Tahap 3: Berdiri di depan kompresor oranye mengarahkan nozzle & memompa angin berirama
				var pump_active: bool = _is_pumping_active or _pump_stroke_t > 0.0
				var p_osc: float = sin(_anim_t * 23.0) if pump_active else sin(_anim_t * 3.2) * 0.25
				var p_amp: float = 1.0 if pump_active else 0.22
				body_y = 0.220 + p_osc * 0.032 * p_amp
				body_rot = Vector3(-0.22 - p_osc * 0.11 * p_amp, 0.0, p_osc * 0.05 * p_amp)
				head_rot = Vector3(-0.10 + p_osc * 0.08 * p_amp, sin(_anim_t * 2.2) * 0.14, 0.0)
				leg_l_rot = Vector3(0.16, 0.0, 0.05)
				leg_r_rot = Vector3(-0.14, 0.0, -0.05)
				arm_l_rot = Vector3(0.96 + p_osc * 0.26 * p_amp, 0.0, 0.14)
				arm_r_rot = Vector3(1.18 + p_osc * 0.34 * p_amp, 0.0, -0.10)

	# 3. Overlay ekspresi aksi singkat (kesalahan/ledakan atau selebrasi selesai!)
	if _mistake_flinch_t > 0.0:
		var flinch: float = clampf(_mistake_flinch_t / 0.36, 0.0, 1.0)
		body_y += 0.03 * flinch
		body_rot.x += 0.42 * flinch
		head_rot.y = sin(_anim_t * 42.0) * 0.48 * flinch
		arm_l_rot = Vector3(2.05 * flinch, 0.0, 0.38 * flinch)
		arm_r_rot = Vector3(2.05 * flinch, 0.0, -0.38 * flinch)
	elif _celebrate_t > 0.0:
		var c_norm: float = 1.0 - clampf(_celebrate_t / 0.56, 0.0, 1.0)
		var jump_arc: float = sin(c_norm * PI)
		var wave: float = sin(_anim_t * 24.0) * 0.26
		body_y = 0.25 + jump_arc * 0.16
		body_rot = Vector3(0.08 * jump_arc, 0.0, wave * 0.22)
		head_rot = Vector3(0.12 * jump_arc, 0.0, -wave * 0.25)
		arm_l_rot = Vector3(2.85, 0.0, 0.48 + wave)
		arm_r_rot = Vector3(2.85, 0.0, -0.48 + wave)
		if not is_moving:
			leg_l_rot = Vector3(-0.28 * jump_arc, 0.0, 0.10 * jump_arc)
			leg_r_rot = Vector3(-0.28 * jump_arc, 0.0, -0.10 * jump_arc)

	# Terapkan interpolasi mulus ke setiap tulang chibi
	var k: float = minf(1.0, delta * 22.0)
	_char_body.position.y = lerpf(_char_body.position.y, body_y, k)
	_char_body.rotation = _char_body.rotation.lerp(body_rot, k)
	_char_head.rotation = _char_head.rotation.lerp(head_rot, k)
	_char_arm_l.rotation = _char_arm_l.rotation.lerp(arm_l_rot, k)
	_char_arm_r.rotation = _char_arm_r.rotation.lerp(arm_r_rot, k)
	_char_leg_l.rotation = _char_leg_l.rotation.lerp(leg_l_rot, k)
	_char_leg_r.rotation = _char_leg_r.rotation.lerp(leg_r_rot, k)

	# Squash & stretch elastis terkendali (selalu kembali tepat ke Vector3.ONE)
	if _squash_amp > 0.002:
		var sq_w: float = 1.0 + _squash_amp * 0.65
		var sq_h: float = 1.0 - _squash_amp * 0.55
		_char_root.scale = Vector3(sq_w, sq_h, sq_w)
	else:
		_char_root.scale = Vector3.ONE

	_sync_mechanic_props(is_moving)


func _sync_mechanic_props(is_moving: bool) -> void:
	var carrying_tire: bool = is_moving and _mechanic_stage == MechanicStage.PATCH
	var show_wrench: bool = (not carrying_tire) and (_mechanic_stage == MechanicStage.IDLE or _mechanic_stage == MechanicStage.BOLTS)
	var show_mallet: bool = (not carrying_tire) and (_mechanic_stage == MechanicStage.PATCH)
	var show_nozzle: bool = (not is_moving) and (_mechanic_stage == MechanicStage.PUMP)

	if _char_wrench_mi != null:
		_char_wrench_mi.visible = show_wrench
	if _char_mallet_mi != null:
		_char_mallet_mi.visible = show_mallet
	if _char_nozzle_mi != null:
		_char_nozzle_mi.visible = show_nozzle
	if _char_carried_tire_mi != null:
		_char_carried_tire_mi.visible = carrying_tire

	# Ban kerja 3D di atas alas karet bengkel
	if _work_tire_node != null:
		var show_work_tire: bool = (_mechanic_stage == MechanicStage.PATCH and not carrying_tire) or (_mechanic_stage == MechanicStage.PUMP)
		_work_tire_node.visible = show_work_tire
		if show_work_tire:
			var target_wt_pos: Vector3 = WORK_TIRE_POS_PUMP if _mechanic_stage == MechanicStage.PUMP else WORK_TIRE_POS_PATCH
			_work_tire_node.position = _work_tire_node.position.lerp(target_wt_pos, 0.28)
			if _work_tire_patch_mi != null:
				_work_tire_patch_mi.visible = _patch_applied_visual or (_mechanic_stage == MechanicStage.PUMP)
			if _work_tire_mesh != null:
				if _mechanic_stage == MechanicStage.PATCH:
					var slam_sq: float = clampf(_patch_slam_t / 0.34, 0.0, 1.0)
					_work_tire_mesh.scale = Vector3(1.12 + slam_sq * 0.12, 0.68 - slam_sq * 0.16, 1.12 + slam_sq * 0.12)
				else:
					# Mengembang secara visual mengikuti PSI pompa + denyut hembusan angin!
					var inflate_t: float = clampf(_pump_psi_norm / 0.72, 0.0, 1.15)
					var pulse: float = clampf(_pump_stroke_t / 0.20, 0.0, 1.0) * 0.10
					var sx: float = lerpf(1.18, 1.02, minf(1.0, inflate_t)) + pulse
					var sy: float = lerpf(0.48, 1.16, minf(1.0, inflate_t)) + pulse * 1.1
					_work_tire_mesh.scale = Vector3(sx, sy, sx)

	# Selang udara kompresor oranye melengkung dinamis ke nozzle di tangan mekanik
	if _air_hose_seg1 != null and _air_hose_seg2 != null:
		if show_nozzle and _char_nozzle_mi != null and _char_nozzle_mi.is_inside_tree() and _workshop_root != null:
			var p_start: Vector3 = COMPRESSOR_HOSE_ANCHOR
			var p_end: Vector3 = _workshop_root.to_local(_char_nozzle_mi.global_position)
			var sag_vibe: float = sin(_anim_t * 28.0) * 0.018 if (_is_pumping_active or _pump_stroke_t > 0.0) else 0.0
			var p_mid: Vector3 = (p_start + p_end) * 0.5 + Vector3(0.0, -0.11 + sag_vibe, 0.04)
			_place_hose_segment(_air_hose_seg1, p_start, p_mid)
			_place_hose_segment(_air_hose_seg2, p_mid, p_end)
		else:
			_air_hose_seg1.visible = false
			_air_hose_seg2.visible = false


func _process(delta: float) -> void:
	var reduced_motion: bool = _reduced_motion_cached
	if not reduced_motion:
		_anim_t += delta

	_update_mechanic_animation(delta, reduced_motion)
	_update_rolling_door(delta, reduced_motion)
	_update_river_animation(delta, reduced_motion)

	if reduced_motion:
		return

	if _lamp_glow_halo != null:
		var halo_pulse: float = 1.0 + sin(_anim_t * 2.2) * 0.08
		_lamp_glow_halo.scale = Vector3(halo_pulse, halo_pulse, 1.0)
	if _pet_cat_node != null and _pet_cat_node.visible:
		_pet_cat_node.scale.y = 1.0 + sin(_anim_t * 1.8) * 0.03
	if _pet_rooster_node != null and _pet_rooster_node.visible and _pet_rooster_head != null:
		_pet_rooster_head.rotation.x = sin(_anim_t * 3.4) * 0.14
	if _pet_shiba_node != null and _pet_shiba_node.visible and _pet_shiba_tail != null:
		_pet_shiba_tail.rotation.z = sin(_anim_t * 7.5) * 0.32
	if _pet_parrot_node != null and _pet_parrot_node.visible and _pet_parrot_body != null:
		_pet_parrot_body.rotation.x = sin(_anim_t * 2.8) * 0.10
		_pet_parrot_body.position.y = 0.35 + absf(sin(_anim_t * 2.8)) * 0.015
