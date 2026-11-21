class_name WorkshopScene3D
extends Node3D

## Diorama 3D bengkel tambal ban bergaya Crumbtown (VISUAL_STYLE_GUIDE.md).
## - Mengatur WorldEnvironment (Filmic, warna latar #F5E6CA, tanpa shadow/SSAO/glow/fog).
## - Mengatur DirectionalLight3D (-52°, -135°, 0°) + OmniLight3D hangat tanpa bayangan.
## - Membangun bengkel berpotongan rumah boneka (dinding dekat rendah 0.16 m, dinding jauh berpanel
##   kayu + jendela bertirai kotak-kotak + papan perkakas + rak ban + ember cek bocor + area tunggu Es Teh
##   + pohon pot low-poly & lampu jalan hangat + bayangan cakram palsu di bawah seluruh perabot).
## - Karakter chibi mekanik 0.90 m dengan ekspresi lengkap (mata manik, alis, mulut, pipi merona, poni di atas alis).
## - Menjalankan Shader Warmup & memegang MaterialKeep agar bebas stutter kompilasi GLES3.

const POOL_SIZE: int = 6

const SLOT_POSITIONS: Array[Vector3] = [
	Vector3(0.30, 0.04, 2.90), # Slot 1: Area Kerja (kanan layar)
	Vector3(1.60, 0.04, 1.60), # Slot 2: Antrean 1 (tengah layar)
	Vector3(2.90, 0.04, 0.30), # Slot 3: Antrean 2 (kiri layar)
]
const SPAWN_ENTRY_POS: Vector3 = Vector3(4.8, 0.04, -1.6)
const EXIT_LEAVE_POS: Vector3 = Vector3(-1.6, 0.04, 4.8)

var camera_rig: CameraRig3D = null
var vehicle_pool: Array[Vehicle3D] = []

var _world_env: WorldEnvironment = null
var _sun: DirectionalLight3D = null
var _lamp: OmniLight3D = null
var _material_keep: Node3D = null
var _warmup_holder: Node3D = null
var _tent_holder: Node3D = null
var _tent_meshes: Dictionary[String, MeshInstance3D] = {}

# Karakter chibi mekanik 0.90 m (tanpa skeleton)
var _char_root: Node3D = null
var _char_body: Node3D = null
var _char_head: Node3D = null
var _char_arm_l: Node3D = null
var _char_arm_r: Node3D = null
var _char_leg_l: Node3D = null
var _char_leg_r: Node3D = null
var _char_bounce_tween: Tween = null
var _mechanic_working: bool = false
var _anim_t: float = 0.0

# Peliharaan bengkel
var _pet_cat_node: Node3D = null
var _pet_rooster_node: Node3D = null
var _pet_rooster_head: Node3D = null

# Partikel ledakan ban & percikan selesai (CPUParticles3D hemat HP kentang)
var _smoke_particles: CPUParticles3D = null
var _spark_particles: CPUParticles3D = null


func _ready() -> void:
	_setup_lighting_and_env()
	_setup_camera()
	_build_static_diorama()
	_build_prop_shadows()
	_build_tent_variants()
	_build_chibi_mechanic()
	_build_pets()
	_build_particles()
	_build_vehicle_pool()
	_build_material_keep_and_warmup()

	if GameManager != null:
		apply_cosmetics(GameManager.get_equipped_cosmetic("tent"), GameManager.get_equipped_cosmetic("pet"))
		if not GameManager.cosmetic_changed.is_connected(_on_cosmetic_changed):
			GameManager.cosmetic_changed.connect(_on_cosmetic_changed)


func _setup_lighting_and_env() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Palette.BG
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Palette.SUN
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 1.2
	env.glow_enabled = false
	env.ssao_enabled = false
	env.fog_enabled = false
	env.adjustment_enabled = false

	_world_env = WorldEnvironment.new()
	_world_env.name = "WorldEnvironment"
	_world_env.environment = env
	add_child(_world_env)

	_sun = DirectionalLight3D.new()
	_sun.name = "SunLight"
	_sun.light_color = Palette.SUN
	_sun.light_energy = 0.95
	_sun.shadow_enabled = false
	_sun.rotation_degrees = Vector3(-52.0, -135.0, 0.0)
	add_child(_sun)

	_lamp = OmniLight3D.new()
	_lamp.name = "WorkshopLamp"
	_lamp.light_color = Palette.LAMP
	_lamp.light_energy = 0.55
	_lamp.omni_range = 4.6
	_lamp.shadow_enabled = false
	_lamp.position = Vector3(3.15, 1.65, 3.55)
	add_child(_lamp)


func _setup_camera() -> void:
	camera_rig = CameraRig3D.new()
	camera_rig.name = "CameraRig3D"
	camera_rig.base_focus = Vector3(2.35, 0.48, 2.35)
	add_child(camera_rig)


func _build_static_diorama() -> void:
	var base_mesh: ArrayMesh = MeshFactory.get_or_build("workshop_static_base", func(b: MeshFactory.MeshBuilder) -> void:
		var road_rot := Basis(Vector3.UP, deg_to_rad(45.0))
		# Pelat dasar lingkungan trotoar hangat & rumput tepi belakang yang sedikit diredam (VISUAL_STYLE_GUIDE §5.2)
		b.add_rounded_slab(Transform3D(road_rot, Vector3(2.85, -0.14, 2.85)), Vector3(8.8, 0.20, 6.2), 0.06, Color("E5D4B7"))
		b.add_rounded_slab(Transform3D(road_rot, Vector3(2.55, -0.09, 2.55)), Vector3(8.4, 0.18, 5.2), 0.05, Palette.SIDEWALK_CREAM)

		# Kantin jalan & kerb pembatas trotoar
		b.add_rounded_slab(Transform3D(road_rot, Vector3(2.08, 0.025, 2.08)), Vector3(8.4, 0.07, 0.14), 0.02, Color("C9B393"))
		b.add_rounded_slab(Transform3D(road_rot, Vector3(1.02, 0.025, 1.02)), Vector3(8.4, 0.07, 0.14), 0.02, Color("C9B393"))

		# Pita jalan aspal hangat dengan marka putus-putus
		b.add_rounded_slab(Transform3D(road_rot, Vector3(1.55, 0.015, 1.55)), Vector3(8.5, 0.04, 1.48), 0.015, Palette.ASPHALT_WARM)
		for m_i: int in range(-3, 4):
			var mark_offset: Vector3 = Vector3(-1.0, 0.0, 1.0).normalized() * (float(m_i) * 1.08)
			b.add_box(Transform3D(road_rot, Vector3(1.55, 0.039, 1.55) + mark_offset), Vector3(0.46, 0.008, 0.075), Palette.BUTTER)

		# Lantai bengkel utama: ubin kotak-kotak terakota & krem vanila (5x5 ubin @ 0.5 m)
		b.add_checker_plane(Transform3D(Basis.IDENTITY, Vector3(3.75, 0.026, 3.75)), 2.5, 2.5, 5, 5, Palette.TERRACOTTA, Palette.SIDEWALK_CREAM)

		# Potongan rumah boneka (VISUAL_STYLE_GUIDE §7): dinding dekat (z=2.55 & x=2.55) rendah 0.16 m
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(3.75, 0.08, 2.55)), Vector3(2.56, 0.16, 0.11), 0.025, Palette.PINE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(2.55, 0.08, 3.75)), Vector3(0.11, 0.16, 2.56), 0.025, Palette.PINE)

		# Dinding jauh (+Z kanan-belakang & +X kiri-belakang) setinggi 1.95 m dengan wainscot kayu & lis atas
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(3.75, 0.98, 4.95)), Vector3(2.56, 1.96, 0.12), 0.03, Palette.FLOUR_WHITE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(4.95, 0.98, 3.75)), Vector3(0.12, 1.96, 2.56), 0.03, Palette.FLOUR_WHITE)
		# Panel kayu bawah (dado/wainscoting) & balok lis atap
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(3.73, 0.28, 4.88)), Vector3(2.44, 0.52, 0.04), 0.015, Palette.PINE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(4.88, 0.28, 3.73)), Vector3(0.04, 0.52, 2.44), 0.015, Palette.PINE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(3.75, 1.95, 4.92)), Vector3(2.60, 0.10, 0.16), 0.025, Palette.DARK_BROWN)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(4.92, 1.95, 3.75)), Vector3(0.16, 0.10, 2.60), 0.025, Palette.DARK_BROWN)
		# Pilar sudut belakang
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(4.92, 1.00, 4.92)), Vector3(0.18, 2.00, 0.18), 0.03, Palette.CARAMEL)

		# Jendela (lebar 0.78 m di ~0.55 tinggi dinding) di dinding +Z dengan tirai kotak-kotak pastel
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(3.55, 1.10, 4.87)), Vector3(0.84, 0.64, 0.06), 0.02, Palette.CARAMEL)
		b.add_checker_plane(
			Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(3.55, 1.12, 4.83)),
			0.74, 0.52, 4, 3, Palette.MINT, Palette.FLOUR_WHITE
		)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(3.55, 1.42, 4.84)), Vector3(0.88, 0.08, 0.08), 0.02, Palette.STRAWBERRY)

		# Papan Gantungan Perkakas (Pegboard) di dinding +X kiri-belakang
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(4.86, 1.14, 3.55)), Vector3(0.05, 0.62, 0.92), 0.015, Palette.PINE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(4.83, 1.18, 3.32)), Vector3(0.03, 0.28, 0.06), 0.01, Palette.CHROME_WARM)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(4.83, 1.15, 3.55)), Vector3(0.03, 0.22, 0.06), 0.01, Palette.TENT_BAJA_RED)
		b.add_torus(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(4.82, 1.16, 3.78)), 0.05, 0.09, Palette.ACCENT_GOLD)

		# Rak Ban & Velg Cadangan di sudut dinding +X
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(4.56, 0.42, 4.42)), Vector3(0.42, 0.80, 0.72), 0.03, Palette.CARAMEL)
		for t_i: int in 3:
			var ty: float = 0.16 + float(t_i) * 0.22
			b.add_torus(Transform3D(Basis.IDENTITY, Vector3(4.52, ty, 4.42)), 0.09, 0.22, Palette.RUBBER_DARK)
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(4.52, ty, 4.42)), 0.10, 0.10, 0.06, Palette.ACCENT_GOLD if t_i == 2 else Palette.CHROME_WARM, 10)

		# Meja Kerja 0.42 m (di bawah garis dada chibi 0.44 m, VISUAL_STYLE_GUIDE §3)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(3.45, 0.39, 3.72)), Vector3(0.96, 0.08, 0.52), 0.03, Palette.PINE)
		for lx: float in [-0.40, 0.40]:
			for lz: float in [-0.19, 0.19]:
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(3.45 + lx, 0.19, 3.72 + lz)), 0.036, 0.036, 0.38, Palette.CARAMEL, 8)
		# Kotak Perkakas Merah & Alat Pres Tambal Vulkanisir di atas meja
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(3.66, 0.49, 3.72)), Vector3(0.28, 0.12, 0.18), 0.025, Palette.TENT_BAJA_RED)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(3.18, 0.48, 3.72)), Vector3(0.16, 0.10, 0.16), 0.02, Palette.STEEL_GRAY)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(3.18, 0.58, 3.72)), 0.025, 0.025, 0.14, Palette.GOLD_CRUST, 8)

		# Tabung Kompresor Angin Lengkap (tabung + roda + blok mesin + manometer + gulungan selang)
		var comp_xform := Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(4.28, 0.32, 3.30))
		b.add_capsule(comp_xform, 0.17, 0.62, Palette.GOLD_CRUST)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(4.28, 0.52, 3.30)), Vector3(0.22, 0.14, 0.18), 0.03, Palette.DARK_BROWN)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(4.14, 0.58, 3.22)), Vector3(0.055, 0.055, 0.03), Palette.FLOUR_WHITE)
		b.add_torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(4.02, 0.34, 3.28)), 0.07, 0.12, Palette.TERRACOTTA)

		# Ember Air Cek Bocor Ban di dekat area kerja depan
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(2.85, 0.14, 2.95)), 0.20, 0.16, 0.24, Palette.TENT_BLUE, 10)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(2.85, 0.24, 2.95)), 0.18, 0.18, 0.02, Palette.MINT, 10)

		# Area Tunggu Pelanggan ("Kursi Tunggu & Es Teh") di trotoar kiri
		var bench_rot := Basis(Vector3.UP, deg_to_rad(45.0))
		b.add_rounded_slab(Transform3D(bench_rot, Vector3(4.15, 0.24, 1.55)), Vector3(0.82, 0.07, 0.34), 0.025, Palette.PINE)
		b.add_rounded_slab(Transform3D(bench_rot, Vector3(4.26, 0.42, 1.66)), Vector3(0.82, 0.24, 0.07), 0.025, Palette.PINE)
		# Meja kecil & Teko Es Teh Manis
		b.add_rounded_slab(Transform3D(bench_rot, Vector3(3.58, 0.32, 2.12)), Vector3(0.38, 0.06, 0.38), 0.02, Palette.CARAMEL)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(3.58, 0.16, 2.12)), 0.04, 0.06, 0.30, Palette.DARK_BROWN, 8)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(3.55, 0.42, 2.10)), 0.055, 0.065, 0.14, Palette.GOLD_CRUST, 8)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(3.66, 0.39, 2.18)), 0.032, 0.028, 0.09, Palette.FLOUR_WHITE, 8)

		# 2 Pohon Bulat Empuk dalam Pot Terakota di sisi kiri & kanan trotoar (VISUAL_STYLE_GUIDE §7)
		for tree_pos: Vector3 in [Vector3(5.05, 0.0, 2.15), Vector3(2.15, 0.0, 5.05)]:
			b.add_cylinder(Transform3D(Basis.IDENTITY, tree_pos + Vector3(0.0, 0.16, 0.0)), 0.20, 0.15, 0.32, Palette.TERRACOTTA, 10)
			b.add_cylinder(Transform3D(Basis.IDENTITY, tree_pos + Vector3(0.0, 0.48, 0.0)), 0.055, 0.07, 0.44, Palette.CARAMEL, 8)
			b.add_sphere(Transform3D(Basis.IDENTITY, tree_pos + Vector3(0.0, 0.86, 0.0)), Vector3(0.32, 0.28, 0.32), Color("8EC39B"))
			b.add_sphere(Transform3D(Basis.IDENTITY, tree_pos + Vector3(-0.14, 0.78, 0.12)), Vector3(0.22, 0.20, 0.22), Palette.MINT)
			b.add_sphere(Transform3D(Basis.IDENTITY, tree_pos + Vector3(0.14, 0.80, -0.10)), Vector3(0.21, 0.19, 0.21), Palette.MINT)

		# Tiang Lampu Jalan Hangat di sudut kanan bengkel
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(1.82, 0.82, 4.76)), 0.035, 0.05, 1.64, Palette.DARK_BROWN, 8)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(1.82, 1.64, 4.62)), Vector3(0.10, 0.06, 0.32), 0.02, Palette.DARK_BROWN)
	)

	var inst := MeshInstance3D.new()
	inst.name = "WorkshopBaseMesh"
	inst.mesh = base_mesh
	inst.material_override = Palette.mat_matte()
	add_child(inst)

	# Papan nama toko di puncak sudut bangunan menghadap langsung ke kamera (-135 deg)
	# dengan kanopi kotak-kotak kecil di atasnya agar tidak pernah terpotong atau tertutupi tombol HUD!
	var sign_pivot := Node3D.new()
	sign_pivot.name = "SignPivot"
	sign_pivot.position = Vector3(4.52, 2.06, 4.52)
	sign_pivot.rotation_degrees = Vector3(0.0, -135.0, 0.0)
	add_child(sign_pivot)

	var sign_bg := MeshInstance3D.new()
	sign_bg.name = "SignBoard"
	sign_bg.mesh = MeshFactory.get_or_build("sign_board", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(2.30, 0.44, 0.10), 0.03, Palette.DARK_BROWN)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.02)), Vector3(2.16, 0.34, 0.08), 0.02, Palette.CARAMEL)
		# Kanopi kotak-kotak mini tepat di atas papan nama (VISUAL_STYLE_GUIDE §7)
		var awning_xform := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(14.0)), Vector3(0.0, 0.27, 0.12))
		b.add_checker_plane(awning_xform, 2.26, 0.24, 8, 2, Palette.GOLD_CRUST, Palette.FLOUR_WHITE)
	)
	sign_bg.material_override = Palette.mat_matte()
	sign_pivot.add_child(sign_bg)

	var lbl := Label3D.new()
	lbl.name = "WorkshopSignLabel"
	lbl.text = "TAMBAL BAN KILAT"
	lbl.font = Palette.font_display()
	lbl.pixel_size = 0.0044
	lbl.font_size = 42
	lbl.outline_size = 10
	lbl.modulate = Palette.BUTTER
	lbl.outline_modulate = Palette.UI_ESPRESSO
	lbl.position = Vector3(0.0, 0.0, 0.07)
	sign_pivot.add_child(lbl)

	# Bohlam lampu interior & lampu jalan emissive
	var lamp_bulb := MeshInstance3D.new()
	lamp_bulb.name = "InteriorBulb"
	lamp_bulb.mesh = MeshFactory.get_or_build("lamp_bulb", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.09, 0.09, 0.09), Palette.LAMP)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-1.53, -0.02, 0.62)), Vector3(0.08, 0.08, 0.08), Palette.LAMP)
	)
	lamp_bulb.material_override = Palette.mat_lamp()
	lamp_bulb.position = Vector3(3.35, 1.56, 4.0)
	add_child(lamp_bulb)


func _build_prop_shadows() -> void:
	# Bayangan cakram palsu di bawah seluruh perabot (VISUAL_STYLE_GUIDE §6.2: 24 segmen, alfa 0.42, y=0.006 m)
	var shadow_specs: Array[Dictionary] = [
		{"pos": Vector3(3.45, 0.032, 3.72), "r": 0.62}, # Meja kerja
		{"pos": Vector3(4.28, 0.032, 3.30), "r": 0.46}, # Kompresor
		{"pos": Vector3(4.56, 0.032, 4.42), "r": 0.48}, # Rak ban
		{"pos": Vector3(2.85, 0.032, 2.95), "r": 0.28}, # Ember air
		{"pos": Vector3(4.15, 0.006, 1.55), "r": 0.52}, # Kursi tunggu
		{"pos": Vector3(3.58, 0.006, 2.12), "r": 0.30}, # Meja Es Teh
		{"pos": Vector3(5.05, 0.006, 2.15), "r": 0.34}, # Pohon kiri
		{"pos": Vector3(2.15, 0.006, 5.05), "r": 0.34}, # Pohon kanan
	]
	var holder := Node3D.new()
	holder.name = "PropShadows"
	add_child(holder)
	for i: int in shadow_specs.size():
		var sp: Dictionary = shadow_specs[i]
		var sm := MeshInstance3D.new()
		sm.name = "PropShadow_%d" % i
		sm.mesh = MeshFactory.get_shadow_disc(24, float(sp["r"]), 0.42)
		sm.material_override = Palette.mat_unshaded_alpha()
		sm.position = sp["pos"] as Vector3
		holder.add_child(sm)


func _build_tent_variants() -> void:
	_tent_holder = Node3D.new()
	_tent_holder.name = "TentHolder"
	add_child(_tent_holder)

	for tent_id: String in ["tent_default", "tent_pecel", "tent_baja", "tent_sultan"]:
		var col_a: Color = Palette.TENT_BLUE
		var col_b: Color = Palette.TENT_BLUE_ALT
		var pole_col: Color = Palette.STEEL_GRAY
		var trim_col: Color = Palette.CARAMEL
		var has_crown: bool = false
		match tent_id:
			"tent_pecel":
				col_a = Palette.TENT_PECEL_ORANGE
				col_b = Palette.TENT_PECEL_YELLOW
				pole_col = Palette.PINE
				trim_col = Palette.GOLD_CRUST
			"tent_baja":
				col_a = Palette.TENT_BAJA_RED
				col_b = Palette.TENT_BAJA_TRIM
				pole_col = Palette.STEEL_GRAY
				trim_col = Palette.DARK_BROWN
			"tent_sultan":
				col_a = Palette.TENT_SULTAN_DARK
				col_b = Palette.TENT_SULTAN_GOLD
				pole_col = Palette.ACCENT_GOLD
				trim_col = Palette.ACCENT_GOLD
				has_crown = true

		var mesh: ArrayMesh = MeshFactory.get_or_build("mesh_" + tent_id, func(b: MeshFactory.MeshBuilder) -> void:
			for px: float in [2.32, 4.22]:
				for pz: float in [2.68, 4.38]:
					b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(px, 0.72, pz)), 0.035, 0.04, 1.44, pole_col, 8)
					b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(px, 0.06, pz)), Vector3(0.12, 0.08, 0.12), 0.02, trim_col)
			var roof_basis := Basis(Vector3(1.0, 0.0, -1.0).normalized(), deg_to_rad(13.0))
			b.add_rounded_slab(Transform3D(roof_basis, Vector3(3.26, 1.48, 3.54)), Vector3(2.28, 0.09, 2.08), 0.03, col_a)
			b.add_checker_plane(Transform3D(roof_basis, Vector3(3.26, 1.53, 3.54)), 2.14, 1.94, 6, 5, col_a, col_b)
			# Rumbai/valance depan kanopi agar tampak empuk seperti toko roti Crumbtown
			b.add_rounded_slab(Transform3D(roof_basis, Vector3(2.60, 1.39, 2.88)), Vector3(2.26, 0.10, 0.08), 0.025, trim_col)
			if has_crown:
				b.add_rounded_slab(Transform3D(roof_basis, Vector3(3.26, 1.62, 3.54)), Vector3(0.72, 0.16, 0.28), 0.035, Palette.ACCENT_GOLD)
				b.add_sphere(Transform3D(roof_basis, Vector3(3.26, 1.75, 3.54)), Vector3(0.10, 0.10, 0.10), Palette.ACCENT_GOLD)
		)
		var mi := MeshInstance3D.new()
		mi.name = tent_id
		mi.mesh = mesh
		mi.material_override = Palette.mat_metal() if tent_id == "tent_sultan" else Palette.mat_matte()
		mi.visible = false
		_tent_holder.add_child(mi)
		_tent_meshes[tent_id] = mi


func _build_chibi_mechanic() -> void:
	# Karakter chibi mekanik tinggi 0.90 m (VISUAL_STYLE_GUIDE §9.1) tanpa skeleton
	_char_root = Node3D.new()
	_char_root.name = "ChibiMechanic"
	_char_root.position = Vector3(-0.25, 0.04, 3.35)
	_char_root.rotation.y = atan2(0.35, 0.75)
	add_child(_char_root)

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

	var body_mesh := MeshInstance3D.new()
	body_mesh.mesh = MeshFactory.get_or_build("chibi_body", func(b: MeshFactory.MeshBuilder) -> void:
		var prof := PackedVector2Array([
			Vector2(0.01, 0.0), Vector2(0.145, 0.01), Vector2(0.16, 0.09),
			Vector2(0.15, 0.18), Vector2(0.135, 0.25), Vector2(0.075, 0.275), Vector2(0.01, 0.28),
		])
		var cols := PackedColorArray([
			Palette.DENIM_BLUE, Palette.DENIM_BLUE, Palette.TENT_PECEL_ORANGE,
			Palette.TENT_PECEL_ORANGE, Palette.TENT_PECEL_ORANGE, Palette.SKIN_WARM,
		])
		b.add_lathe(Transform3D.IDENTITY, prof, cols, 12)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, -0.142)), Vector3(0.18, 0.19, 0.05), 0.018, Palette.CARAMEL)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.10, -0.168)), Vector3(0.11, 0.08, 0.02), 0.008, Palette.GOLD_CRUST)
	)
	body_mesh.material_override = Palette.mat_soft()
	_char_body.add_child(body_mesh)

	var arm_mesh: ArrayMesh = MeshFactory.get_or_build("chibi_arm", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_capsule(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.075, 0.0)), 0.046, 0.15, Palette.TENT_PECEL_ORANGE)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.155, 0.0)), Vector3(0.052, 0.052, 0.052), Palette.SKIN_WARM)
	)
	_char_arm_l = Node3D.new()
	_char_arm_l.position = Vector3(-0.142, 0.19, 0.0)
	_char_body.add_child(_char_arm_l)
	var arm_l_mi := MeshInstance3D.new()
	arm_l_mi.mesh = arm_mesh
	arm_l_mi.material_override = Palette.mat_soft()
	_char_arm_l.add_child(arm_l_mi)

	_char_arm_r = Node3D.new()
	_char_arm_r.position = Vector3(0.142, 0.19, 0.0)
	_char_body.add_child(_char_arm_r)
	var arm_r_mi := MeshInstance3D.new()
	arm_r_mi.mesh = arm_mesh
	arm_r_mi.material_override = Palette.mat_soft()
	_char_arm_r.add_child(arm_r_mi)

	var wrench_mi := MeshInstance3D.new()
	wrench_mi.mesh = MeshFactory.get_or_build("chibi_wrench", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.08)), Vector3(0.034, 0.026, 0.18), 0.008, Palette.CHROME_WARM)
		b.add_torus(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, -0.17)), 0.022, 0.050, Palette.CHROME_WARM)
	)
	wrench_mi.material_override = Palette.mat_metal()
	wrench_mi.position = Vector3(0.0, -0.155, 0.0)
	_char_arm_r.add_child(wrench_mi)

	# Kepala chibi: mata manik di ~45% tinggi kepala, alis, mulut, pipi merona, telinga, poni di atas alis, topi di atas poni!
	_char_head = Node3D.new()
	_char_head.position = Vector3(0.0, 0.265, 0.0)
	_char_body.add_child(_char_head)

	var head_mesh := MeshInstance3D.new()
	head_mesh.mesh = MeshFactory.get_or_build("chibi_head", func(b: MeshFactory.MeshBuilder) -> void:
		# Kepala elipsoid 0.205 x 0.19 x 0.196 m + telinga bulat
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.19, 0.0)), Vector3(0.205, 0.19, 0.196), Palette.SKIN_WARM)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.198, 0.18, 0.0)), Vector3(0.038, 0.042, 0.032), Palette.SKIN_WARM)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.198, 0.18, 0.0)), Vector3(0.038, 0.042, 0.032), Palette.SKIN_WARM)
		# Pipi merona #FF9AA2
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.115, 0.145, -0.168)), Vector3(0.044, 0.028, 0.022), Palette.CHEEK)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.115, 0.145, -0.168)), Vector3(0.044, 0.028, 0.022), Palette.CHEEK)
		# Mata manik besar gelap (~45% tinggi kepala dari dagu -> y ~ 0.17)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.072, 0.172, -0.186)), Vector3(0.030, 0.036, 0.022), Palette.DARK_BROWN)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.072, 0.172, -0.186)), Vector3(0.030, 0.036, 0.022), Palette.DARK_BROWN)
		# Alis kecil di atas mata (y ~ 0.222)
		b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, -0.12), Vector3(-0.072, 0.224, -0.184)), Vector3(0.048, 0.014, 0.018), 0.004, Palette.DARK_BROWN)
		b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, 0.12), Vector3(0.072, 0.224, -0.184)), Vector3(0.048, 0.014, 0.018), 0.004, Palette.DARK_BROWN)
		# Mulut senyum sederhana (y ~ 0.125)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.126, -0.188)), Vector3(0.046, 0.014, 0.016), 0.005, Palette.CARAMEL)
		# Rambut & poni berakhir di atas alis (y >= 0.25)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.255, 0.03)), Vector3(0.212, 0.14, 0.195), Palette.DARK_BROWN)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.258, -0.165)), Vector3(0.22, 0.036, 0.06), 0.012, Palette.DARK_BROWN)
		# Topi montir & visor emas di atas poni (y >= 0.285)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.295, 0.01)), Vector3(0.214, 0.115, 0.202), Palette.TENT_BLUE)
		b.add_rounded_slab(Transform3D(Basis(Vector3.RIGHT, -0.15), Vector3(0.0, 0.285, -0.195)), Vector3(0.23, 0.028, 0.12), 0.01, Palette.ACCENT_GOLD)
	)
	head_mesh.material_override = Palette.mat_soft()
	_char_head.add_child(head_mesh)


func _build_pets() -> void:
	_pet_cat_node = Node3D.new()
	_pet_cat_node.name = "PetCatOyen"
	_pet_cat_node.position = Vector3(2.85, 0.025, 3.85)
	_pet_cat_node.rotation.y = PI * 0.25
	_pet_cat_node.visible = false
	add_child(_pet_cat_node)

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

	_pet_rooster_node = Node3D.new()
	_pet_rooster_node.name = "PetRooster"
	_pet_rooster_node.position = Vector3(2.85, 0.025, 3.85)
	_pet_rooster_node.rotation.y = PI * 0.25
	_pet_rooster_node.visible = false
	add_child(_pet_rooster_node)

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


func _build_vehicle_pool() -> void:
	for i: int in POOL_SIZE:
		var v := Vehicle3D.new()
		v.name = "PooledVehicle_%d" % i
		add_child(v)
		vehicle_pool.append(v)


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


func _on_cosmetic_changed(category: String, item_id: String) -> void:
	if category == "tent":
		apply_cosmetics(item_id, GameManager.get_equipped_cosmetic("pet"))
	elif category == "pet":
		apply_cosmetics(GameManager.get_equipped_cosmetic("tent"), item_id)


func apply_cosmetics(tent_id: String, pet_id: String) -> void:
	for k: String in _tent_meshes.keys():
		var mi: MeshInstance3D = _tent_meshes[k] as MeshInstance3D
		mi.visible = (k == tent_id)
	if not _tent_meshes.has(tent_id) and _tent_meshes.has("tent_default"):
		(_tent_meshes["tent_default"] as MeshInstance3D).visible = true

	if _pet_cat_node != null:
		_pet_cat_node.visible = (pet_id == "pet_cat_oyen")
	if _pet_rooster_node != null:
		_pet_rooster_node.visible = (pet_id == "pet_rooster")


func acquire_vehicle(cfg: Dictionary) -> Vehicle3D:
	for v: Vehicle3D in vehicle_pool:
		if not v.is_active_in_queue and not v.is_departing:
			v.activate_from_pool(cfg, SPAWN_ENTRY_POS, get_lane_forward_dir())
			return v
	return null


func get_lane_forward_dir() -> Vector3:
	return (SLOT_POSITIONS[0] - SLOT_POSITIONS[2]).normalized()


func set_mechanic_working(working: bool) -> void:
	_mechanic_working = working


func trigger_mechanic_celebrate() -> void:
	if _spark_particles != null:
		var scale_mul: float = GameManager.get_particle_scale_multiplier() if GameManager != null else 1.0
		_spark_particles.amount = maxi(3, int(round(12.0 * scale_mul)))
		_spark_particles.restart()
		_spark_particles.emitting = true
	if GameManager != null and GameManager.is_reduced_motion():
		return
	if _char_bounce_tween != null and _char_bounce_tween.is_valid():
		_char_bounce_tween.kill()
	_char_root.scale = Vector3(1.22, 0.78, 1.22)
	_char_bounce_tween = create_tween()
	_char_bounce_tween.tween_property(_char_root, "scale", Vector3.ONE, 0.25) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func trigger_tire_explosion_fx() -> void:
	if _smoke_particles != null:
		var scale_mul: float = GameManager.get_particle_scale_multiplier() if GameManager != null else 1.0
		_smoke_particles.amount = maxi(4, int(round(14.0 * scale_mul)))
		_smoke_particles.restart()
		_smoke_particles.emitting = true
	if camera_rig != null:
		camera_rig.trigger_micro_shake(0.75)


func _process(delta: float) -> void:
	if GameManager != null and GameManager.is_reduced_motion():
		_char_body.position.y = 0.25
		_char_arm_l.rotation = Vector3.ZERO
		_char_arm_r.rotation = Vector3.ZERO
		return

	_anim_t += delta
	var breath: float = sin(_anim_t * 1.35)
	_char_body.position.y = 0.25 + breath * 0.012
	_char_head.rotation.x = breath * 0.03
	if _mechanic_working:
		var work_swing: float = sin(_anim_t * 11.0)
		_char_arm_r.rotation.x = -0.75 + work_swing * 0.45
		_char_arm_l.rotation.x = -0.35 - work_swing * 0.20
	else:
		_char_arm_l.rotation.x = breath * 0.05
		_char_arm_r.rotation.x = -breath * 0.05

	if _pet_cat_node != null and _pet_cat_node.visible:
		_pet_cat_node.scale.y = 1.0 + sin(_anim_t * 1.8) * 0.03
	if _pet_rooster_node != null and _pet_rooster_node.visible and _pet_rooster_head != null:
		_pet_rooster_head.rotation.x = sin(_anim_t * 3.4) * 0.14
