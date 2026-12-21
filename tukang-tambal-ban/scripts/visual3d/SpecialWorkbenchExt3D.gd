extends Node3D

## SpecialWorkbenchExt3D: 10 diorama close-up 3D UNIK untuk V13..V17 (bebas pengulangan mekanik V08..V12!).
## - V13 Tank:     tank_belt (drag-snap rantai)  & tank_cork (tarik gabus meriam ke kanan)
## - V14 Buldozer: dozer_mud (gosok lumpur sekop) & dozer_rocks (lempar/sentil batu)
## - V15 Forklift: fork_stack (jatuhkan 2 kardus) & fork_crank (putar roda kerek melingkar)
## - V16 Gerobak:  barrow_nails (cabut paku atas) & barrow_toss (ketapel karung semen)
## - V17 UFO:      ufo_wires (sambung kabel neon) & ufo_simon (ikuti pola cahaya alien)

const EXT_KINDS: Array[String] = [
	"tank_belt", "tank_cork",
	"dozer_mud", "dozer_rocks",
	"fork_stack", "fork_crank",
	"barrow_nails", "barrow_toss",
	"ufo_wires", "ufo_simon",
]

const BELT_SLOT_POS: Array[Vector3] = [Vector3(-0.16, 0.13, -0.06), Vector3(0.16, 0.13, -0.06)]
const BELT_START_POS: Array[Vector3] = [Vector3(-0.30, 0.11, 0.21), Vector3(0.30, 0.11, 0.21)]
const MUD_POS: Array[Vector3] = [
	Vector3(-0.34, 0.19, -0.02),
	Vector3(-0.17, 0.17, 0.06),
	Vector3(0.0, 0.19, -0.01),
	Vector3(0.17, 0.17, 0.06),
	Vector3(0.34, 0.19, -0.02),
]
const ROCK_POS: Array[Vector3] = [
	Vector3(-0.30, 0.11, 0.14),
	Vector3(0.0, 0.11, 0.17),
	Vector3(0.30, 0.11, 0.14),
]
const NAIL_POS: Array[Vector3] = [
	Vector3(-0.24, 0.16, 0.10),
	Vector3(0.0, 0.16, 0.17),
	Vector3(0.24, 0.16, 0.10),
]
const WIRE_LEFT_POS: Array[Vector3] = [Vector3(-0.34, 0.11, -0.05), Vector3(-0.34, 0.11, 0.15)]
const WIRE_RIGHT_POS: Array[Vector3] = [Vector3(0.34, 0.11, 0.15), Vector3(0.34, 0.11, -0.05)] # crossed!
const WIRE_COLORS: Array[Color] = [Color("3CE6F2"), Color("FF5CAD")]
const SIMON_POS: Array[Vector3] = [Vector3(-0.28, 0.12, 0.02), Vector3(0.0, 0.12, -0.06), Vector3(0.28, 0.12, 0.02)]
const SIMON_COLORS: Array[Color] = [Color("3CE6F2"), Color("FF5CAD"), Color("5CE67A")]

var camera: Camera3D = null
var spark_cb: Callable = Callable()
var _active_kind: String = ""
var _anim_t: float = 0.0
var _error_shake: float = 0.0
var _groups: Dictionary[String, Node3D] = {}

# --- tank_belt ---
var _tb_links: Array[Node3D] = []
var _tb_slots: Array[MeshInstance3D] = []
var _tb_ghost: MeshInstance3D = null
var _tb_placed: Array[bool] = [false, false]
var _tb_drag_idx: int = -1

# --- tank_cork ---
var _tc_turret: Node3D = null
var _tc_cork: Node3D = null
var _tc_chevs: Array[MeshInstance3D] = []
var _tc_ghost: MeshInstance3D = null
var _tc_pull: float = 0.0
var _tc_popped: bool = false
var _tc_pop_t: float = 0.0

# --- dozer_mud ---
var _dm_globs: Array[Node3D] = []
var _dm_cleaned: Array[bool] = [false, false, false, false, false]
var _dm_sponge: Node3D = null
var _dm_scrubbing: bool = false

# --- dozer_rocks ---
var _dr_rocks: Array[Node3D] = []
var _dr_rings: Array[MeshInstance3D] = []
var _dr_arrows: Array[MeshInstance3D] = []
var _dr_gone: Array[bool] = [false, false, false]
var _dr_vel: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
var _dr_fly: Array[bool] = [false, false, false]

# --- fork_stack ---
var _fs_pallet: Node3D = null
var _fs_target_ring: MeshInstance3D = null
var _fs_sway_crate: Node3D = null
var _fs_cable: MeshInstance3D = null
var _fs_drop_shadow: MeshInstance3D = null
var _fs_stacked: Array[MeshInstance3D] = []
var _fs_crate_x: float = 0.0
var _fs_drop_active: bool = false
var _fs_drop_y: float = 0.34
var _fs_drop_x: float = 0.0
var _fs_stacked_count: int = 0
var _fs_miss_active: bool = false
var _fs_miss_t: float = 0.0
var _fs_miss_dir: float = 1.0

# --- fork_crank ---
var _fc_pallet: Node3D = null
var _fc_wheel: Node3D = null
var _fc_orbit_ring: Node3D = null
var _fc_pct: float = 0.0
var _fc_angle: float = 0.0

# --- barrow_nails ---
var _bn_nails: Array[Node3D] = []
var _bn_rings: Array[MeshInstance3D] = []
var _bn_arrows: Array[MeshInstance3D] = []
var _bn_pull: Array[float] = [0.0, 0.0, 0.0]
var _bn_pulled: Array[bool] = [false, false, false]
var _bn_pop_t: Array[float] = [0.0, 0.0, 0.0]

# --- barrow_toss ---
var _bt_tray: Node3D = null
var _bt_sack: Node3D = null
var _bt_dots: Array[MeshInstance3D] = []
var _bt_chevs: Array[MeshInstance3D] = []
var _bt_ghost: MeshInstance3D = null
var _bt_tray_x: float = 0.0
var _bt_aiming: bool = false
var _bt_launch_vel: Vector3 = Vector3.ZERO
var _bt_flying: bool = false
var _bt_fly_t: float = 0.0
var _bt_fly_start: Vector3 = Vector3.ZERO
var _bt_fly_target: Vector3 = Vector3.ZERO
var _bt_fly_hit: bool = false

# --- ufo_wires ---
var _uw_left: Array[MeshInstance3D] = []
var _uw_right: Array[MeshInstance3D] = []
var _uw_wires_done: Array[MeshInstance3D] = []
var _uw_live_wire: MeshInstance3D = null
var _uw_bead: MeshInstance3D = null
var _uw_connected: Array[bool] = [false, false]
var _uw_drag_idx: int = -1
var _uw_drag_world: Vector3 = Vector3.ZERO

# --- ufo_simon ---
var _us_domes: Array[MeshInstance3D] = []
var _us_bases: Array[MeshInstance3D] = []
var _us_pips: Array[MeshInstance3D] = []
var _us_flash_idx: int = -1
var _us_flash_t: float = 0.0
var _us_input_count: int = 0


static func is_ext_kind(kind: String) -> bool:
	return kind in EXT_KINDS


func build_all() -> void:
	if not _groups.is_empty():
		return
	_build_tank_belt()
	_build_tank_cork()
	_build_dozer_mud()
	_build_dozer_rocks()
	_build_fork_stack()
	_build_fork_crank()
	_build_barrow_nails()
	_build_barrow_toss()
	_build_ufo_wires()
	_build_ufo_simon()
	hide_all()


func hide_all() -> void:
	_active_kind = ""
	for k: String in _groups.keys():
		(_groups[k] as Node3D).visible = false


func setup_stage(kind: String) -> void:
	hide_all()
	_active_kind = kind
	_anim_t = 0.0
	_error_shake = 0.0
	if _groups.has(kind):
		(_groups[kind] as Node3D).visible = true
	match kind:
		"tank_belt":
			_tb_placed = [false, false]
			_tb_drag_idx = -1
			for i: int in 2:
				_tb_links[i].position = BELT_START_POS[i]
				_tb_links[i].scale = Vector3.ONE
		"tank_cork":
			_tc_pull = 0.0
			_tc_popped = false
			_tc_pop_t = 0.0
			_tc_cork.position = Vector3(0.44, 0.02, 0.0)
			_tc_cork.rotation_degrees = Vector3.ZERO
		"dozer_mud":
			_dm_cleaned = [false, false, false, false, false]
			_dm_scrubbing = false
			for i: int in 5:
				_dm_globs[i].visible = true
				_dm_globs[i].scale = Vector3.ONE
		"dozer_rocks":
			_dr_gone = [false, false, false]
			_dr_fly = [false, false, false]
			_dr_vel = [Vector3.ZERO, Vector3.ZERO, Vector3.ZERO]
			for i: int in 3:
				_dr_rocks[i].position = ROCK_POS[i]
				_dr_rocks[i].rotation_degrees = Vector3.ZERO
				_dr_rocks[i].visible = true
				_dr_rings[i].visible = true
				_dr_arrows[i].visible = true
		"fork_stack":
			_fs_crate_x = 0.0
			_fs_drop_active = false
			_fs_stacked_count = 0
			_fs_miss_active = false
			_fs_miss_t = 0.0
			for st: MeshInstance3D in _fs_stacked:
				st.visible = false
			_fs_sway_crate.visible = true
			_fs_cable.visible = true
			_fs_drop_shadow.visible = true
		"fork_crank":
			_fc_pct = 0.0
			_fc_angle = 0.0
		"barrow_nails":
			_bn_pull = [0.0, 0.0, 0.0]
			_bn_pulled = [false, false, false]
			_bn_pop_t = [0.0, 0.0, 0.0]
			for i: int in 3:
				_bn_nails[i].position = NAIL_POS[i]
				_bn_nails[i].rotation_degrees = Vector3(0.0, 0.0, -14.0 if i == 0 else (12.0 if i == 2 else 6.0))
				_bn_nails[i].visible = true
				_bn_rings[i].visible = true
				_bn_arrows[i].visible = true
		"barrow_toss":
			_bt_tray_x = 0.0
			_bt_aiming = false
			_bt_flying = false
			_bt_sack.position = Vector3(0.0, 0.09, 0.24)
			_bt_sack.visible = true
			for d: MeshInstance3D in _bt_dots:
				d.visible = false
		"ufo_wires":
			_uw_connected = [false, false]
			_uw_drag_idx = -1
			_uw_live_wire.visible = false
			for w: MeshInstance3D in _uw_wires_done:
				w.visible = false
		"ufo_simon":
			_us_flash_idx = -1
			_us_flash_t = 0.0
			_us_input_count = 0
			for i: int in 3:
				_us_domes[i].position.y = 0.045
				var mat: StandardMaterial3D = _us_domes[i].material_override as StandardMaterial3D
				if mat != null:
					mat.emission_enabled = false
				_us_pips[i].material_override = Palette.mat_matte()


func trigger_error_shake() -> void:
	_error_shake = 0.28


func _emit_spark(pos: Vector3) -> void:
	if spark_cb.is_valid():
		spark_cb.call(pos)


func _make_group(n: String, key: String) -> Node3D:
	var g := Node3D.new()
	g.name = n
	g.visible = false
	add_child(g)
	_groups[key] = g
	return g


func _make_ring(key: String, ir: float, orad: float, col: Color) -> ArrayMesh:
	return MeshFactory.get_or_build(key, func(b: MeshFactory.MeshBuilder) -> void:
		b.add_torus(Transform3D.IDENTITY, ir, orad, col)
	)


func _make_arrow(key: String, col: Color, dir_mode: String = "up") -> ArrayMesh:
	return MeshFactory.get_or_build(key + "_v2", func(b: MeshFactory.MeshBuilder) -> void:
		var basis := Basis.IDENTITY
		if dir_mode == "down":
			basis = Basis(Vector3.RIGHT, PI)
		elif dir_mode == "front":
			basis = Basis(Vector3.RIGHT, PI * 0.5)
		elif dir_mode == "right":
			basis = Basis(Vector3.BACK, -PI * 0.5)
		elif dir_mode == "left":
			basis = Basis(Vector3.BACK, PI * 0.5)
		b.add_cylinder(Transform3D(basis, Vector3.ZERO), 0.004, 0.046, 0.068, col, 8)
		b.add_cylinder(Transform3D(basis, basis * Vector3(0.0, -0.058, 0.0)), 0.022, 0.022, 0.058, col, 8)
	)


func _screen_pos(n: Node3D, off: Vector3 = Vector3.ZERO) -> Vector2:
	if camera == null or n == null:
		return Vector2.ZERO
	return camera.unproject_position(n.global_position + off)


# =============================================================================
# PUBLIC GETTERS & STATE SETTERS FOR OVERLAY
# =============================================================================

func get_belt_link_screen_pos(i: int) -> Vector2:
	return _screen_pos(_tb_links[i], Vector3(0.0, 0.04, 0.0))

func get_belt_slot_screen_pos(i: int) -> Vector2:
	return _screen_pos(_tb_slots[i], Vector3(0.0, 0.02, 0.0))

func set_belt_state(placed: Array[bool], drag_idx: int, drag_world_xz: Vector2) -> void:
	_tb_placed = placed.duplicate()
	_tb_drag_idx = drag_idx
	for i: int in 2:
		if _tb_placed[i]:
			_tb_links[i].position = BELT_SLOT_POS[i]
		elif i == drag_idx:
			_tb_links[i].position = Vector3(clampf(drag_world_xz.x, -0.52, 0.52), 0.16, clampf(drag_world_xz.y, -0.26, 0.30))
		else:
			_tb_links[i].position = BELT_START_POS[i]

func trigger_belt_snap(i: int) -> void:
	_emit_spark(BELT_SLOT_POS[i] + Vector3(0.0, 0.04, 0.0))

func get_cork_screen_pos() -> Vector2:
	return _screen_pos(_tc_cork)

func set_cork_pull(pull: float, popped: bool) -> void:
	_tc_pull = clampf(pull, 0.0, 1.0)
	if popped and not _tc_popped:
		_tc_popped = true
		_tc_pop_t = 0.0
		_emit_spark(Vector3(0.32, 0.20, 0.0))

func get_mud_screen_pos(i: int) -> Vector2:
	return _screen_pos(_dm_globs[i])

func set_mud_state(cleaned: Array[bool], scrubbing: bool, sponge_xz: Vector2) -> void:
	_dm_cleaned = cleaned.duplicate()
	_dm_scrubbing = scrubbing
	for i: int in 5:
		if _dm_cleaned[i] and _dm_globs[i].visible:
			_dm_globs[i].visible = false
			_emit_spark(MUD_POS[i])
	if scrubbing and _dm_sponge != null:
		_dm_sponge.position = Vector3(clampf(sponge_xz.x, -0.48, 0.48), 0.19, clampf(sponge_xz.y, -0.18, 0.22))

func get_rock_screen_pos(i: int) -> Vector2:
	return _screen_pos(_dr_rocks[i], Vector3(0.0, 0.04, 0.0))

func trigger_rock_flick(i: int, dir_2d: Vector2) -> void:
	if i < 0 or i >= 3:
		return
	_dr_gone[i] = true
	_dr_fly[i] = true
	_dr_rings[i].visible = false
	_dr_arrows[i].visible = false
	var d := dir_2d.normalized() if dir_2d.length() > 0.01 else Vector2(0.0, -1.0)
	_dr_vel[i] = Vector3(d.x * 2.2, 1.35, d.y * 1.9)
	_emit_spark(ROCK_POS[i] + Vector3(0.0, 0.06, 0.0))

func set_stack_state(crate_x: float, stacked_count: int) -> void:
	_fs_crate_x = crate_x
	_fs_stacked_count = stacked_count
	for i: int in _fs_stacked.size():
		_fs_stacked[i].visible = (i < stacked_count)

func trigger_stack_drop(drop_x: float, hit: bool) -> void:
	_fs_drop_active = hit
	_fs_drop_y = 0.34
	_fs_drop_x = drop_x
	if hit:
		_emit_spark(Vector3(drop_x, 0.12 + float(_fs_stacked_count) * 0.11, 0.10))
	else:
		_fs_miss_active = true
		_fs_miss_t = 0.0
		_fs_miss_dir = -1.0 if drop_x < 0.0 else 1.0
		_fs_drop_x = drop_x

func get_crank_center_screen_pos() -> Vector2:
	return _screen_pos(_fc_wheel)

func set_crank_state(pct: float, angle: float) -> void:
	_fc_pct = clampf(pct, 0.0, 1.0)
	_fc_angle = angle

func get_nail_screen_pos(i: int) -> Vector2:
	return _screen_pos(_bn_nails[i], Vector3(0.0, 0.06, 0.0))

func set_nail_pull(i: int, pull: float, popped: bool) -> void:
	if i < 0 or i >= 3:
		return
	_bn_pull[i] = clampf(pull, 0.0, 1.0)
	if popped and not _bn_pulled[i]:
		_bn_pulled[i] = true
		_bn_pop_t[i] = 0.0
		_bn_rings[i].visible = false
		_bn_arrows[i].visible = false
		_emit_spark(NAIL_POS[i] + Vector3(0.0, 0.14, 0.0))

func set_toss_state(tray_x: float, aiming: bool, aim_vec_norm: Vector2) -> void:
	_bt_tray_x = tray_x
	_bt_aiming = aiming
	_bt_tray.position.x = tray_x
	if aiming and not _bt_flying:
		var tx: float = clampf(-aim_vec_norm.x * 0.56, -0.44, 0.44)
		var tz: float = lerpf(0.04, -0.26, clampf(aim_vec_norm.y, 0.0, 1.0))
		_bt_sack.position = Vector3(clampf(aim_vec_norm.x * 0.16, -0.14, 0.14), 0.09, 0.24 + clampf(aim_vec_norm.y * 0.10, 0.0, 0.10))
		for di: int in _bt_dots.size():
			var u: float = float(di + 1) / float(_bt_dots.size() + 1)
			var p: Vector3 = _bt_sack.position.lerp(Vector3(tx, 0.12, tz), u)
			p.y += sin(u * PI) * 0.26
			_bt_dots[di].position = p
			_bt_dots[di].visible = true
	else:
		for d: MeshInstance3D in _bt_dots:
			d.visible = false
		if not _bt_flying:
			_bt_sack.position = Vector3(0.0, 0.09, 0.24)

func trigger_toss_launch(target_xz: Vector2, hit: bool) -> void:
	_bt_flying = true
	_bt_fly_t = 0.0
	_bt_fly_start = _bt_sack.position
	_bt_fly_target = Vector3(target_xz.x, 0.12, target_xz.y)
	_bt_fly_hit = hit
	for d: MeshInstance3D in _bt_dots:
		d.visible = false
	if hit:
		_emit_spark(_bt_fly_target + Vector3(0.0, 0.04, 0.0))

func get_wire_left_screen_pos(i: int) -> Vector2:
	return _screen_pos(_uw_left[i])

func get_wire_right_screen_pos(i: int) -> Vector2:
	return _screen_pos(_uw_right[i])

func set_wires_state(connected: Array[bool], drag_idx: int, drag_world_xz: Vector2) -> void:
	_uw_connected = connected.duplicate()
	_uw_drag_idx = drag_idx
	for i: int in 2:
		_uw_wires_done[i].visible = _uw_connected[i]
	if drag_idx >= 0 and drag_idx < 2:
		_uw_drag_world = Vector3(clampf(drag_world_xz.x, -0.50, 0.50), 0.13, clampf(drag_world_xz.y, -0.24, 0.28))
		_place_wire_bar(_uw_live_wire, WIRE_LEFT_POS[drag_idx] + Vector3(0.0, 0.02, 0.0), _uw_drag_world)
		_uw_live_wire.visible = true
	else:
		_uw_live_wire.visible = false

func trigger_wire_snap(i: int) -> void:
	_emit_spark(WIRE_RIGHT_POS[i] + Vector3(0.0, 0.04, 0.0))

func get_simon_dome_screen_pos(i: int) -> Vector2:
	return _screen_pos(_us_bases[i], Vector3(0.0, 0.08, 0.0))

func trigger_simon_flash(idx: int, dur: float = 0.26) -> void:
	_us_flash_idx = idx
	_us_flash_t = dur
	if idx >= 0 and idx < 3:
		_emit_spark(SIMON_POS[idx] + Vector3(0.0, 0.10, 0.0))

func set_simon_progress(done_count: int) -> void:
	_us_input_count = done_count
	for i: int in 3:
		_us_pips[i].material_override = Palette.mat_lamp() if i < done_count else Palette.mat_matte()

func _place_wire_bar(mi: MeshInstance3D, a: Vector3, b_pos: Vector3) -> void:
	var diff: Vector3 = b_pos - a
	var length: float = maxf(0.04, diff.length())
	var mid: Vector3 = (a + b_pos) * 0.5
	var yaw: float = atan2(diff.x, diff.z)
	mi.position = mid
	mi.rotation = Vector3(0.0, yaw, 0.0)
	mi.scale = Vector3(1.0, 1.0, length)


# =============================================================================
# 10 DISTINCT 3D RIG BUILDERS
# =============================================================================

func _build_tank_belt() -> void:
	var g := _make_group("TankBeltGroup3D", "tank_belt")
	var olive := Color("5E7A4A")
	var olive_d := Color("3F5432")
	var base := MeshInstance3D.new()
	base.mesh = MeshFactory.get_or_build("swb_ext_belt_base", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.36, 0.10, -0.06)), Vector3(0.26, 0.10, 0.28), 0.02, olive_d)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.10, -0.06)), Vector3(0.14, 0.10, 0.28), 0.02, olive_d)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.36, 0.10, -0.06)), Vector3(0.26, 0.10, 0.28), 0.02, olive_d)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-0.44, 0.11, -0.06)), 0.11, 0.11, 0.30, Palette.RUBBER_DARK, 10)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.44, 0.11, -0.06)), 0.11, 0.11, 0.30, Palette.RUBBER_DARK, 10)
	)
	base.material_override = Palette.mat_matte()
	g.add_child(base)

	var slot_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_belt_slot", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.19, 0.04, 0.28), 0.012, Palette.ACCENT_GOLD)
	)
	var link_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_belt_link", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.18, 0.095, 0.25), 0.016, olive)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.052, 0.0)), Vector3(0.08, 0.022, 0.26), Palette.CHROME_WARM)
	)
	for i: int in 2:
		var sl := MeshInstance3D.new()
		sl.mesh = slot_m
		sl.position = BELT_SLOT_POS[i] - Vector3(0.0, 0.03, 0.0)
		sl.material_override = Palette.mat_lamp()
		g.add_child(sl)
		_tb_slots.append(sl)

		var lk := Node3D.new()
		lk.position = BELT_START_POS[i]
		var lmi := MeshInstance3D.new()
		lmi.mesh = link_m
		lmi.material_override = Palette.mat_matte()
		lk.add_child(lmi)
		g.add_child(lk)
		_tb_links.append(lk)

	_tb_ghost = MeshInstance3D.new()
	_tb_ghost.mesh = MeshFactory.get_or_build("swb_ext_belt_ghost", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.16, 0.05, 0.20), 0.012, Color(1.0, 0.90, 0.36, 0.56))
	)
	_tb_ghost.material_override = Palette.mat_unshaded_alpha()
	g.add_child(_tb_ghost)


func _build_tank_cork() -> void:
	var g := _make_group("TankCorkGroup3D", "tank_cork")
	var olive := Color("5E7A4A")
	var olive_d := Color("3F5432")
	_tc_turret = Node3D.new()
	_tc_turret.position = Vector3(-0.28, 0.20, 0.0)
	var tm := MeshInstance3D.new()
	tm.mesh = MeshFactory.get_or_build("swb_ext_cork_turret", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.0, 0.0)), Vector3(0.40, 0.24, 0.36), 0.06, olive)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0.24, 0.02, 0.0)), 0.080, 0.072, 0.34, olive_d, 12)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.04, 0.185)), Vector3(0.09, 0.09, 0.015), Palette.ACCENT_GOLD)
	)
	tm.material_override = Palette.mat_matte()
	_tc_turret.add_child(tm)
	g.add_child(_tc_turret)

	_tc_cork = Node3D.new()
	_tc_cork.position = Vector3(0.44, 0.02, 0.0)
	var cm := MeshInstance3D.new()
	cm.mesh = MeshFactory.get_or_build("swb_ext_red_cork_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3.ZERO), 0.078, 0.105, 0.17, Palette.TENT_BAJA_RED, 12)
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.09, 0.0, 0.0)), Vector3(0.075, 0.098, 0.098), Palette.TENT_BAJA_RED)
	)
	cm.material_override = Palette.mat_matte()
	_tc_cork.add_child(cm)
	var rg := MeshInstance3D.new()
	rg.mesh = _make_ring("swb_ext_cork_ring", 0.10, 0.125, Palette.ACCENT_GOLD)
	rg.rotation_degrees = Vector3(0.0, 0.0, 90.0)
	rg.position = Vector3(0.06, 0.0, 0.0)
	rg.material_override = Palette.mat_lamp()
	_tc_cork.add_child(rg)
	_tc_turret.add_child(_tc_cork)

	var chev_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_chev_r_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, 0.72), Vector3(0.0, 0.0, -0.042)), Vector3(0.032, 0.020, 0.10), 0.006, Palette.ACCENT_GOLD)
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, -0.72), Vector3(0.0, 0.0, 0.042)), Vector3(0.032, 0.020, 0.10), 0.006, Palette.ACCENT_GOLD)
	)
	for ci: int in 3:
		var ch := MeshInstance3D.new()
		ch.mesh = chev_m
		ch.position = Vector3(0.32 + float(ci) * 0.105, 0.22, 0.0)
		ch.material_override = Palette.mat_lamp()
		g.add_child(ch)
		_tc_chevs.append(ch)

	_tc_ghost = MeshInstance3D.new()
	_tc_ghost.mesh = MeshFactory.get_or_build("swb_ext_cork_ghost", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3.ZERO), 0.072, 0.095, 0.14, Color(1.0, 0.90, 0.36, 0.54), 10)
	)
	_tc_ghost.material_override = Palette.mat_unshaded_alpha()
	_tc_turret.add_child(_tc_ghost)


func _build_dozer_mud() -> void:
	var g := _make_group("DozerMudGroup3D", "dozer_mud")
	var blade := MeshInstance3D.new()
	blade.mesh = MeshFactory.get_or_build("swb_ext_mud_blade_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis(Vector3.RIGHT, -1.12), Vector3(0.0, 0.11, 0.02)), Vector3(0.98, 0.34, 0.08), 0.03, Palette.TRUK_YELLOW)
		b.add_box(Transform3D(Basis(Vector3.RIGHT, -1.12), Vector3(0.0, 0.05, 0.15)), Vector3(1.00, 0.06, 0.03), Palette.RUBBER_DARK)
		for sx: float in [-0.26, 0.0, 0.26]:
			b.add_box(Transform3D(Basis(Vector3.RIGHT, -1.12), Vector3(sx, 0.155, 0.01)), Vector3(0.09, 0.22, 0.016), Palette.ACCENT_GOLD)
	)
	blade.material_override = Palette.mat_metal()
	g.add_child(blade)

	var glob_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_mud_glob", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.11, 0.068, 0.095), Color("6B4423"))
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(0.05, 0.02, 0.03)), Vector3(0.065, 0.048, 0.062), Color("543318"))
	)
	for i: int in 5:
		var gl := Node3D.new()
		gl.position = MUD_POS[i]
		var gmi := MeshInstance3D.new()
		gmi.mesh = glob_m
		gmi.material_override = Palette.mat_matte()
		gl.add_child(gmi)
		g.add_child(gl)
		_dm_globs.append(gl)

	_dm_sponge = Node3D.new()
	_dm_sponge.position = Vector3(0.0, 0.21, 0.08)
	var smi := MeshInstance3D.new()
	smi.mesh = MeshFactory.get_or_build("swb_ext_sponge", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.14, 0.055, 0.10), 0.018, Color(0.36, 0.88, 0.98, 0.72))
	)
	smi.material_override = Palette.mat_unshaded_alpha()
	_dm_sponge.add_child(smi)
	g.add_child(_dm_sponge)


func _build_dozer_rocks() -> void:
	var g := _make_group("DozerRocksGroup3D", "dozer_rocks")
	var blade := MeshInstance3D.new()
	blade.mesh = MeshFactory.get_or_build("swb_ext_rocks_blade", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.14, -0.10)), Vector3(0.96, 0.24, 0.12), 0.03, Palette.TRUK_YELLOW)
		for sx: float in [-0.26, 0.0, 0.26]:
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(sx, 0.14, -0.03)), Vector3(0.09, 0.18, 0.02), Palette.RUBBER_DARK)
	)
	blade.material_override = Palette.mat_matte()
	g.add_child(blade)

	var rock_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_boulder", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.115, 0.095, 0.105), Color("7E7A74"))
		b.add_sphere(Transform3D(Basis.IDENTITY, Vector3(-0.04, 0.03, -0.02)), Vector3(0.078, 0.072, 0.072), Color("9B958C"))
	)
	var ring_m: ArrayMesh = _make_ring("swb_ext_rock_ring", 0.105, 0.132, Palette.ACCENT_GOLD)
	var dirs: Array[String] = ["left", "front", "right"]
	for i: int in 3:
		var rn := Node3D.new()
		rn.position = ROCK_POS[i]
		var rmi := MeshInstance3D.new()
		rmi.mesh = rock_m
		rmi.material_override = Palette.mat_matte()
		rn.add_child(rmi)
		g.add_child(rn)
		_dr_rocks.append(rn)

		var rg := MeshInstance3D.new()
		rg.mesh = ring_m
		rg.position = Vector3(ROCK_POS[i].x, 0.03, ROCK_POS[i].z)
		rg.material_override = Palette.mat_lamp()
		g.add_child(rg)
		_dr_rings.append(rg)

		var ar := MeshInstance3D.new()
		ar.mesh = _make_arrow("swb_ext_ar_" + dirs[i], Palette.ACCENT_GOLD, dirs[i])
		ar.position = ROCK_POS[i] + Vector3(-0.14 if i == 0 else (0.14 if i == 2 else 0.0), 0.10, 0.14 if i == 1 else 0.0)
		ar.material_override = Palette.mat_lamp()
		g.add_child(ar)
		_dr_arrows.append(ar)


func _build_fork_stack() -> void:
	var g := _make_group("ForkStackGroup3D", "fork_stack")
	_fs_pallet = Node3D.new()
	_fs_pallet.position = Vector3(0.0, 0.04, 0.10)
	var pmi := MeshInstance3D.new()
	pmi.mesh = MeshFactory.get_or_build("swb_ext_stack_pallet", func(b: MeshFactory.MeshBuilder) -> void:
		for sx: float in [-0.14, 0.14]:
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(sx, 0.14, -0.22)), Vector3(0.05, 0.36, 0.05), Palette.STEEL_GRAY)
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(sx, -0.01, -0.04)), Vector3(0.05, 0.03, 0.34), Palette.RUBBER_DARK)
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.38, 0.045, 0.28), 0.012, Palette.PINE)
	)
	pmi.material_override = Palette.mat_matte()
	_fs_pallet.add_child(pmi)
	g.add_child(_fs_pallet)

	_fs_target_ring = MeshInstance3D.new()
	_fs_target_ring.mesh = MeshFactory.get_or_build("swb_ext_stack_target", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.28, 0.016, 0.22), 0.008, Palette.UI_EMERALD)
	)
	_fs_target_ring.position = Vector3(0.0, 0.028, 0.0)
	_fs_target_ring.material_override = Palette.mat_lamp()
	_fs_pallet.add_child(_fs_target_ring)

	var crate_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_crate", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.20, 0.12, 0.18), 0.016, Palette.GOLD_CRUST)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.062, 0.0)), Vector3(0.055, 0.012, 0.184), Palette.FLOUR_WHITE)
	)
	for i: int in 2:
		var st := MeshInstance3D.new()
		st.mesh = crate_m
		st.position = Vector3(0.0, 0.085 + float(i) * 0.12, 0.0)
		st.material_override = Palette.mat_matte()
		st.visible = false
		_fs_pallet.add_child(st)
		_fs_stacked.append(st)

	_fs_sway_crate = Node3D.new()
	_fs_sway_crate.position = Vector3(0.0, 0.34, 0.10)
	var scmi := MeshInstance3D.new()
	scmi.mesh = crate_m
	scmi.material_override = Palette.mat_matte()
	_fs_sway_crate.add_child(scmi)
	g.add_child(_fs_sway_crate)

	_fs_cable = MeshInstance3D.new()
	_fs_cable.mesh = MeshFactory.get_or_build("swb_ext_cable", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D.IDENTITY, 0.012, 0.012, 0.24, Palette.RUBBER_DARK, 6)
	)
	_fs_cable.position = Vector3(0.0, 0.48, 0.10)
	_fs_cable.material_override = Palette.mat_metal()
	g.add_child(_fs_cable)

	_fs_drop_shadow = MeshInstance3D.new()
	_fs_drop_shadow.mesh = MeshFactory.get_shadow_disc(14, 0.10, 0.42)
	_fs_drop_shadow.position = Vector3(0.0, 0.072, 0.10)
	_fs_drop_shadow.material_override = Palette.mat_unshaded_alpha()
	g.add_child(_fs_drop_shadow)


func _build_fork_crank() -> void:
	var g := _make_group("ForkCrankGroup3D", "fork_crank")
	var orange := Color("EA6A2B")
	var mast := MeshInstance3D.new()
	mast.mesh = MeshFactory.get_or_build("swb_ext_fc_mast", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.24, 0.04, 0.0)), Vector3(0.42, 0.055, 0.32), 0.014, Palette.DARK_BROWN)
		for sx: float in [-0.38, -0.10]:
			b.add_box(Transform3D(Basis.IDENTITY, Vector3(sx, 0.23, -0.09)), Vector3(0.055, 0.42, 0.055), Palette.STEEL_GRAY)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.26, 0.12, -0.02)), 0.075, 0.085, 0.18, orange, 10)
	)
	mast.material_override = Palette.mat_matte()
	g.add_child(mast)

	_fc_pallet = Node3D.new()
	_fc_pallet.position = Vector3(-0.24, 0.11, 0.02)
	var pmi := MeshInstance3D.new()
	pmi.mesh = MeshFactory.get_or_build("swb_fork_lift_pallet_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.40, 0.045, 0.26), 0.01, Palette.PINE)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(-0.08, 0.11, -0.02)), Vector3(0.18, 0.16, 0.17), 0.015, Palette.GOLD_CRUST)
		b.add_torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.10, 0.10, 0.02)), 0.042, 0.082, Palette.RUBBER_DARK)
	)
	pmi.material_override = Palette.mat_matte()
	_fc_pallet.add_child(pmi)
	g.add_child(_fc_pallet)

	_fc_wheel = Node3D.new()
	_fc_wheel.position = Vector3(0.26, 0.21, 0.09)
	_fc_wheel.rotation_degrees = Vector3(-38.0, 0.0, 0.0)
	var wmi := MeshInstance3D.new()
	wmi.mesh = MeshFactory.get_or_build("swb_ext_winch_wheel", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_torus(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.15, 0.20, Palette.RUBBER_DARK)
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3.ZERO), 0.06, 0.06, 0.06, Palette.ACCENT_GOLD, 10)
		b.add_box(Transform3D.IDENTITY, Vector3(0.32, 0.04, 0.04), Palette.STEEL_GRAY)
		b.add_box(Transform3D.IDENTITY, Vector3(0.04, 0.32, 0.04), Palette.STEEL_GRAY)
		# Red spinning knob handle!
		b.add_cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0.15, 0.0, 0.075)), 0.042, 0.042, 0.11, Palette.TENT_BAJA_RED, 10)
	)
	wmi.material_override = Palette.mat_metal()
	_fc_wheel.add_child(wmi)
	g.add_child(_fc_wheel)

	_fc_orbit_ring = Node3D.new()
	_fc_orbit_ring.position = Vector3(0.26, 0.21, 0.095)
	_fc_orbit_ring.rotation_degrees = Vector3(-38.0, 0.0, 0.0)
	var arc_mi := MeshInstance3D.new()
	arc_mi.mesh = MeshFactory.get_or_build("swb_ext_winch_arrows_v1", func(b: MeshFactory.MeshBuilder) -> void:
		var r: float = 0.258
		for half_i: int in 2:
			var base_a: float = float(half_i) * PI + 0.35
			# Busur melengkung searah jarum jam (dari base_a + 1.85 turun ke base_a)
			for s_i: int in 9:
				var a: float = base_a + 0.12 + float(s_i) * (1.82 / 8.0)
				var p := Vector3(cos(a) * r, sin(a) * r, 0.0)
				b.add_rounded_slab(Transform3D(Basis(Vector3.BACK, a), p), Vector3(0.032, 0.068, 0.024), 0.008, Palette.ACCENT_GOLD)
			# Kepala panah kerucut di ujung depan searah jarum jam (a = base_a)
			var head_p := Vector3(cos(base_a) * r, sin(base_a) * r, 0.0)
			var head_b := Basis(Vector3.BACK, base_a - PI)
			b.add_cylinder(Transform3D(head_b, head_p), 0.004, 0.048, 0.078, Palette.ACCENT_GOLD, 8)
	)
	arc_mi.material_override = Palette.mat_lamp()
	_fc_orbit_ring.add_child(arc_mi)
	g.add_child(_fc_orbit_ring)


func _build_barrow_nails() -> void:
	var g := _make_group("BarrowNailsGroup3D", "barrow_nails")
	var tire := MeshInstance3D.new()
	tire.mesh = MeshFactory.get_or_build("swb_ext_nail_tire_v2", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_torus(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.09, 0.08)), 0.16, 0.29, Palette.RUBBER_DARK)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.09, 0.08)), 0.165, 0.165, 0.11, Palette.ACCENT_GOLD, 14)
		b.add_cylinder(Transform3D(Basis(Vector3.FORWARD, 0.24), Vector3(-0.46, 0.12, -0.18)), 0.02, 0.075, 0.18, Palette.TENT_PECEL_ORANGE, 8)
	)
	tire.material_override = Palette.mat_matte()
	g.add_child(tire)

	var nail_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_nail", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.04, 0.0)), 0.018, 0.020, 0.15, Palette.CHROME_WARM, 8)
		b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.12, 0.0)), 0.048, 0.048, 0.025, Palette.TENT_BAJA_RED, 8)
	)
	var ring_m: ArrayMesh = _make_ring("swb_ext_nail_ring", 0.056, 0.080, Palette.ACCENT_GOLD)
	var arr_m: ArrayMesh = _make_arrow("swb_ext_ar_up", Palette.ACCENT_GOLD, "up")
	for i: int in 3:
		var nn := Node3D.new()
		nn.position = NAIL_POS[i]
		var nmi := MeshInstance3D.new()
		nmi.mesh = nail_m
		nmi.material_override = Palette.mat_metal()
		nn.add_child(nmi)
		g.add_child(nn)
		_bn_nails.append(nn)

		var rg := MeshInstance3D.new()
		rg.mesh = ring_m
		rg.position = NAIL_POS[i] + Vector3(0.0, -0.02, 0.0)
		rg.material_override = Palette.mat_lamp()
		g.add_child(rg)
		_bn_rings.append(rg)

		var ar := MeshInstance3D.new()
		ar.mesh = arr_m
		ar.position = NAIL_POS[i] + Vector3(0.0, 0.22, 0.0)
		ar.material_override = Palette.mat_lamp()
		g.add_child(ar)
		_bn_arrows.append(ar)


func _build_barrow_toss() -> void:
	var g := _make_group("BarrowTossGroup3D", "barrow_toss")
	var tray := Color("C96B35")
	_bt_tray = Node3D.new()
	_bt_tray.position = Vector3(0.0, 0.12, -0.17)
	var tmi := MeshInstance3D.new()
	tmi.mesh = MeshFactory.get_or_build("swb_ext_toss_tray", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.46, 0.12, 0.28), 0.04, tray)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.045, 0.0)), Vector3(0.36, 0.04, 0.20), 0.015, Palette.UI_EMERALD)
	)
	tmi.material_override = Palette.mat_matte()
	_bt_tray.add_child(tmi)
	g.add_child(_bt_tray)

	var fork := MeshInstance3D.new()
	fork.mesh = MeshFactory.get_or_build("swb_ext_slingshot", func(b: MeshFactory.MeshBuilder) -> void:
		for sx: float in [-0.14, 0.14]:
			b.add_cylinder(Transform3D(Basis.IDENTITY, Vector3(sx, 0.08, 0.24)), 0.025, 0.028, 0.16, Palette.CARAMEL, 8)
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.02, 0.24)), Vector3(0.34, 0.04, 0.10), 0.01, Palette.PINE)
	)
	fork.material_override = Palette.mat_matte()
	g.add_child(fork)

	_bt_sack = Node3D.new()
	_bt_sack.position = Vector3(0.0, 0.09, 0.24)
	var smi := MeshInstance3D.new()
	smi.mesh = MeshFactory.get_or_build("swb_ext_cement_sack", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.14, 0.10, 0.11), 0.035, Palette.STEEL_GRAY)
		b.add_box(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.052, 0.0)), Vector3(0.142, 0.018, 0.045), Palette.TENT_PECEL_ORANGE)
	)
	smi.material_override = Palette.mat_matte()
	_bt_sack.add_child(smi)
	g.add_child(_bt_sack)

	var dot_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_arc_dot", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.024, 0.024, 0.024), Palette.ACCENT_GOLD)
	)
	for di: int in 6:
		var dm := MeshInstance3D.new()
		dm.mesh = dot_m
		dm.material_override = Palette.mat_lamp()
		dm.visible = false
		g.add_child(dm)
		_bt_dots.append(dm)

	# 3 chevron ke bawah (+Z) + siluet hantu karung meluncur mundur (isyarat visual: TARIK KE BAWAH!)
	var chev_dn_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_chev_dn", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, -0.72), Vector3(-0.042, 0.0, -0.022)), Vector3(0.102, 0.020, 0.032), 0.006, Palette.ACCENT_GOLD)
		b.add_rounded_slab(Transform3D(Basis(Vector3.UP, 0.72), Vector3(0.042, 0.0, -0.022)), Vector3(0.102, 0.020, 0.032), 0.006, Palette.ACCENT_GOLD)
	)
	for ci: int in 3:
		var ch := MeshInstance3D.new()
		ch.mesh = chev_dn_m
		ch.position = Vector3(0.0, 0.048, 0.32 + float(ci) * 0.068)
		ch.material_override = Palette.mat_lamp()
		g.add_child(ch)
		_bt_chevs.append(ch)

	_bt_ghost = MeshInstance3D.new()
	_bt_ghost.mesh = MeshFactory.get_or_build("swb_ext_sack_ghost", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.13, 0.085, 0.10), 0.030, Color(1.0, 0.90, 0.36, 0.56))
	)
	_bt_ghost.position = Vector3(0.0, 0.09, 0.24)
	_bt_ghost.material_override = Palette.mat_unshaded_alpha()
	g.add_child(_bt_ghost)


func _build_ufo_wires() -> void:
	var g := _make_group("UfoWiresGroup3D", "ufo_wires")
	var panel := MeshInstance3D.new()
	panel.mesh = MeshFactory.get_or_build("swb_ext_wire_panel", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.05, 0.05)), Vector3(0.92, 0.075, 0.48), 0.03, Color("483A8F"))
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.09, 0.05)), Vector3(0.84, 0.02, 0.40), 0.015, Color("292C3A"))
	)
	panel.material_override = Palette.mat_matte()
	g.add_child(panel)

	var sock_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_wire_sock", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D.IDENTITY, 0.072, 0.078, 0.05, Color.WHITE, 12)
	)
	for i: int in 2:
		var lm := StandardMaterial3D.new()
		lm.albedo_color = WIRE_COLORS[i]
		lm.emission_enabled = true
		lm.emission = WIRE_COLORS[i]
		lm.emission_energy_multiplier = 0.7

		var ls := MeshInstance3D.new()
		ls.mesh = sock_m
		ls.position = WIRE_LEFT_POS[i]
		ls.material_override = lm
		g.add_child(ls)
		_uw_left.append(ls)

		var rs := MeshInstance3D.new()
		rs.mesh = sock_m
		rs.position = WIRE_RIGHT_POS[i]
		rs.material_override = lm
		g.add_child(rs)
		_uw_right.append(rs)

		var bar_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_wire_bar_%d" % i, func(b: MeshFactory.MeshBuilder) -> void:
			b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.042, 0.032, 1.0), 0.012, WIRE_COLORS[i])
		)
		var wd := MeshInstance3D.new()
		wd.mesh = bar_m
		wd.material_override = lm
		_place_wire_bar(wd, WIRE_LEFT_POS[i] + Vector3(0.0, 0.025, 0.0), WIRE_RIGHT_POS[i] + Vector3(0.0, 0.025, 0.0))
		wd.visible = false
		g.add_child(wd)
		_uw_wires_done.append(wd)

	_uw_live_wire = MeshInstance3D.new()
	_uw_live_wire.mesh = MeshFactory.get_or_build("swb_ext_wire_live", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D.IDENTITY, Vector3(0.042, 0.032, 1.0), 0.012, Palette.ACCENT_GOLD)
	)
	_uw_live_wire.material_override = Palette.mat_lamp()
	_uw_live_wire.visible = false
	g.add_child(_uw_live_wire)

	_uw_bead = MeshInstance3D.new()
	_uw_bead.mesh = MeshFactory.get_or_build("swb_ext_wire_bead", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.035, 0.035, 0.035), Palette.ACCENT_GOLD)
	)
	_uw_bead.material_override = Palette.mat_lamp()
	g.add_child(_uw_bead)


func _build_ufo_simon() -> void:
	var g := _make_group("UfoSimonGroup3D", "ufo_simon")
	var deck := MeshInstance3D.new()
	deck.mesh = MeshFactory.get_or_build("swb_ext_simon_deck", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.055, 0.04)), Vector3(0.92, 0.09, 0.48), 0.04, Color("483A8F"))
		b.add_rounded_slab(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.095, 0.21)), Vector3(0.38, 0.03, 0.08), 0.01, Color("292C3A"))
	)
	deck.material_override = Palette.mat_matte()
	g.add_child(deck)

	var dome_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_simon_dome", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.11, 0.088, 0.11), Color.WHITE)
	)
	var base_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_simon_base", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_cylinder(Transform3D.IDENTITY, 0.135, 0.145, 0.04, Palette.RUBBER_DARK, 14)
	)
	for i: int in 3:
		var bs := MeshInstance3D.new()
		bs.mesh = base_m
		bs.position = SIMON_POS[i]
		bs.material_override = Palette.mat_matte()
		g.add_child(bs)
		_us_bases.append(bs)

		var dm := MeshInstance3D.new()
		dm.mesh = dome_m
		dm.position = Vector3(0.0, 0.045, 0.0)
		var mat := StandardMaterial3D.new()
		mat.albedo_color = SIMON_COLORS[i]
		dm.material_override = mat
		bs.add_child(dm)
		_us_domes.append(dm)

	var pip_m: ArrayMesh = MeshFactory.get_or_build("swb_ext_simon_pip", func(b: MeshFactory.MeshBuilder) -> void:
		b.add_sphere(Transform3D.IDENTITY, Vector3(0.028, 0.024, 0.028), Palette.FLOUR_WHITE)
	)
	for pi: int in 3:
		var pm := MeshInstance3D.new()
		pm.mesh = pip_m
		pm.position = Vector3(-0.10 + float(pi) * 0.10, 0.118, 0.21)
		pm.material_override = Palette.mat_matte()
		g.add_child(pm)
		_us_pips.append(pm)


# =============================================================================
# PER-FRAME 3D ANIMATIONS
# =============================================================================

func tick(delta: float, reduced: bool) -> void:
	if _active_kind.is_empty():
		return
	_anim_t += delta
	_error_shake = maxf(0.0, _error_shake - delta)
	var grp: Node3D = _groups[_active_kind] as Node3D
	grp.position.x = sin(_anim_t * 58.0) * 0.022 if _error_shake > 0.0 else 0.0

	match _active_kind:
		"tank_belt":
			var target_i: int = 0 if not _tb_placed[0] else (1 if not _tb_placed[1] else -1)
			_tb_ghost.visible = (target_i != -1 and _tb_drag_idx == -1)
			if _tb_ghost.visible:
				var p: float = ease(fmod(_anim_t * 0.9, 1.0), -1.4)
				_tb_ghost.position = BELT_START_POS[target_i].lerp(BELT_SLOT_POS[target_i], p) + Vector3(0.0, 0.05, 0.0)
			for i: int in 2:
				_tb_slots[i].visible = not _tb_placed[i]
		"tank_cork":
			if _tc_popped:
				_tc_pop_t += delta * 2.2
				_tc_cork.position = Vector3(0.62 + _tc_pop_t * 1.4, 0.04 + sin(_tc_pop_t * PI) * 0.28, 0.0)
				_tc_cork.rotation_degrees = Vector3(0.0, 0.0, -_tc_pop_t * 480.0)
			else:
				var jit: float = (0.0 if reduced else sin(_anim_t * 48.0) * _tc_pull * 0.012)
				_tc_turret.position.x = -0.28 - _tc_pull * 0.03 + jit
				_tc_cork.position.x = lerpf(0.44, 0.62, _tc_pull)
			for ci: int in _tc_chevs.size():
				var ch: MeshInstance3D = _tc_chevs[ci]
				ch.visible = not _tc_popped
				var w: float = fmod(_anim_t * 2.2 - float(ci) * 0.28 + 10.0, 1.0)
				var aw: float = clampf(1.0 - absf(w - 0.25) * 2.6, 0.0, 1.0)
				ch.scale = Vector3.ONE * (0.85 + aw * 0.45)
				ch.material_override = Palette.mat_lamp() if aw > 0.35 else Palette.mat_matte()
			_tc_ghost.visible = (not _tc_popped and _tc_pull < 0.2)
			if _tc_ghost.visible:
				var gp: float = ease(fmod(_anim_t * 0.9, 1.0), -1.4)
				_tc_ghost.position = Vector3(lerpf(0.48, 0.72, gp), 0.02, 0.0)
		"dozer_mud":
			if not _dm_scrubbing:
				_dm_sponge.position = Vector3(sin(_anim_t * 3.8) * 0.30, 0.21, 0.06 + cos(_anim_t * 3.8) * 0.03)
		"dozer_rocks":
			var pulse: float = 1.0 + sin(_anim_t * 10.0) * 0.14
			for i: int in 3:
				if _dr_fly[i]:
					_dr_vel[i].y -= 5.2 * delta
					_dr_rocks[i].position += _dr_vel[i] * delta
					_dr_rocks[i].rotate_x(delta * 8.0)
					_dr_rocks[i].rotate_z(delta * 6.0)
					if _dr_rocks[i].position.y < -1.0:
						_dr_rocks[i].visible = false
						_dr_fly[i] = false
				elif not _dr_gone[i]:
					_dr_rings[i].scale = Vector3(pulse, 1.0, pulse)
					var bob: float = sin(_anim_t * 8.5 + float(i)) * 0.028
					_dr_arrows[i].position = ROCK_POS[i] + Vector3((-0.16 - bob) if i == 0 else ((0.16 + bob) if i == 2 else 0.0), 0.13 if i == 1 else 0.10, (0.18 + bob) if i == 1 else 0.0)
		"fork_stack":
			if _fs_miss_active:
				_fs_miss_t += delta * 2.4
				_fs_sway_crate.position = Vector3(_fs_drop_x + _fs_miss_dir * _fs_miss_t * 0.48, 0.26 - _fs_miss_t * _fs_miss_t * 0.7, 0.10)
				_fs_sway_crate.rotation_degrees.z = _fs_miss_dir * _fs_miss_t * 180.0
				if _fs_miss_t >= 1.0:
					_fs_miss_active = false
					_fs_sway_crate.rotation_degrees = Vector3.ZERO
			elif _fs_drop_active:
				_fs_drop_y -= delta * 2.4
				_fs_sway_crate.position = Vector3(_fs_drop_x, _fs_drop_y, 0.10)
				if _fs_drop_y <= 0.12 + float(_fs_stacked_count - 1) * 0.12:
					_fs_drop_active = false
					_fs_sway_crate.rotation_degrees = Vector3.ZERO
			else:
				_fs_sway_crate.position = Vector3(_fs_crate_x, 0.34, 0.10)
				_fs_cable.position.x = _fs_crate_x
				_fs_drop_shadow.position.x = _fs_crate_x
		"fork_crank":
			_fc_wheel.rotation.z = _fc_angle
			_fc_pallet.position.y = lerpf(_fc_pallet.position.y, 0.11 + _fc_pct * 0.28, minf(1.0, delta * 12.0))
			if _fc_orbit_ring != null and not reduced:
				_fc_orbit_ring.rotate_object_local(Vector3.BACK, -delta * 2.1)
		"barrow_nails":
			var pulse_n: float = 1.0 + sin(_anim_t * 10.0) * 0.14
			for i: int in 3:
				if _bn_pulled[i]:
					_bn_pop_t[i] += delta * 2.8
					_bn_nails[i].position.y = NAIL_POS[i].y + 0.18 + _bn_pop_t[i] * 0.85
					_bn_nails[i].rotation_degrees.z += delta * 380.0
					if _bn_pop_t[i] >= 1.0:
						_bn_nails[i].visible = false
				else:
					_bn_nails[i].position.y = NAIL_POS[i].y + _bn_pull[i] * 0.16
					_bn_rings[i].scale = Vector3(pulse_n, 1.0, pulse_n)
					_bn_arrows[i].position.y = NAIL_POS[i].y + 0.24 + sin(_anim_t * 8.5 + float(i)) * 0.032
		"barrow_toss":
			if _bt_flying:
				_bt_fly_t += delta * 2.5
				var u: float = minf(1.0, _bt_fly_t)
				var p: Vector3 = _bt_fly_start.lerp(_bt_fly_target, u)
				p.y += sin(u * PI) * 0.28
				_bt_sack.position = p
				_bt_sack.rotation_degrees.x = u * 360.0
				if u >= 1.0:
					_bt_flying = false
					_bt_sack.rotation_degrees = Vector3.ZERO
					_bt_sack.position = Vector3(0.0, 0.09, 0.24)
			var show_pull_cue: bool = (not _bt_aiming) and (not _bt_flying)
			for ci: int in _bt_chevs.size():
				var ch: MeshInstance3D = _bt_chevs[ci]
				ch.visible = show_pull_cue
				if show_pull_cue:
					var w: float = fmod(_anim_t * 2.2 - float(ci) * 0.28 + 10.0, 1.0)
					var aw: float = clampf(1.0 - absf(w - 0.25) * 2.6, 0.0, 1.0)
					ch.scale = Vector3.ONE * (0.85 + aw * 0.42)
					ch.material_override = Palette.mat_lamp() if aw > 0.35 else Palette.mat_matte()
			if _bt_ghost != null:
				_bt_ghost.visible = show_pull_cue
				if show_pull_cue:
					var gp: float = ease(fmod(_anim_t * 0.9, 1.0), -1.4)
					_bt_ghost.position = Vector3(0.0, 0.09, lerpf(0.24, 0.42, gp))
					var gs: float = clampf(sin(gp * PI) * 1.25, 0.08, 1.0)
					_bt_ghost.scale = Vector3.ONE * gs
		"ufo_wires":
			var next_w: int = 0 if not _uw_connected[0] else (1 if not _uw_connected[1] else -1)
			_uw_bead.visible = (next_w != -1 and _uw_drag_idx == -1)
			if _uw_bead.visible:
				var bp: float = ease(fmod(_anim_t * 0.9, 1.0), -1.3)
				_uw_bead.position = WIRE_LEFT_POS[next_w].lerp(WIRE_RIGHT_POS[next_w], bp) + Vector3(0.0, 0.045, 0.0)
		"ufo_simon":
			if _us_flash_t > 0.0:
				_us_flash_t = maxf(0.0, _us_flash_t - delta)
			for i: int in 3:
				var lit: bool = (i == _us_flash_idx and _us_flash_t > 0.0)
				_us_domes[i].position.y = lerpf(_us_domes[i].position.y, 0.095 if lit else 0.045, minf(1.0, delta * 20.0))
				var mat: StandardMaterial3D = _us_domes[i].material_override as StandardMaterial3D
				if mat != null:
					mat.emission_enabled = lit
					mat.emission = SIMON_COLORS[i]
					mat.emission_energy_multiplier = 1.6 if lit else 0.0
