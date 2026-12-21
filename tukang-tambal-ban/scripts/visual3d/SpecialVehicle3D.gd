class_name SpecialVehicle3D
extends Node3D

## SpecialVehicle3D: Kendaraan absurd/lucu spesial (V08..V17) bergaya Cozy Toy Diorama.
## - V08: Kereta Api Nyasar (melaju di atas rel kayu instan tepat di depan bengkel)
## - V09: Helikopter Bos (melayang di udara depan atap dengan baling-baling berputar & bayangan di aspal)
## - V10: Drone Paket COD (melayang goyang di depan pintu bengkel dengan 4 baling-baling & dus COD)
## - V11: Pesawat Nyangkut (mendarat darurat miring di atas atap tenda bengkel!)
## - V12: Kapal Laut Nyasar (berlayar di sungai belakang bengkel!)
## - V13: Tank Nyasar (meriam disumbat gabus merah!)
## - V14: Buldozer Ngamuk (sekop depan baja + lampu rotator kuning!)
## - V15: Forklift Oleng (tiang mast + palet kardus & ban cadangan!)
## - V16: Gerobak Sorong (bak cor semen + kerucut mini + roda gemuk!)
## - V17: UFO Nyasar (piring terbang melayang + ring lampu neon + alien hijau imut!)
##
## Semua mesh dibangun prosedural lewat MeshFactory (<= 2000 segitiga per kendaraan) dan
## memakai material bersama Palette agar tetap ringan di Android & WebGL2.

const TARGET_POS_BY_ID: Dictionary = {
	"V08": Vector3(-0.12, 0.03, -0.22),
	"V09": Vector3(0.0, 2.22, 0.05),
	"V10": Vector3(0.0, 1.38, -0.05),
	"V11": Vector3(0.0, 2.40, -1.85),
	"V12": Vector3(-0.08, -0.14, -6.32),
	"V13": Vector3(0.0, 0.0, 0.0),
	"V14": Vector3(0.0, 0.0, 0.0),
	"V15": Vector3(0.0, 0.0, 0.0),
	"V16": Vector3(0.0, 0.0, 0.0),
	"V17": Vector3(0.0, 0.68, 0.0),
}

const SPAWN_POS_BY_ID: Dictionary = {
	"V08": Vector3(-5.2, 0.03, -0.22),
	"V09": Vector3(-2.6, 5.2, -0.6),
	"V10": Vector3(4.0, 4.4, -0.4),
	"V11": Vector3(-4.8, 5.3, -1.85),
	"V12": Vector3(-4.9, -0.14, -6.32),
	"V13": Vector3(-5.2, 0.0, 0.0),
	"V14": Vector3(-5.2, 0.0, 0.0),
	"V15": Vector3(-5.2, 0.0, 0.0),
	"V16": Vector3(-5.2, 0.0, 0.0),
	"V17": Vector3(0.0, 4.8, 0.0),
}

const EXIT_POS_BY_ID: Dictionary = {
	"V08": Vector3(5.2, 0.03, -0.22),
	"V09": Vector3(4.8, 5.3, -0.6),
	"V10": Vector3(0.0, 5.6, -0.3),
	"V11": Vector3(5.4, 5.5, -1.85),
	"V12": Vector3(5.1, -0.14, -6.32),
	"V13": Vector3(5.2, 0.0, 0.0),
	"V14": Vector3(5.2, 0.0, 0.0),
	"V15": Vector3(5.2, 0.0, 0.0),
	"V16": Vector3(5.2, 0.0, 0.0),
	"V17": Vector3(0.0, 5.8, 0.0),
}

const RIVER_SHIP_REST_LOCAL := Vector3(-0.08, -0.14, -6.32)
const RIVER_SHIP_SPAWN_LOCAL := Vector3(-4.9, -0.14, -6.32)
const RIVER_SHIP_EXIT_LOCAL := Vector3(5.1, -0.14, -6.32)

const BADGE_OFFSET_BY_ID: Dictionary = {
	"V08": Vector3(0.0, 1.04, 0.0),
	"V09": Vector3(0.0, 1.12, 0.0),
	"V10": Vector3(0.0, 1.14, 0.0),
	"V11": Vector3(0.0, 0.94, 0.0),
	"V12": Vector3(0.0, -0.45, 0.0),
	"V13": Vector3(0.0, 1.18, 0.0),
	"V14": Vector3(0.0, 1.24, 0.0),
	"V15": Vector3(0.0, 1.32, 0.0),
	"V16": Vector3(0.0, 1.05, 0.0),
	"V17": Vector3(0.0, 1.38, 0.0),
}

var vehicle_id: String = ""
var config: Dictionary = {}
var patience_max: float = 15.0
var patience_remaining: float = 15.0
var is_active: bool = false
var is_serving: bool = false
var is_departing: bool = false
var is_embedded: bool = false
var is_moving_queue: bool = false

var _model_pivot: Node3D = null
var _body_mi: MeshInstance3D = null
var _glass_mi: MeshInstance3D = null
var _shadow_mi: MeshInstance3D = null
var _badge_anchor: Node3D = null
var _rail_node: Node3D = null
var _rotor_main: Node3D = null
var _rotor_tail: Node3D = null
var _prop_nose: Node3D = null
var _drone_rotors: Array[Node3D] = []
var _cod_box_node: Node3D = null
var _train_wheels: Array[Node3D] = []
var _puff_nodes: Array[Node3D] = []
var _leak_jet_node: Node3D = null
var _dozer_beacon_node: Node3D = null
var _fork_pallet_node: Node3D = null
var _ufo_light_ring: Node3D = null
var _move_tween: Tween = null
var _pop_tween: Tween = null
var _anim_t: float = 0.0
var _target_local_pos: Vector3 = Vector3.ZERO
var _arrived: bool = false
var _depart_success: bool = false


static func prewarm_all() -> void:
	for vid: String in ["V08", "V09", "V10", "V11", "V12", "V13", "V14", "V15", "V16", "V17"]:
		_build_body_mesh(vid)
		_build_glass_mesh(vid)
	_build_rail_mesh()
	_build_rotor_bar_mesh()
	_build_drone_prop_mesh()
	_build_train_wheel_mesh()
	_build_cod_box_mesh()
	_build_dozer_beacon_mesh()
	_build_fork_pallet_mesh()
	_build_ufo_light_ring_mesh()
	_build_puff_mesh(Color("FFFBF5"))
	_build_puff_mesh(Color("8CD8EA"))
	MeshFactory.get_shadow_disc(18, 0.72, 0.36)
	MeshFactory.get_shadow_disc(18, 0.42, 0.32)


static func get_target_local_pos(vid: String) -> Vector3:
	return TARGET_POS_BY_ID.get(vid, Vector3(0.0, 1.5, -0.2)) as Vector3


func _ready() -> void:
	_ensure_structure()
	visible = false
	set_process(false)


func _ensure_structure() -> void:
	if _model_pivot != null:
		return

	_rail_node = Node3D.new()
	_rail_node.name = "PopupRailTrack"
	_rail_node.position = Vector3.ZERO
	var rail_mi := MeshInstance3D.new()
	rail_mi.mesh = _build_rail_mesh()
	rail_mi.material_override = Palette.mat_matte()
	_rail_node.add_child(rail_mi)
	_rail_node.visible = false
	add_child(_rail_node)

	_shadow_mi = MeshInstance3D.new()
	_shadow_mi.name = "SpecialShadow"
	_shadow_mi.material_override = Palette.mat_unshaded_alpha()
	_shadow_mi.visible = false
	add_child(_shadow_mi)

	_model_pivot = Node3D.new()
	_model_pivot.name = "SpecialModelPivot"
	add_child(_model_pivot)

	_body_mi = MeshInstance3D.new()
	_body_mi.name = "SpecialBodyMesh"
	_body_mi.material_override = Palette.mat_matte()
	_model_pivot.add_child(_body_mi)

	_glass_mi = MeshInstance3D.new()
	_glass_mi.name = "SpecialGlassMesh"
	_glass_mi.material_override = Palette.mat_unshaded_alpha()
	_model_pivot.add_child(_glass_mi)

	_rotor_main = Node3D.new()
	_rotor_main.name = "MainRotor"
	var rm_mi := MeshInstance3D.new()
	rm_mi.mesh = _build_rotor_bar_mesh()
	rm_mi.material_override = Palette.mat_matte()
	_rotor_main.add_child(rm_mi)
	_rotor_main.visible = false
	_model_pivot.add_child(_rotor_main)

	_rotor_tail = Node3D.new()
	_rotor_tail.name = "TailRotor"
	var rt_mi := MeshInstance3D.new()
	rt_mi.mesh = _build_drone_prop_mesh()
	rt_mi.scale = Vector3(1.15, 1.0, 1.15)
	rt_mi.material_override = Palette.mat_matte()
	_rotor_tail.add_child(rt_mi)
	_rotor_tail.rotation_degrees = Vector3(90.0, 0.0, 0.0)
	_rotor_tail.visible = false
	_model_pivot.add_child(_rotor_tail)

	_prop_nose = Node3D.new()
	_prop_nose.name = "NosePropeller"
	var pn_mi := MeshInstance3D.new()
	pn_mi.mesh = _build_drone_prop_mesh()
	pn_mi.scale = Vector3(2.35, 1.2, 1.35)
	pn_mi.material_override = Palette.mat_matte()
	_prop_nose.add_child(pn_mi)
	_prop_nose.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	_prop_nose.visible = false
	_model_pivot.add_child(_prop_nose)

	_drone_rotors.clear()
	for i: int in 4:
		var dr := Node3D.new()
		dr.name = "DroneRotor_%d" % i
		var dr_mi := MeshInstance3D.new()
		dr_mi.mesh = _build_drone_prop_mesh()
		dr_mi.material_override = Palette.mat_matte()
		dr.add_child(dr_mi)
		dr.visible = false
		_model_pivot.add_child(dr)
		_drone_rotors.append(dr)

	_cod_box_node = Node3D.new()
	_cod_box_node.name = "CodPackage"
	var cod_mi := MeshInstance3D.new()
	cod_mi.mesh = _build_cod_box_mesh()
	cod_mi.material_override = Palette.mat_matte()
	_cod_box_node.add_child(cod_mi)
	_cod_box_node.visible = false
	_model_pivot.add_child(_cod_box_node)

	_train_wheels.clear()
	for w_i: int in 6:
		var tw := Node3D.new()
		tw.name = "TrainWheel_%d" % w_i
		var tw_mi := MeshInstance3D.new()
		tw_mi.mesh = _build_train_wheel_mesh()
		tw_mi.material_override = Palette.mat_matte()
		tw.add_child(tw_mi)
		tw.visible = false
		_model_pivot.add_child(tw)
		_train_wheels.append(tw)

	_puff_nodes.clear()
	for p_i: int in 3:
		var pf := Node3D.new()
		pf.name = "SteamPuff_%d" % p_i
		var pf_mi := MeshInstance3D.new()
		pf_mi.mesh = _build_puff_mesh(Color("FFFBF5"))
		pf_mi.material_override = Palette.mat_matte()
		pf.add_child(pf_mi)
		pf.visible = false
		_model_pivot.add_child(pf)
		_puff_nodes.append(pf)

	_leak_jet_node = Node3D.new()
	_leak_jet_node.name = "ShipLeakJet"
	var lj_mi := MeshInstance3D.new()
	lj_mi.mesh = _build_puff_mesh(Color("8CD8EA"))
	lj_mi.material_override = Palette.mat_matte()
	_leak_jet_node.add_child(lj_mi)
	_leak_jet_node.visible = false
	_model_pivot.add_child(_leak_jet_node)

	_dozer_beacon_node = Node3D.new()
	_dozer_beacon_node.name = "DozerBeacon"
	var db_mi := MeshInstance3D.new()
	db_mi.mesh = _build_dozer_beacon_mesh()
	db_mi.material_override = Palette.mat_lamp()
	_dozer_beacon_node.add_child(db_mi)
	_dozer_beacon_node.visible = false
	_model_pivot.add_child(_dozer_beacon_node)

	_fork_pallet_node = Node3D.new()
	_fork_pallet_node.name = "ForkliftPallet"
	var fp_mi := MeshInstance3D.new()
	fp_mi.mesh = _build_fork_pallet_mesh()
	fp_mi.material_override = Palette.mat_matte()
	_fork_pallet_node.add_child(fp_mi)
	_fork_pallet_node.visible = false
	_model_pivot.add_child(_fork_pallet_node)

	_ufo_light_ring = Node3D.new()
	_ufo_light_ring.name = "UfoLightRing"
	var ul_mi := MeshInstance3D.new()
	ul_mi.mesh = _build_ufo_light_ring_mesh()
	ul_mi.material_override = Palette.mat_lamp()
	_ufo_light_ring.add_child(ul_mi)
	_ufo_light_ring.visible = false
	_model_pivot.add_child(_ufo_light_ring)

	_badge_anchor = Node3D.new()
	_badge_anchor.name = "BadgeAnchor"
	_model_pivot.add_child(_badge_anchor)


func setup_embedded(vid: String) -> void:
	# Mode tertanam di dalam Vehicle3D: ikut antrean jalan (+Z depan) atau sungai untuk V12 (+X depan)!
	_ensure_structure()
	_kill_tweens()
	is_embedded = true
	vehicle_id = vid
	is_active = true
	is_serving = false
	is_departing = false
	_arrived = true
	_anim_t = 0.0

	_body_mi.mesh = _build_body_mesh(vid)
	var g_mesh: ArrayMesh = _build_glass_mesh(vid)
	_glass_mi.mesh = g_mesh
	_glass_mi.visible = g_mesh != null

	_model_pivot.rotation_degrees = Vector3.ZERO
	_rail_node.rotation_degrees = Vector3.ZERO
	_shadow_mi.visible = false

	match vid:
		"V08":
			# Menghadap +Z (sejajar jalur antrean) & dipusatkan tepat di tengah slot 1.84 m
			_model_pivot.position = Vector3(0.24, 0.0, 0.0)
			_model_pivot.scale = Vector3(0.74, 0.80, 0.78)
			rotation_degrees = Vector3(0.0, -90.0, 0.0)
			_rail_node.position = Vector3(0.24, 0.0, 0.0)
			_rail_node.scale = Vector3(0.74, 1.0, 0.78)
			_rail_node.visible = true
		"V09":
			# Helikopter melayang di atas slot jalan (+Z depan) dengan rotor aman tak menabrak mobil sebelah
			_model_pivot.position = Vector3(0.0, 0.66, 0.0)
			_model_pivot.scale = Vector3(0.84, 0.84, 0.84)
			rotation_degrees = Vector3(0.0, -90.0, 0.0)
			_rail_node.visible = false
		"V10":
			# Drone melayang di atas slot jalan (+Z depan) dengan dus COD menggantung jelas!
			_model_pivot.position = Vector3(0.0, 0.68, 0.0)
			_model_pivot.scale = Vector3(0.92, 0.92, 0.92)
			rotation_degrees = Vector3(0.0, -90.0, 0.0)
			_rail_node.visible = false
		"V11":
			# Pesawat baling-baling mini melaju di jalan aspal dengan roda menapak mulus (y=0.225)!
			_model_pivot.position = Vector3(0.0, 0.21, 0.0)
			_model_pivot.scale = Vector3(0.84, 0.84, 0.84)
			rotation_degrees = Vector3(0.0, -90.0, 0.0)
			_rail_node.visible = false
		"V12":
			# Kapal laut di sungai belakang toko (menghadap kanan sepanjang arus sungai!)
			_model_pivot.position = Vector3.ZERO
			_model_pivot.scale = Vector3(0.92, 0.86, 0.92)
			rotation_degrees = Vector3.ZERO
			_rail_node.visible = false
		"V13":
			# Tank mini militer lucu di jalan aspal
			_model_pivot.position = Vector3(0.0, 0.0, 0.0)
			_model_pivot.scale = Vector3(0.84, 0.86, 0.84)
			rotation_degrees = Vector3(0.0, -90.0, 0.0)
			_rail_node.visible = false
		"V14":
			# Buldozer kuning bantet dengan sekop depan baja
			_model_pivot.position = Vector3(0.0, 0.0, 0.0)
			_model_pivot.scale = Vector3(0.82, 0.84, 0.84)
			rotation_degrees = Vector3(0.0, -90.0, 0.0)
			_rail_node.visible = false
		"V15":
			# Forklift oranye mungil dengan palet kayu & ban cadangan
			_model_pivot.position = Vector3(0.0, 0.0, 0.0)
			_model_pivot.scale = Vector3(0.84, 0.84, 0.84)
			rotation_degrees = Vector3(0.0, -90.0, 0.0)
			_rail_node.visible = false
		"V16":
			# Gerobak sorong bangunan + kuli proyek chibi mendorong dari belakang!
			_model_pivot.position = Vector3(0.0, 0.0, 0.0)
			_model_pivot.scale = Vector3(0.90, 0.90, 0.90)
			rotation_degrees = Vector3(0.0, -90.0, 0.0)
			_rail_node.visible = false
		"V17":
			# UFO piring terbang melayang di atas slot antrean jalan!
			_model_pivot.position = Vector3(0.0, 0.68, 0.0)
			_model_pivot.scale = Vector3(0.86, 0.86, 0.86)
			rotation_degrees = Vector3(0.0, -90.0, 0.0)
			_rail_node.visible = false

	_target_local_pos = _model_pivot.position
	_configure_subparts_embedded(vid)
	visible = true
	set_process(true)


func _configure_subparts_embedded(vid: String) -> void:
	_rotor_main.visible = (vid == "V09")
	_rotor_tail.visible = (vid == "V09")
	_prop_nose.visible = (vid == "V11")
	_cod_box_node.visible = (vid == "V10")
	_leak_jet_node.visible = (vid == "V12")
	_dozer_beacon_node.visible = (vid == "V14")
	_fork_pallet_node.visible = (vid == "V15")
	_ufo_light_ring.visible = (vid == "V17")
	for dr: Node3D in _drone_rotors:
		dr.visible = (vid == "V10")
	for tw: Node3D in _train_wheels:
		tw.visible = (vid == "V08")
	for pf: Node3D in _puff_nodes:
		pf.visible = (vid == "V08" or vid == "V12" or vid == "V14")

	if vid == "V09":
		_rotor_main.position = Vector3(0.0, 0.44, 0.0)
		_rotor_tail.position = Vector3(-0.76, 0.14, 0.06)
	elif vid == "V10":
		var rotor_pts: Array[Vector3] = [
			Vector3(-0.34, 0.14, -0.26), Vector3(0.34, 0.14, -0.26),
			Vector3(-0.34, 0.14, 0.26), Vector3(0.34, 0.14, 0.26),
		]
		for i: int in 4:
			_drone_rotors[i].position = rotor_pts[i]
		_cod_box_node.position = Vector3(0.0, -0.25, 0.0)
	elif vid == "V11":
		_prop_nose.position = Vector3(0.68, 0.09, 0.0)
	elif vid == "V08":
		var wx: Array[float] = [0.46, 0.14, -0.18, -0.62, -0.94, -1.26]
		for w_i: int in _train_wheels.size():
			_train_wheels[w_i].position = Vector3(wx[w_i], 0.17, 0.22)
	elif vid == "V12":
		_leak_jet_node.position = Vector3(0.22, 0.20, 0.30)
	elif vid == "V14":
		_dozer_beacon_node.position = Vector3(-0.14, 0.96, 0.0)
	elif vid == "V15":
		_fork_pallet_node.position = Vector3(0.54, 0.22, 0.0)
	elif vid == "V17":
		_ufo_light_ring.position = Vector3(0.0, 0.045, 0.0)


func set_water_leak_visible(show: bool) -> void:
	if _leak_jet_node != null:
		_leak_jet_node.visible = show and (vehicle_id == "V12")


func activate(cfg: Dictionary) -> void:
	_ensure_structure()
	_kill_tweens()

	config = cfg
	vehicle_id = str(cfg.get("id", "V08"))
	patience_max = float(cfg.get("base_patience", 14.0))
	patience_remaining = patience_max
	is_active = true
	is_serving = false
	is_departing = false
	_arrived = false
	_depart_success = false
	_anim_t = 0.0

	_target_local_pos = get_target_local_pos(vehicle_id)
	var spawn_pos: Vector3 = SPAWN_POS_BY_ID.get(vehicle_id, Vector3(-4.0, 2.0, 0.0)) as Vector3
	_model_pivot.position = spawn_pos
	_model_pivot.scale = Vector3(0.92, 0.86, 0.92) if vehicle_id == "V12" else Vector3.ONE
	_model_pivot.rotation_degrees = _rest_rotation_deg(vehicle_id)

	_body_mi.mesh = _build_body_mesh(vehicle_id)
	var g_mesh: ArrayMesh = _build_glass_mesh(vehicle_id)
	_glass_mi.mesh = g_mesh
	_glass_mi.visible = g_mesh != null

	_badge_anchor.position = BADGE_OFFSET_BY_ID.get(vehicle_id, Vector3(0.0, 1.0, 0.0)) as Vector3
	_configure_subparts(vehicle_id)

	visible = true
	set_process(true)

	var arrive_dur: float = 1.05 if vehicle_id in ["V08", "V12"] else 0.85
	var reduced: bool = GameManager != null and GameManager.is_reduced_motion()
	if reduced:
		_model_pivot.position = _target_local_pos
		_arrived = true
	else:
		_move_tween = create_tween()
		var trans_t: Tween.TransitionType = Tween.TRANS_BOUNCE if vehicle_id == "V11" else Tween.TRANS_QUAD
		_move_tween.tween_property(_model_pivot, "position", _target_local_pos, arrive_dur) \
			.set_trans(trans_t).set_ease(Tween.EASE_OUT)
		_move_tween.tween_callback(func() -> void:
			_arrived = true
			play_hit_pop(0.35)
		)


func _rest_rotation_deg(vid: String) -> Vector3:
	match vid:
		"V11":
			# Mendarat miring lucu di atas atap bengkel!
			return Vector3(8.0, -18.0, -9.0)
		"V10":
			return Vector3(6.0, -12.0, 0.0)
		_:
			return Vector3.ZERO


func _configure_subparts(vid: String) -> void:
	_rail_node.visible = (vid == "V08")
	_rotor_main.visible = (vid == "V09")
	_rotor_tail.visible = (vid == "V09")
	_prop_nose.visible = (vid == "V11")
	_cod_box_node.visible = (vid == "V10")
	_leak_jet_node.visible = (vid == "V12")
	_dozer_beacon_node.visible = (vid == "V14")
	_fork_pallet_node.visible = (vid == "V15")
	_ufo_light_ring.visible = (vid == "V17")

	for dr: Node3D in _drone_rotors:
		dr.visible = (vid == "V10")
	for tw: Node3D in _train_wheels:
		tw.visible = (vid == "V08")
	for pf: Node3D in _puff_nodes:
		pf.visible = (vid == "V08" or vid == "V12" or vid == "V14")

	if vid == "V09":
		_rotor_main.position = Vector3(0.0, 0.44, 0.0)
		_rotor_tail.position = Vector3(-0.76, 0.14, 0.06)
		_shadow_mi.mesh = MeshFactory.get_shadow_disc(18, 0.72, 0.36)
		_shadow_mi.position = Vector3(_target_local_pos.x, 0.046, _target_local_pos.z)
		_shadow_mi.visible = true
	elif vid == "V10":
		var rotor_pts: Array[Vector3] = [
			Vector3(-0.34, 0.14, -0.26), Vector3(0.34, 0.14, -0.26),
			Vector3(-0.34, 0.14, 0.26), Vector3(0.34, 0.14, 0.26),
		]
		for i: int in 4:
			_drone_rotors[i].position = rotor_pts[i]
		_cod_box_node.position = Vector3(0.0, -0.25, 0.0)
		_shadow_mi.mesh = MeshFactory.get_shadow_disc(18, 0.42, 0.32)
		_shadow_mi.position = Vector3(_target_local_pos.x, 0.075, _target_local_pos.z)
		_shadow_mi.visible = true
	elif vid == "V11":
		_prop_nose.position = Vector3(0.68, 0.09, 0.0)
		_shadow_mi.visible = false
	elif vid == "V08":
		var wx: Array[float] = [0.46, 0.14, -0.18, -0.62, -0.94, -1.26]
		for w_i: int in _train_wheels.size():
			_train_wheels[w_i].position = Vector3(wx[w_i], 0.17, 0.22)
		_shadow_mi.mesh = MeshFactory.get_shadow_disc(18, 0.72, 0.36)
		_shadow_mi.position = Vector3(_target_local_pos.x - 0.35, 0.038, _target_local_pos.z)
		_shadow_mi.visible = true
	elif vid == "V12":
		_leak_jet_node.position = Vector3(0.22, 0.20, 0.30)
		_shadow_mi.visible = false
	elif vid == "V14":
		_dozer_beacon_node.position = Vector3(-0.14, 0.96, 0.0)
		_shadow_mi.visible = false
	elif vid == "V15":
		_fork_pallet_node.position = Vector3(0.54, 0.22, 0.0)
		_shadow_mi.visible = false
	elif vid == "V17":
		_ufo_light_ring.position = Vector3(0.0, 0.045, 0.0)
		_shadow_mi.mesh = MeshFactory.get_shadow_disc(18, 0.68, 0.36)
		_shadow_mi.position = Vector3(_target_local_pos.x, 0.046, _target_local_pos.z)
		_shadow_mi.visible = true
	else:
		_shadow_mi.visible = false


func begin_depart(success: bool) -> void:
	if not is_active or is_departing:
		return
	_kill_tweens()
	is_serving = false
	is_departing = true
	_depart_success = success
	if success:
		_leak_jet_node.visible = false
		play_hit_pop(0.55)

	var exit_pos: Vector3 = EXIT_POS_BY_ID.get(vehicle_id, Vector3(5.2, 2.0, 0.0)) as Vector3
	var dur: float = 0.95 if vehicle_id in ["V08", "V12"] else 0.78
	_move_tween = create_tween()
	if vehicle_id == "V10" and success:
		_move_tween.set_parallel(true)
		_move_tween.tween_property(_model_pivot, "rotation:z", TAU, 0.55).set_trans(Tween.TRANS_QUAD)
		_move_tween.tween_property(_model_pivot, "position", exit_pos, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_move_tween.chain().tween_callback(deactivate)
	elif vehicle_id == "V11" and success:
		_model_pivot.rotation_degrees = Vector3(4.0, -6.0, 14.0)
		_move_tween.tween_property(_model_pivot, "position", exit_pos, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_move_tween.tween_callback(deactivate)
	else:
		_move_tween.tween_property(_model_pivot, "position", exit_pos, dur).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		_move_tween.tween_callback(deactivate)


func deactivate() -> void:
	_kill_tweens()
	is_active = false
	is_serving = false
	is_departing = false
	_arrived = false
	if _rail_node != null:
		_rail_node.visible = false
	if _shadow_mi != null:
		_shadow_mi.visible = false
	visible = false
	set_process(false)


func _kill_tweens() -> void:
	if _move_tween != null and _move_tween.is_valid():
		_move_tween.kill()
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()


func play_hit_pop(intensity: float = 0.35) -> void:
	if GameManager != null and GameManager.is_reduced_motion():
		return
	if _pop_tween != null and _pop_tween.is_valid():
		_pop_tween.kill()
	_model_pivot.scale = Vector3(1.0 + 0.22 * intensity, 1.0 - 0.18 * intensity, 1.0 + 0.18 * intensity)
	_pop_tween = create_tween()
	_pop_tween.tween_property(_model_pivot, "scale", Vector3.ONE, 0.24) \
		.set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


func is_busy() -> bool:
	return is_active or is_departing


func get_patience_ratio() -> float:
	if patience_max <= 0.0:
		return 0.0
	return clampf(patience_remaining / patience_max, 0.0, 1.0)


func get_badge_world_pos() -> Vector3:
	if _badge_anchor != null and _badge_anchor.is_inside_tree():
		return _badge_anchor.global_position
	return global_position + Vector3(0.0, 1.0, 0.0)


func _process(delta: float) -> void:
	if not visible or not is_active:
		return
	var reduced: bool = GameManager != null and GameManager.is_reduced_motion()
	if not reduced:
		_anim_t += delta

	match vehicle_id:
		"V08":
			if not reduced:
				for w_i: int in _train_wheels.size():
					if is_moving_queue or not _arrived or is_departing:
						_train_wheels[w_i].rotation.z -= delta * 9.0
				_update_puffs(Vector3(0.46, 0.86, 0.0), 0.72, 0.36)
				if _arrived and not is_departing:
					_model_pivot.position.y = _target_local_pos.y + absf(sin(_anim_t * 14.0)) * 0.015
		"V09":
			_rotor_main.rotate_object_local(Vector3.UP, delta * (18.0 if not reduced else 4.0))
			_rotor_tail.rotate_object_local(Vector3.UP, delta * (24.0 if not reduced else 5.0))
			if _arrived and not is_departing and not reduced:
				_model_pivot.position.y = _target_local_pos.y + sin(_anim_t * 3.8) * 0.07
				_model_pivot.rotation_degrees = Vector3(sin(_anim_t * 2.5) * 3.5, 0.0, -4.0 + cos(_anim_t * 3.1) * 4.0)
				if _shadow_mi.visible:
					_shadow_mi.position = Vector3(_model_pivot.position.x, 0.046, _model_pivot.position.z)
					var s_sc: float = 1.0 - (_model_pivot.position.y - _target_local_pos.y) * 0.8
					_shadow_mi.scale = Vector3(s_sc, 1.0, s_sc)
		"V10":
			for i: int in 4:
				var dir_s: float = 1.0 if (i % 2 == 0) else -1.0
				_drone_rotors[i].rotate_object_local(Vector3.UP, delta * 26.0 * dir_s)
			if _arrived and not is_departing and not reduced:
				_model_pivot.position.x = _target_local_pos.x + sin(_anim_t * 2.6) * 0.14
				_model_pivot.position.y = _target_local_pos.y + sin(_anim_t * 5.2) * 0.06
				_model_pivot.rotation_degrees = Vector3(5.0 + sin(_anim_t * 4.0) * 5.0, 0.0, -sin(_anim_t * 2.6) * 9.0)
				_cod_box_node.rotation_degrees = Vector3(0.0, 0.0, sin(_anim_t * 5.8) * 14.0)
				if _shadow_mi.visible:
					_shadow_mi.position = Vector3(_model_pivot.position.x, 0.075, _model_pivot.position.z)
		"V11":
			_prop_nose.rotate_object_local(Vector3.UP, delta * (16.0 if is_serving or is_departing else 6.0))
			if _arrived and not is_departing and not reduced:
				_model_pivot.position.y = _target_local_pos.y + sin(_anim_t * 10.0) * 0.014
				_model_pivot.rotation_degrees = _rest_rotation_deg("V11") + Vector3(0.0, 0.0, sin(_anim_t * 8.5) * 1.8)
		"V12":
			if not reduced:
				_model_pivot.position.y = _target_local_pos.y + sin(_anim_t * 2.3) * 0.025
				_model_pivot.rotation_degrees = Vector3(cos(_anim_t * 1.7) * 2.2, 0.0, sin(_anim_t * 1.9) * 3.8)
				_update_puffs(Vector3(-0.08, 0.90, 0.0), 0.78, 0.42)
				if _leak_jet_node.visible:
					var jt: float = fmod(_anim_t * 2.4, 1.0)
					_leak_jet_node.position = Vector3(0.22 + jt * 0.16, 0.22 + sin(jt * PI) * 0.34, 0.34)
					var js: float = 0.65 + sin(jt * PI) * 0.65
					_leak_jet_node.scale = Vector3(js, js, js)
		"V13":
			if not reduced and _arrived and not is_departing:
				_model_pivot.position.y = _target_local_pos.y + absf(sin(_anim_t * 16.0)) * 0.008
		"V14":
			if not reduced:
				_dozer_beacon_node.rotate_y(delta * 7.5)
				var b_sc: float = 0.92 + absf(sin(_anim_t * 6.0)) * 0.22
				_dozer_beacon_node.scale = Vector3(b_sc, b_sc, b_sc)
				_update_puffs(Vector3(0.24, 0.78, 0.20), 0.56, 0.28)
				if _arrived and not is_departing:
					_model_pivot.position.y = _target_local_pos.y + absf(sin(_anim_t * 15.0)) * 0.009
		"V15":
			if not reduced and _arrived and not is_departing:
				_fork_pallet_node.position.y = 0.22 + sin(_anim_t * 3.8) * 0.032
				_fork_pallet_node.rotation_degrees = Vector3(0.0, 0.0, sin(_anim_t * 5.2) * 3.0)
		"V16":
			if not reduced and _arrived and not is_departing:
				_model_pivot.rotation_degrees = Vector3(0.0, -90.0 if not is_embedded else 0.0, sin(_anim_t * 4.4) * 2.2)
		"V17":
			_ufo_light_ring.rotate_y(delta * (3.6 if not reduced else 1.2))
			if _arrived and not is_departing and not reduced:
				_model_pivot.position.y = _target_local_pos.y + sin(_anim_t * 3.2) * 0.08
				_model_pivot.rotation_degrees = Vector3(sin(_anim_t * 2.1) * 4.0, 0.0, cos(_anim_t * 2.7) * 5.5)


func _update_puffs(origin: Vector3, rise_h: float, drift_back: float) -> void:
	for i: int in _puff_nodes.size():
		var pf: Node3D = _puff_nodes[i]
		var ph: float = fmod(_anim_t * 0.9 + float(i) * 0.333, 1.0)
		pf.position = origin + Vector3(-ph * drift_back, ph * rise_h, sin(ph * TAU + float(i)) * 0.06)
		var sc: float = (0.55 + ph * 1.15) * (1.0 - maxf(0.0, ph - 0.65) * 2.4)
		pf.scale = Vector3.ONE * maxf(0.05, sc)


# --- Builders 3D Prosedural (Budget <= 2000 tris per kendaraan!) ---

static func _build_rail_mesh() -> ArrayMesh:
	return MeshFactory.get_or_build("special_popup_rail_v2", func(b: MeshFactory.MeshBuilder) -> void:
		# Alas rel kayu & baja ringkas tepat di bawah roda kereta agar tidak menabrak kendaraan sebelah di antrean!
		for s_i: int in range(-4, 5):
			var sx: float = float(s_i) * 0.24 - 0.34
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(sx, 0.018, 0.0)), Vector3(0.08, 0.028, 0.54), Palette.CARAMEL)
		for rz: float in [-0.18, 0.18]:
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.34, 0.038, rz)), Vector3(2.26, 0.024, 0.036), Palette.CHROME_WARM)
	)


static func _build_rotor_bar_mesh() -> ArrayMesh:
	return MeshFactory.get_or_build("special_heli_rotor_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_box(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(1.52, 0.024, 0.095), Palette.RUBBER_DARK)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(0.095, 0.024, 1.52), Palette.RUBBER_DARK)
		for sx: float in [-0.66, 0.66]:
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(sx, 0.004, 0.0)), Vector3(0.18, 0.026, 0.10), Palette.ACCENT_GOLD)
		for sz: float in [-0.66, 0.66]:
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.004, sz)), Vector3(0.10, 0.026, 0.18), Palette.ACCENT_GOLD)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, 0.0)), 0.085, 0.095, 0.08, Palette.STEEL_GRAY, 8)
	)


static func _build_drone_prop_mesh() -> ArrayMesh:
	return MeshFactory.get_or_build("special_drone_prop_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_box(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(0.32, 0.016, 0.042), Palette.BUTTER)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(0.042, 0.016, 0.32), Palette.BUTTER)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.012, 0.0)), 0.030, 0.032, 0.028, Palette.TENT_BAJA_RED, 6)
	)


static func _build_train_wheel_mesh() -> ArrayMesh:
	return MeshFactory.get_or_build("special_train_wheel_v1", func(b: MeshFactory.MeshBuilder) -> void:
		var rot_x := Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO)
		b.add_cylinder(rot_x, 0.135, 0.135, 0.055, Palette.RUBBER_DARK, 8)
		b.add_cylinder(rot_x, 0.082, 0.082, 0.068, Palette.TENT_BAJA_RED, 8)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.036)), Vector3(0.045, 0.045, 0.025), Palette.ACCENT_GOLD)
	)


static func _build_cod_box_mesh() -> ArrayMesh:
	return MeshFactory.get_or_build("special_cod_box_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.0)), 0.012, 0.012, 0.18, Palette.DARK_BROWN, 6)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(0.24, 0.18, 0.20), 0.02, Palette.PINE)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.104)), Vector3(0.244, 0.055, 0.012), Palette.TENT_BAJA_RED)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.094, 0.0)), Vector3(0.06, 0.012, 0.206), Palette.FLOUR_WHITE)
	)


static func _build_puff_mesh(col: Color) -> ArrayMesh:
	var key: String = "special_puff_%s" % col.to_html(false)
	return MeshFactory.get_or_build(key, func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3.ZERO), Vector3(0.088, 0.075, 0.088), col)
	)


static func _build_dozer_beacon_mesh() -> ArrayMesh:
	return MeshFactory.get_or_build("special_dozer_beacon_v1", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.0)), 0.048, 0.056, 0.04, Palette.RUBBER_DARK, 8)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.075, 0.0)), 0.044, 0.048, 0.075, Palette.ACCENT_GOLD, 8)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.036, 0.075, 0.0)), Vector3(0.030, 0.055, 0.045), Palette.BUTTER)
	)


static func _build_fork_pallet_mesh() -> ArrayMesh:
	return MeshFactory.get_or_build("special_fork_pallet_v1", func(b: MeshFactory.MeshBuilder) -> void:
		# Palet kayu + kardus cokelat + ban cadangan di atas garpu forklift!
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 0.0)), Vector3(0.42, 0.05, 0.56), 0.012, Palette.PINE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.16, -0.10)), Vector3(0.32, 0.27, 0.28), 0.02, Palette.GOLD_CRUST)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.298, -0.10)), Vector3(0.07, 0.012, 0.284), Palette.FLOUR_WHITE)
		b.add_torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.03, 0.16, 0.14)), 0.075, 0.135, Palette.RUBBER_DARK)
	)


static func _build_ufo_light_ring_mesh() -> ArrayMesh:
	return MeshFactory.get_or_build("special_ufo_lights_v2", func(b: MeshFactory.MeshBuilder) -> void:
		for i: int in 8:
			var ang: float = TAU * float(i) / 8.0
			var lp := Vector3(cos(ang) * 0.56, 0.0, sin(ang) * 0.56)
			var lc: Color = Color("3CE6F2") if (i % 2 == 0) else Color("FF5CAD")
			b.add_sphere(Transform3D(Basis.IDENTITY, lp), Vector3(0.068, 0.052, 0.068), lc)
	)


static func _build_body_mesh(vid: String) -> ArrayMesh:
	var key: String = "special_body_v1_%s" % vid
	return MeshFactory.get_or_build(key, func(b: MeshFactory.MeshBuilder) -> void:
		match vid:
			"V08":
				# Kereta Api Lokal Nyasar (lokomotif imut + gerbong mini + masinis chibi!)
				# Sasis & bemper lokomotif (+X depan)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.16, 0.22, 0.0)), Vector3(0.92, 0.14, 0.48), 0.03, Palette.RUBBER_DARK)
				# Boiler silinder bulat montok + lis emas + lampu besar depan
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.28, 0.42, 0.0)), 0.19, 0.19, 0.56, Palette.TENT_BLUE, 10)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.36, 0.42, 0.0)), 0.198, 0.198, 0.05, Palette.ACCENT_GOLD, 10)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.58, 0.42, 0.0)), 0.095, 0.095, 0.06, Palette.BUTTER, 8)
				# Cerobong asap tinggi gemuk & bel kuningan
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.46, 0.68, 0.0)), 0.088, 0.062, 0.26, Palette.DARK_BROWN, 8)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.46, 0.80, 0.0)), 0.105, 0.088, 0.05, Palette.TENT_BAJA_RED, 8)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.22, 0.64, 0.0)), Vector3(0.055, 0.06, 0.055), Palette.ACCENT_GOLD)
				# Cowcatcher merah depan
				b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, -0.45), Vector3(0.65, 0.18, 0.0)), Vector3(0.18, 0.16, 0.44), 0.02, Palette.TENT_BAJA_RED)
				# Kabin masinis krem-oranye dengan atap merah melengkung
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.52, 0.0)), Vector3(0.42, 0.46, 0.50), 0.04, Palette.TENT_PECEL_ORANGE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.78, 0.0)), Vector3(0.50, 0.09, 0.56), 0.03, Palette.TENT_BAJA_RED)
				# Kepala masinis chibi lucu melongok keluar jendela!
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.12, 0.55, 0.24)), Vector3(0.095, 0.09, 0.095), Palette.SKIN_WARM)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.12, 0.62, 0.24)), Vector3(0.16, 0.05, 0.16), Palette.ENAMEL_NAVY)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.55, 0.33)), Vector3(0.024, 0.028, 0.016), Palette.DARK_BROWN)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.16, 0.55, 0.33)), Vector3(0.024, 0.028, 0.016), Palette.DARK_BROWN)
				# Batang sambung & gerbong penumpang mini di belakang
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.44, 0.22, 0.0)), Vector3(0.24, 0.06, 0.12), Palette.DARK_BROWN)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.94, 0.22, 0.0)), Vector3(0.84, 0.12, 0.46), 0.025, Palette.RUBBER_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.94, 0.48, 0.0)), Vector3(0.80, 0.40, 0.48), 0.04, Palette.FLOUR_WHITE)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.94, 0.36, 0.0)), Vector3(0.82, 0.11, 0.495), Palette.TENT_RETRO_MINT)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.94, 0.72, 0.0)), Vector3(0.86, 0.08, 0.52), 0.03, Palette.GOLD_CRUST)
			"V09":
				# Helikopter Bos (bodi bulat merah-krem montok + ekor kuning + kaki ski + tiang rotor)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.06, 0.05, 0.0)), Vector3(0.82, 0.44, 0.52), 0.14, Palette.TENT_BAJA_RED)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.06, 0.02, 0.0)), Vector3(0.85, 0.10, 0.54), 0.03, Palette.FLOUR_WHITE)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.06, -0.06, 0.0)), Vector3(0.84, 0.05, 0.53), Palette.ACCENT_GOLD)
				# Ekor memanjang + sirip vertikal
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(-0.52, 0.11, 0.0)), 0.055, 0.10, 0.56, Palette.TENT_BAJA_RED, 8)
				b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, 0.25), Vector3(-0.78, 0.22, 0.0)), Vector3(0.20, 0.30, 0.06), 0.02, Palette.ACCENT_GOLD)
				# Tiang rotor atas
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.34, 0.0)), 0.045, 0.055, 0.20, Palette.STEEL_GRAY, 8)
				# Kaki ski pendaratan
				for sz: float in [-0.22, 0.22]:
					b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.04, -0.32, sz)), 0.026, 0.026, 0.90, Palette.DARK_BROWN, 6)
					b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.18, -0.22, sz)), 0.022, 0.022, 0.22, Palette.STEEL_GRAY, 6)
					b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.24, -0.22, sz)), 0.022, 0.022, 0.22, Palette.STEEL_GRAY, 6)
			"V10":
				# Drone Paket COD (bodi bantet + 4 lengan silang + mata LED lucu!)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, 0.0)), Vector3(0.38, 0.18, 0.32), 0.06, Palette.RUBBER_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.14, 0.0)), Vector3(0.32, 0.09, 0.26), 0.04, Palette.FLOUR_WHITE)
				# Mata kamera komedi menghadap depan-kanan (+Z)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.05, 0.165)), Vector3(0.055, 0.055, 0.03), Palette.OJOL_GREEN)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.08, 0.05, 0.165)), Vector3(0.055, 0.055, 0.03), Palette.TENT_BAJA_RED)
				# 4 lengan diagonal + pelindung cincin rotor
				var corners: Array[Vector3] = [
					Vector3(-0.34, 0.08, -0.26), Vector3(0.34, 0.08, -0.26),
					Vector3(-0.34, 0.08, 0.26), Vector3(0.34, 0.08, 0.26),
				]
				for idx: int in 4:
					var c_pos: Vector3 = corners[idx]
					var mid: Vector3 = c_pos * 0.5
					var yaw_arm: float = atan2(c_pos.x, c_pos.z)
					b.add_box(Transform3D(Basis(Vector3.UP, yaw_arm), mid), Vector3(0.05, 0.04, 0.42), Palette.STEEL_GRAY)
					b.add_torus(Transform3D(Basis.IDENTITY, c_pos + Vector3(0.0, 0.06, 0.0)), 0.15, 0.18, Palette.TENT_PECEL_ORANGE)
			"V11":
				# Pesawat Baling-Baling Retro Nyangkut (bodi kuning + garis koral + sayap lebar + pilot berkacamata!)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.09, 0.0)), Vector3(1.16, 0.28, 0.30), 0.10, Palette.TRUK_YELLOW)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.56, 0.09, 0.0)), Vector3(0.20, 0.26, 0.26), 0.07, Palette.TENT_BAJA_RED)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.02, 0.09, 0.0)), Vector3(0.92, 0.07, 0.315), Palette.TENT_BAJA_RED)
				# Sayap lebar bulat empuk
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.14, 0.07, 0.0)), Vector3(0.38, 0.06, 1.48), 0.025, Palette.FLOUR_WHITE)
				for sz: float in [-0.52, 0.52]:
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.14, 0.105, sz)), Vector3(0.34, 0.015, 0.14), Palette.TENT_BAJA_RED)
				# Ekor vertikal & horizontal
				b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, 0.22), Vector3(-0.56, 0.28, 0.0)), Vector3(0.26, 0.30, 0.06), 0.02, Palette.TENT_BAJA_RED)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.56, 0.16, 0.0)), Vector3(0.20, 0.05, 0.56), 0.018, Palette.FLOUR_WHITE)
				# Roda pendaratan gemuk
				for sz: float in [-0.20, 0.20]:
					b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.24, -0.14, sz)), 0.095, 0.095, 0.06, Palette.RUBBER_DARK, 8)
					b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.24, -0.14, sz)), 0.045, 0.045, 0.072, Palette.ACCENT_GOLD, 6)
				# Pilot chibi bertopi penerbang & kacamata!
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.29, 0.0)), Vector3(0.11, 0.11, 0.11), Palette.SKIN_WARM)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.09, 0.33, 0.0)), Vector3(0.12, 0.09, 0.12), Palette.CARAMEL)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.02, 0.31, 0.0)), Vector3(0.04, 0.05, 0.16), Palette.CHROME_WARM)
			"V12":
				# Kapal Laut Nyasar di sungai belakang toko (lambung merah-biru-putih + cerobong + pelampung!)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.09, 0.0)), Vector3(1.52, 0.20, 0.56), 0.06, Palette.TENT_BAJA_RED)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.27, 0.0)), Vector3(1.58, 0.24, 0.60), 0.06, Palette.ENAMEL_NAVY)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.40, 0.0)), Vector3(1.62, 0.05, 0.62), 0.015, Palette.FLOUR_WHITE)
				# Haluan depan (+X) membulat gagah
				b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, -0.35), Vector3(0.76, 0.25, 0.0)), Vector3(0.32, 0.34, 0.44), 0.06, Palette.ENAMEL_NAVY)
				# Kabin tingkat & ruang kemudi kapten
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.54, 0.0)), Vector3(0.84, 0.26, 0.48), 0.04, Palette.FLOUR_WHITE)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.04, 0.72, 0.0)), Vector3(0.46, 0.16, 0.40), 0.03, Palette.FLOUR_WHITE)
				# Cerobong besar belang merah-kuning khas kapal penumpang
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.22, 0.80, 0.0)), 0.095, 0.11, 0.32, Palette.TENT_BAJA_RED, 8)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.22, 0.88, 0.0)), 0.102, 0.102, 0.075, Palette.ACCENT_GOLD, 8)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.22, 0.96, 0.0)), 0.098, 0.098, 0.055, Palette.RUBBER_DARK, 8)
				# Jendela bulat emas (portholes) & ban pelampung merah-putih lucu di lambung menghadap kamera!
				for px: float in [-0.46, -0.18, 0.10, 0.42]:
					b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(px, 0.29, 0.305)), 0.048, 0.048, 0.025, Palette.ACCENT_GOLD, 6)
				b.add_torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.24, 0.22, 0.315)), 0.05, 0.095, Palette.TENT_BAJA_RED)
				# Buih ombak putih di sekeliling lambung kapal
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.015, 0.34)), Vector3(1.66, 0.016, 0.12), Color("EBF9FA"))
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.84, 0.020, 0.0)), Vector3(0.26, 0.016, 0.48), Color("EBF9FA"))
			"V13":
				# Tank Nyasar chibi (hijau zaitun + rantai + turet bulat + meriam disumbat gabus merah!)
				var olive := Color("5E7A4A")
				var olive_dark := Color("3F5432")
				var rot_x := Basis(Vector3.RIGHT, PI * 0.5)
				for sz: float in [-0.30, 0.30]:
					b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.145, sz)), Vector3(1.18, 0.28, 0.20), 0.08, Palette.RUBBER_DARK)
					for wx: float in [-0.38, -0.13, 0.13, 0.38]:
						b.add_cylinder(Transform3D(rot_x, Vector3(wx, 0.125, sz)), 0.095, 0.095, 0.22, olive_dark, 8)
						b.add_cylinder(Transform3D(rot_x, Vector3(wx, 0.125, sz)), 0.045, 0.045, 0.235, Palette.STEEL_GRAY, 6)
				# Lambung tank + fender + lampu depan kuning
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.28, 0.0)), Vector3(1.14, 0.22, 0.62), 0.05, olive)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.38, 0.0)), Vector3(1.06, 0.08, 0.52), 0.02, olive_dark)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.58, 0.30, 0.18)), 0.052, 0.052, 0.05, Palette.BUTTER, 8)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.58, 0.30, -0.18)), 0.052, 0.052, 0.05, Palette.BUTTER, 8)
				# Turet gendut + bintang kuning samping
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.04, 0.54, 0.0)), Vector3(0.62, 0.26, 0.50), 0.08, olive)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.04, 0.54, 0.258)), Vector3(0.11, 0.11, 0.018), Palette.ACCENT_GOLD)
				# Meriam pendek + gabus merah komedi di moncong!
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.46, 0.54, 0.0)), 0.068, 0.058, 0.44, olive_dark, 8)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.69, 0.54, 0.0)), 0.072, 0.082, 0.10, Palette.TENT_BAJA_RED, 8)
				# Komandan tank chibi berhelm melongok di palka!
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(-0.10, 0.69, 0.0)), 0.14, 0.14, 0.06, olive_dark, 8)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.10, 0.78, 0.02)), Vector3(0.10, 0.095, 0.10), Palette.SKIN_WARM)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.10, 0.83, 0.02)), Vector3(0.115, 0.075, 0.115), olive_dark)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.05, 0.78, 0.108)), Vector3(0.024, 0.024, 0.016), Palette.DARK_BROWN)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.78, 0.108)), Vector3(0.024, 0.024, 0.016), Palette.DARK_BROWN)
			"V14":
				# Buldozer Ngamuk (kuning proyek + rantai hitam + sekop baja lengkung + kabin rangka!)
				var rot_x := Basis(Vector3.RIGHT, PI * 0.5)
				for sz: float in [-0.30, 0.30]:
					b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.06, 0.135, sz)), Vector3(0.98, 0.27, 0.20), 0.08, Palette.RUBBER_DARK)
					for wx: float in [-0.34, -0.06, 0.22]:
						b.add_cylinder(Transform3D(rot_x, Vector3(wx, 0.125, sz)), 0.085, 0.085, 0.22, Palette.TRUK_YELLOW, 8)
				# Bodi kap mesin kuning & strip bahaya hitam
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.04, 0.36, 0.0)), Vector3(0.88, 0.32, 0.54), 0.05, Palette.TRUK_YELLOW)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.34, 0.32, 0.0)), Vector3(0.18, 0.12, 0.56), Palette.RUBBER_DARK)
				# Kabin belakang & atap kuning
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.68, 0.0)), Vector3(0.46, 0.38, 0.48), 0.04, Palette.RUBBER_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.14, 0.90, 0.0)), Vector3(0.54, 0.08, 0.54), 0.025, Palette.TRUK_YELLOW)
				# Pipa knalpot tegak
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.24, 0.66, 0.20)), 0.036, 0.040, 0.28, Palette.STEEL_GRAY, 8)
				# Lengan hidrolik + sekop depan baja raksasa melengkung!
				for sz: float in [-0.28, 0.28]:
					b.add_box(Transform3D(Basis(Vector3.FORWARD, -0.18), Vector3(0.38, 0.22, sz)), Vector3(0.52, 0.08, 0.07), Palette.TRUK_YELLOW)
				b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, 0.22), Vector3(0.68, 0.26, 0.0)), Vector3(0.14, 0.48, 0.96), 0.04, Palette.STEEL_GRAY)
				b.add_box(Transform3D(Basis(Vector3.FORWARD, 0.22), Vector3(0.75, 0.10, 0.0)), Vector3(0.06, 0.08, 0.98), Palette.ACCENT_GOLD)
			"V15":
				# Forklift Oleng (oranye safety + pemberat belakang + rangka pelindung + tiang mast!)
				var orange := Color("EA6A2B")
				var rot_x := Basis(Vector3.RIGHT, PI * 0.5)
				for sz: float in [-0.25, 0.25]:
					b.add_cylinder(Transform3D(rot_x, Vector3(0.20, 0.14, sz)), 0.14, 0.14, 0.09, Palette.RUBBER_DARK, 10)
					b.add_cylinder(Transform3D(rot_x, Vector3(0.20, 0.14, sz)), 0.07, 0.07, 0.10, Palette.ACCENT_GOLD, 6)
					b.add_cylinder(Transform3D(rot_x, Vector3(-0.30, 0.11, sz)), 0.11, 0.11, 0.09, Palette.RUBBER_DARK, 8)
					b.add_cylinder(Transform3D(rot_x, Vector3(-0.30, 0.11, sz)), 0.055, 0.055, 0.10, Palette.ACCENT_GOLD, 6)
				# Bodi kotak & pemberat belakang bundar
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.29, 0.0)), Vector3(0.76, 0.26, 0.48), 0.05, orange)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.40, 0.36, 0.0)), Vector3(0.26, 0.34, 0.50), 0.08, Palette.RUBBER_DARK)
				# Rangka pelindung atas (4 tiang + atap jeruji)
				for sx: float in [-0.28, 0.18]:
					for sz: float in [-0.20, 0.20]:
						b.add_box(Transform3D(Basis.IDENTITY, Vector3(sx, 0.62, sz)), Vector3(0.045, 0.48, 0.045), Palette.RUBBER_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.05, 0.88, 0.0)), Vector3(0.54, 0.05, 0.48), 0.015, Palette.RUBBER_DARK)
				# Kursi sopir & kepala sopir berhelm kuning!
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.62, 0.0)), Vector3(0.10, 0.095, 0.10), Palette.SKIN_WARM)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.67, 0.0)), Vector3(0.115, 0.075, 0.115), Palette.ACCENT_GOLD)
				# Tiang mast baja depan & garpu L
				for sz: float in [-0.15, 0.15]:
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.32, 0.54, sz)), Vector3(0.06, 0.88, 0.055), Palette.STEEL_GRAY)
					b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.56, 0.14, sz)), Vector3(0.46, 0.04, 0.06), Palette.RUBBER_DARK)
			"V16":
				# Gerobak Sorong bangunan (bak berlapis + semen + kerucut mini) DIDORONG pekerja proyek chibi!
				var tray_col := Color("C96B35")
				var tray_dark := Color("9E4E21")
				var rot_x := Basis(Vector3.RIGHT, PI * 0.5)
				# 1. Roda depan gemuk + velg kuning menapak aspal (y=0.0)
				b.add_cylinder(Transform3D(rot_x, Vector3(0.56, 0.18, 0.0)), 0.18, 0.18, 0.11, Palette.RUBBER_DARK, 12)
				b.add_cylinder(Transform3D(rot_x, Vector3(0.56, 0.18, 0.0)), 0.09, 0.09, 0.125, Palette.ACCENT_GOLD, 8)
				# 2. Rangka besi, kaki penyangga terangkat, & gagang kayu dipegang pekerja
				for sz: float in [-0.19, 0.19]:
					b.add_box(Transform3D(Basis(Vector3.FORWARD, -0.10), Vector3(0.14, 0.29, sz)), Vector3(0.94, 0.044, 0.044), Palette.STEEL_GRAY)
					b.add_box(Transform3D(Basis(Vector3.FORWARD, 0.42), Vector3(0.46, 0.24, sz * 0.52)), Vector3(0.04, 0.22, 0.04), Palette.STEEL_GRAY)
					b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5 - 0.10), Vector3(-0.34, 0.37, sz)), 0.036, 0.036, 0.22, Palette.PINE, 8)
					b.add_box(Transform3D(Basis(Vector3.FORWARD, 0.18), Vector3(-0.08, 0.20, sz)), Vector3(0.042, 0.21, 0.042), Palette.STEEL_GRAY)
				# 3. Bak baja 2 tingkat (mangkuk bawah lebih kecil + bibir atas lebar khas gerobak cor!)
				b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, -0.10), Vector3(0.22, 0.37, 0.0)), Vector3(0.58, 0.16, 0.40), 0.05, tray_dark)
				b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, -0.10), Vector3(0.22, 0.47, 0.0)), Vector3(0.76, 0.14, 0.50), 0.05, tray_col)
				b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, -0.32), Vector3(0.56, 0.51, 0.0)), Vector3(0.14, 0.18, 0.44), 0.03, tray_col)
				# Gundukan cor semen + kerucut mini (ujung runcing ke atas!) + sendok semen
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.20, 0.56, 0.0)), Vector3(0.29, 0.14, 0.21), Palette.STEEL_GRAY)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -0.12), Vector3(0.30, 0.69, 0.06)), 0.022, 0.080, 0.20, Palette.TENT_PECEL_ORANGE, 8)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -0.12), Vector3(0.30, 0.66, 0.06)), 0.048, 0.062, 0.042, Palette.FLOUR_WHITE, 8)
				b.add_box(Transform3D(Basis(Vector3.FORWARD, -0.45), Vector3(0.02, 0.63, -0.06)), Vector3(0.14, 0.02, 0.08), Palette.CHROME_WARM)
				# 4. Pekerja Proyek Chibi (helm kuning, rompi oranye reflektif, mendorong gagang!)
				# Sepatu & kaki langkah mendorong
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.56, 0.045, 0.09)), Vector3(0.15, 0.08, 0.10), 0.025, Palette.RUBBER_DARK)
				b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.70, 0.045, -0.09)), Vector3(0.15, 0.08, 0.10), 0.025, Palette.RUBBER_DARK)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, -0.16), Vector3(-0.58, 0.16, 0.09)), 0.052, 0.048, 0.20, Palette.DENIM_BLUE, 6)
				b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, 0.18), Vector3(-0.68, 0.16, -0.09)), 0.052, 0.048, 0.20, Palette.DENIM_BLUE, 6)
				# Badan + rompi proyek oranye + garis reflektif kuning
				b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, -0.16), Vector3(-0.60, 0.37, 0.0)), Vector3(0.22, 0.28, 0.28), 0.06, Palette.TENT_PECEL_ORANGE)
				b.add_box(Transform3D(Basis(Vector3.FORWARD, -0.16), Vector3(-0.60, 0.35, 0.0)), Vector3(0.23, 0.055, 0.29), Palette.ACCENT_GOLD)
				# Lengan kiri & kanan memegang kedua gagang gerobak!
				for sz: float in [-0.17, 0.17]:
					b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5 - 0.18), Vector3(-0.47, 0.41, sz)), 0.044, 0.040, 0.26, Palette.FLOUR_WHITE, 6)
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.34, 0.38, sz)), Vector3(0.050, 0.048, 0.048), Palette.SKIN_WARM)
				# Kepala chibi + mata + helm proyek kuning berlidah depan
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.55, 0.61, 0.0)), Vector3(0.135, 0.130, 0.135), Palette.SKIN_WARM)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.43, 0.60, 0.055)), Vector3(0.02, 0.032, 0.024), Palette.DARK_BROWN)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.43, 0.60, -0.055)), Vector3(0.02, 0.032, 0.024), Palette.DARK_BROWN)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.56, 0.68, 0.0)), Vector3(0.148, 0.095, 0.148), Palette.ACCENT_GOLD)
				b.add_rounded_slab(Transform3D(Basis(Vector3.FORWARD, -0.10), Vector3(-0.46, 0.67, 0.0)), Vector3(0.14, 0.028, 0.19), 0.01, Palette.ACCENT_GOLD)
			"V17":
				# UFO Nyasar chibi (piring slate metalik + alas ungu neon + alien hijau imut bermata besar!)
				var ufo_purple := Color("5D48CC")
				var ufo_slate := Color("6E7C91")
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.06, 0.0)), 0.56, 0.36, 0.14, ufo_purple, 14)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.03, 0.0)), 0.64, 0.44, 0.11, ufo_slate, 14)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.085, 0.0)), 0.46, 0.38, 0.04, ufo_purple, 14)
				b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, -0.14, 0.0)), 0.20, 0.26, 0.06, Color("3CE6F2"), 10)
				# Alien hijau chibi duduk di kokpit kaca!
				var alien_g := Color("6CE072")
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.20, 0.0)), Vector3(0.16, 0.18, 0.15), alien_g)
				# Mata oval hitam lucu menghadap depan-kamera (+X, +Z)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.10, 0.22, 0.08)), Vector3(0.042, 0.065, 0.038), Palette.RUBBER_DARK)
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.10, 0.22, -0.08)), Vector3(0.042, 0.065, 0.038), Palette.RUBBER_DARK)
				# Antena ganda imut
				for sz: float in [-0.09, 0.09]:
					b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, sz * 2.5), Vector3(0.0, 0.38, sz)), 0.014, 0.010, 0.16, alien_g, 6)
					b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.46, sz * 1.45)), Vector3(0.034, 0.034, 0.034), Color("FF70B8"))
	)


static func _build_glass_mesh(vid: String) -> ArrayMesh:
	if vid in ["V08", "V10", "V11", "V13", "V14", "V15", "V16"]:
		return null
	var key: String = "special_glass_v1_%s" % vid
	return MeshFactory.get_or_build(key, func(b: MeshFactory.MeshBuilder) -> void:
		match vid:
			"V09":
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.32, 0.10, 0.0)), Vector3(0.22, 0.16, 0.23), Palette.GLASS_TINT)
			"V12":
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.04, 0.72, 0.205)), Vector3(0.36, 0.08, 0.02), Palette.GLASS_TINT)
				b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.195, 0.72, 0.0)), Vector3(0.02, 0.08, 0.28), Palette.GLASS_TINT)
			"V17":
				b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.18, 0.0)), Vector3(0.32, 0.28, 0.32), Color(0.38, 0.90, 0.98, 0.40))
	)
