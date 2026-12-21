extends Node

## TestSuite: Verifikasi otomatis menyeluruh melalui scene .tscn (dengan seluruh Autoload aktif)
## mencakup kontrak GDD v2.0, VISUAL_STYLE_GUIDE.md (3D mesh/winding/budget/kamera/cahaya),
## dan ANDROID_STABILITY_AND_RELEASE_GUIDE.md (MSAA 0, TAIL_PAD 16, atomic save, back stack,
## orphan node count, dan simulasi alur hari 1 -> hari 10+).

const TEST_SAVE_PATH: String = "user://test_suite_save.dat"

var passed: int = 0
var failed: int = 0


func _ready() -> void:
	await _run_all_tests()
	print("TEST_SUITE_SUMMARY passed=%d failed=%d" % [passed, failed])
	get_tree().quit(1 if failed > 0 else 0)


func _assert_true(cond: bool, label: String) -> void:
	if cond:
		passed += 1
	else:
		failed += 1
		push_error("FAIL: %s" % label)


func _assert_eq(actual: Variant, expected: Variant, label: String) -> void:
	if actual == expected:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected=%s got=%s" % [label, str(expected), str(actual)])


func _assert_approx(actual: float, expected: float, tol: float, label: String) -> void:
	if absf(actual - expected) <= tol:
		passed += 1
	else:
		failed += 1
		push_error("FAIL %s: expected=%.4f got=%.4f" % [label, expected, actual])


func _run_all_tests() -> void:
	await get_tree().process_frame
	_test_project_settings_and_android_safety()
	_test_audio_tail_padding_and_buses()
	_test_save_atomic_and_corruption_recovery()
	_test_gdd_economy_scaling_and_upgrades()
	_test_visual_3d_meshes_winding_and_budgets()
	await _test_micro_games_mechanics()
	await _test_main_scene_gameplay_modals_back_and_orphans()


func _test_project_settings_and_android_safety() -> void:
	_assert_eq(
		ProjectSettings.get_setting("rendering/renderer/rendering_method"),
		"gl_compatibility",
		"renderer is gl_compatibility"
	)
	_assert_eq(
		ProjectSettings.get_setting("rendering/renderer/rendering_method.mobile"),
		"gl_compatibility",
		"mobile renderer is gl_compatibility"
	)
	_assert_eq(
		int(ProjectSettings.get_setting("rendering/anti_aliasing/quality/msaa_3d.mobile", -1)),
		0,
		"msaa_3d.mobile locked to 0"
	)
	_assert_eq(
		bool(ProjectSettings.get_setting("application/config/quit_on_go_back")),
		false,
		"quit_on_go_back disabled in ProjectSettings"
	)
	_assert_eq(
		bool(ProjectSettings.get_setting("rendering/textures/vram_compression/import_etc2_astc")),
		true,
		"import_etc2_astc enabled"
	)
	_assert_eq(
		GameManager.effective_msaa_3d(2, true),
		Viewport.MSAA_DISABLED,
		"effective_msaa_3d forces MSAA_DISABLED on mobile"
	)
	_assert_true(
		GameManager.effective_resolution_scale(100, 1.0, true, true) <= 0.85,
		"effective_resolution_scale caps mobile auto at <= 0.85"
	)


func _test_audio_tail_padding_and_buses() -> void:
	AudioManager.ensure_all_sfx_ready()
	for sfx_id: String in AudioManager.SFX_ORDER:
		_assert_true(AudioManager.has_valid_tail_padding(sfx_id), "audio TAIL_PAD=16 valid for " + sfx_id)
	_assert_true(AudioServer.get_bus_index(&"Master") == 0, "Master bus stays at index 0")
	_assert_true(AudioServer.get_bus_index(&"SFX") >= 1, "SFX bus exists")
	_assert_true(AudioServer.get_bus_index(&"UI") >= 1, "UI bus exists")
	_assert_true(AudioServer.get_bus_index(&"Music") >= 1, "Music bus exists")

	AudioManager.start_music()
	_assert_true(AudioManager.is_music_playing(), "Upbeat workshop BGM starts playing")
	_assert_true(AudioManager._music_stream is AudioStreamOggVorbis, "BGM loads as AudioStreamOggVorbis")
	if AudioManager._music_stream is AudioStreamOggVorbis:
		_assert_eq((AudioManager._music_stream as AudioStreamOggVorbis).loop, true, "BGM Ogg stream loops seamlessly")

	AudioManager.set_music_enabled(false)
	_assert_eq(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), true, "Disabling music mutes Music bus")
	_assert_eq(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"SFX")), false, "Disabling music leaves SFX bus active")
	AudioManager.set_music_enabled(true)
	_assert_eq(AudioServer.is_bus_mute(AudioServer.get_bus_index(&"Music")), false, "Re-enabling music unmutes Music bus")

	AudioManager.set_music_mode("rush", true)
	_assert_eq(AudioManager.get_music_mode(), "rush", "Music rush mode activates cleanly")
	AudioManager.set_music_mode("menu", true)


func _test_save_atomic_and_corruption_recovery() -> void:
	var tmp: String = TEST_SAVE_PATH + ".tmp"
	var bak: String = TEST_SAVE_PATH + ".bak"
	_cleanup_test_save_files([TEST_SAVE_PATH, tmp, bak])

	var d1: Dictionary = SaveManager.create_default_state()
	d1["current_day"] = 4
	d1["money"] = 88000
	_assert_true(SaveManager.save_atomic_to(TEST_SAVE_PATH, d1), "atomic save 1 succeeds")

	var d2: Dictionary = d1.duplicate(true)
	d2["current_day"] = 5
	d2["money"] = 123000
	_assert_true(SaveManager.save_atomic_to(TEST_SAVE_PATH, d2), "atomic save 2 succeeds and rotates .bak")

	var loaded_ok: Dictionary = SaveManager.load_from_path(TEST_SAVE_PATH)
	_assert_eq(int(loaded_ok.get("current_day", 0)), 5, "loaded primary day == 5")
	_assert_eq(int(loaded_ok.get("money", 0)), 123000, "loaded primary money == 123000")

	# Simulasikan file utama rusak terpotong -> harus otomatis fallback ke .bak (Hari 4)
	var f_corrupt: FileAccess = FileAccess.open(TEST_SAVE_PATH, FileAccess.WRITE)
	f_corrupt.store_string("CORRUPTED_BYTES")
	f_corrupt.close()

	var loaded_bak: Dictionary = SaveManager.load_from_path(TEST_SAVE_PATH)
	_assert_eq(int(loaded_bak.get("current_day", 0)), 4, "corrupt primary falls back to .bak day == 4")
	_assert_eq(int(loaded_bak.get("money", 0)), 88000, "corrupt primary falls back to .bak money == 88000")

	# Tolak data mengandung NaN
	var bad_nan: Dictionary = SaveManager.create_default_state()
	bad_nan["money"] = NAN
	_assert_eq(SaveManager.save_atomic_to(TEST_SAVE_PATH, bad_nan), false, "rejects NaN payload")

	# Uji migrasi save v1 lama (hanya punya tent & pet) -> v2 otomatis mengisi default sign/outfit/decor/lamp
	var legacy_v1: Dictionary = {
		"save_version": 1,
		"current_day": 6,
		"money": 95000,
		"upgrades": {"wrench_level": 3},
		"unlocked_cosmetics": ["tent_default", "tent_pecel", "pet_none", "pet_cat_oyen"],
		"equipped_cosmetics": {"tent": "tent_pecel", "pet": "pet_cat_oyen"},
	}
	_assert_true(SaveManager.save_atomic_to(TEST_SAVE_PATH, legacy_v1), "legacy v1 save migrates to v2")
	var migrated: Dictionary = SaveManager.load_from_path(TEST_SAVE_PATH)
	_assert_eq(int(migrated.get("save_version", 0)), SaveManager.SAVE_VERSION, "migrated save_version == latest")
	var mig_eq: Dictionary = migrated.get("equipped_cosmetics", {}) as Dictionary
	_assert_eq(str(mig_eq.get("tent", "")), "tent_pecel", "v1 migration keeps tent_pecel")
	_assert_eq(str(mig_eq.get("pet", "")), "pet_cat_oyen", "v1 migration keeps pet_cat_oyen")
	_assert_eq(str(mig_eq.get("sign", "")), "sign_wood", "v1 migration initializes sign_wood")
	_assert_eq(str(mig_eq.get("outfit", "")), "outfit_default", "v1 migration initializes outfit_default")
	_assert_eq(str(mig_eq.get("decor", "")), "decor_none", "v1 migration initializes decor_none")
	_assert_eq(str(mig_eq.get("lamp", "")), "lamp_default", "v1 migration initializes lamp_default")

	_cleanup_test_save_files([TEST_SAVE_PATH, tmp, bak])


func _test_gdd_economy_scaling_and_upgrades() -> void:
	_assert_approx(GameManager.get_shift_duration_for_day(1, false), 60.0, 0.01, "Day 1 shift = 60s")
	_assert_approx(GameManager.get_shift_duration_for_day(10, false), 78.0, 0.01, "Day 10 shift = 78s")
	_assert_approx(GameManager.get_shift_duration_for_day(20, false), 90.0, 0.01, "Day 20 shift capped 90s")
	_assert_approx(GameManager.get_shift_duration_for_day(1, true), 63.0, 0.01, "Rooster adds +3s shift")

	_assert_approx(GameManager.get_spawn_interval_for_day(1), 5.5, 0.01, "Day 1 spawn = 5.5s")
	_assert_approx(GameManager.get_spawn_interval_for_day(20), 2.2, 0.01, "Spawn capped min 2.2s")

	_assert_approx(GameManager.get_bar_speed_multiplier_for_day(1), 1.0, 0.001, "Day 1 bar speed mult = 1.0")
	_assert_approx(GameManager.get_bar_speed_multiplier_for_day(30), 1.85, 0.001, "Bar speed mult capped 1.85")

	_assert_eq(GameManager.get_upgrade_cost_for_level("wrench_level", 1), 15000, "Wrench Lv1->2 cost = 15000")
	_assert_eq(GameManager.get_upgrade_cost_for_level("wrench_level", 10), -1, "Wrench Lv10 capped")
	_assert_eq(GameManager.get_available_vehicles_for_day(1).size(), 3, "Day 1 unlocks V01, V02, V16")
	_assert_eq(GameManager.get_available_vehicles_for_day(10).size(), 17, "Day 10 unlocks all 17 vehicles (V01..V17)")


func _test_visual_3d_meshes_winding_and_budgets() -> void:
	# Verifikasi rounded_slab tepat 44 segitiga dan winding CW valid
	var b := MeshFactory.MeshBuilder.new()
	b.add_rounded_slab(Transform3D.IDENTITY, Vector3(1.0, 0.5, 0.8), 0.08, Palette.PINE)
	_assert_eq(b.triangle_count(), 44, "rounded_slab exact 44 triangles")
	for t_i: int in b.triangle_count():
		var i0: int = b.indices[t_i * 3]
		var i1: int = b.indices[t_i * 3 + 1]
		var i2: int = b.indices[t_i * 3 + 2]
		var cross: Vector3 = (b.verts[i1] - b.verts[i0]).cross(b.verts[i2] - b.verts[i0])
		var n_avg: Vector3 = (b.normals[i0] + b.normals[i1] + b.normals[i2]).normalized()
		_assert_true(cross.dot(n_avg) < 0.0, "rounded_slab tri %d CW winding" % t_i)

	# Verifikasi seluruh kendaraan V01..V07 memiliki <= 2000 segitiga (anggaran low-end)
	for vid: String in ["V01", "V02", "V03", "V04", "V05", "V06", "V07"]:
		Vehicle3D._build_body_mesh(vid)
		var tris: int = MeshFactory.get_cached_triangle_count("vehicle_body_" + vid)
		_assert_true(tris > 50 and tris <= 2000, "vehicle body tri budget <= 2000 for " + vid)

	# Verifikasi seluruh kendaraan absurd spesial V08..V17 memiliki <= 2000 segitiga & konfigurasi lengkap
	var special_cfgs: Array[Dictionary] = GameManager.get_all_special_vehicles()
	_assert_eq(special_cfgs.size(), 10, "Exactly 10 absurd special vehicles registered (V08..V17)")
	SpecialVehicle3D.prewarm_all()
	for sid: String in ["V08", "V09", "V10", "V11", "V12", "V13", "V14", "V15", "V16", "V17"]:
		var scfg: Dictionary = GameManager.get_special_vehicle_config(sid)
		_assert_true(not scfg.is_empty(), "Special vehicle config exists for " + sid)
		var s_tris: int = MeshFactory.get_cached_triangle_count("special_body_v1_" + sid)
		_assert_true(s_tris > 80 and s_tris <= 2000, "special body tri budget <= 2000 for %s (got %d)" % [sid, s_tris])
	# Kapal laut V12 WAJIB berada di sungai belakang bengkel (z < -4.5 lokal)
	_assert_true(SpecialVehicle3D.RIVER_SHIP_REST_LOCAL.z < -4.5, "V12 ship rests in river behind workshop (z < -4.5)")


func _test_micro_games_mechanics() -> void:
	# Stage 1: Bolts sequential tap + wrong tap lock
	var s1 := Stage1Bolts.new()
	s1.size = Vector2(520.0, 360.0)
	root_add_temp(s1)
	s1.setup(4)
	var s1_done := [false]
	var s1_err := [false]
	s1.stage_completed.connect(func() -> void: s1_done[0] = true)
	s1.mistake_occurred.connect(func(_r: String) -> void: s1_err[0] = true)
	s1._on_bolt_pressed(2) # Salah urutan -> lock 0.25s
	_assert_true(s1_err[0], "Stage1 wrong bolt triggers mistake")
	s1._lock_timer = 0.0
	for k: int in 4:
		s1._on_bolt_pressed(k)
	_assert_true(s1_done[0], "Stage1 sequential taps complete stage")
	s1.queue_free()

	# Stage 2: Red/Green/Gold evaluation + Perfect bonus flag
	var s2 := Stage2Patch.new()
	s2.size = Vector2(520.0, 360.0)
	root_add_temp(s2)
	s2.setup(300.0, 1.0)
	_assert_eq(s2.evaluate_cursor_zone(0.5), "gold", "Stage2 center is gold")
	_assert_eq(s2.evaluate_cursor_zone(0.05), "red", "Stage2 outer edge is red")
	var s2_perfect := [false]
	s2.stage_completed.connect(func(p: bool) -> void: s2_perfect[0] = p)
	s2._cursor_norm = 0.5
	s2._trigger_patch_tap()
	_assert_true(s2_perfect[0], "Stage2 tap at center emits Perfect")
	s2.queue_free()

	# Stage 3: Pre-fill 12.5 PSI + hold/release in green zone + V06 narrow pump + overpressure BOOM
	var s3 := Stage3Pump.new()
	s3.size = Vector2(520.0, 360.0)
	root_add_temp(s3)
	s3.setup("V02", true)
	_assert_approx(s3.current_psi, 12.5, 0.01, "Stage3 Perfect pre-fills 25% (12.5 PSI)")
	var s3_done := [false]
	s3.stage_completed.connect(func() -> void: s3_done[0] = true)
	s3._on_pump_down()
	s3.current_psi = (s3.zone_min_psi + s3.zone_max_psi) * 0.5
	s3._on_pump_up()
	_assert_true(s3_done[0], "Stage3 release in green zone completes stage")

	# Verifikasi tap berulang langsung pada pompa angin 3D mengisi ban hingga selesai di zona hijau
	s3_done[0] = false
	s3.setup("V02", false)
	for _tap_i: int in 10:
		if s3_done[0]:
			break
		s3._on_pump_down()
		s3._on_pump_up()
	_assert_true(s3_done[0], "Stage3 repeated direct pump taps complete stage cleanly")
	var v06_bounds: Vector2 = GameManager.get_pump_zone_bounds("V06")
	var v02_bounds: Vector2 = GameManager.get_pump_zone_bounds("V02")
	_assert_true((v06_bounds.y - v06_bounds.x) < (v02_bounds.y - v02_bounds.x), "V06 truck has narrower green zone")
	s3.queue_free()

	# Uji seluruh 5 kendaraan absurd (V08..V12) dengan 2 tahap minigame (Tahap 1/2 -> Tahap 2/2)!
	var ov := SpecialMinigameOverlay.new()
	ov.size = Vector2(540.0, 466.0)
	root_add_temp(ov)
	await get_tree().process_frame
	var ov_sub := [0]
	var ov_done := [""]
	var ov_perf := [false]
	ov.substage_completed.connect(func(_vid: String, st: int) -> void: ov_sub[0] = st)
	ov.minigame_completed.connect(func(vid: String, perf: bool) -> void:
		ov_done[0] = vid
		ov_perf[0] = perf
	)

	# 1. V08 Kereta Api: 1/2 train_bolts (3 ketok) -> 2/2 train_steam (timing bar)
	ov_sub[0] = 0
	ov_done[0] = ""
	ov.setup(GameManager.get_vehicle_config("V08"))
	_assert_eq(ov.current_stage_num, 1, "V08 starts at stage 1/2")
	for _tk: int in SpecialMinigameOverlay.TRAIN_TARGET_HITS:
		ov._hit_train_active_slot()
	_assert_eq(ov_sub[0], 1, "V08 emits substage_completed after stage 1/2")
	_assert_eq(ov.current_stage_num, 2, "V08 advances to stage 2/2")
	_assert_eq(ov.minigame_kind, "train_steam", "V08 stage 2 is train_steam")
	ov._bar_cursor = 0.5
	ov._trigger_timing_bar_tap()
	_assert_eq(ov_done[0], "V08", "V08 completes both minigames")
	_assert_eq(ov_perf[0], true, "V08 gives perfect bonus on 0 mistakes")

	# 2. V09 Helikopter: 1/2 heli_rotor (2 baut, tanpa tombol) -> 2/2 heli_balance (KIRI/KANAN 4x)
	ov_sub[0] = 0
	ov_done[0] = ""
	ov.setup(GameManager.get_vehicle_config("V09"))
	_assert_eq(ov._action_row.visible, false, "V09 heli_rotor hides bottom buttons")
	_assert_eq(ov._hint_lbl.visible, false, "Special minigames hide instruction subtitle text")
	_assert_eq(ov._target_badge.visible, false, "Special minigames hide target badge text")
	for h_i: int in SpecialMinigameOverlay.HELI_TARGET_LOCKS:
		if ov.current_stage_num != 1:
			break
		ov._heli_angle = PI * 0.5 - ov._heli_bolt_angles[h_i]
		ov._trigger_heli_lock()
	_assert_eq(ov.minigame_kind, "heli_balance", "V09 stage 2 is heli_balance")
	for b_i: int in SpecialMinigameOverlay.ALT_TARGET_STROKES:
		if ov_done[0] == "V09":
			break
		ov._on_alt_button_pressed(ov._alt_expect_left)
	_assert_eq(ov_done[0], "V09", "V09 completes both minigames")

	# 3. V10 Drone COD: 1/2 drone_tape (3 lakban) -> 2/2 drone_cod (timing pita lakban)
	ov_sub[0] = 0
	ov_done[0] = ""
	ov.setup(GameManager.get_vehicle_config("V10"))
	for d_i: int in SpecialMinigameOverlay.DRONE_TARGET_TAPES:
		ov._fix_drone_crack(d_i)
	_assert_eq(ov.minigame_kind, "drone_cod", "V10 stage 2 is drone_cod")
	ov._bar_cursor = 0.5
	ov._trigger_timing_bar_tap()
	_assert_eq(ov_done[0], "V10", "V10 completes both minigames")

	# 4. V11 Pesawat Nyangkut: 1/2 plane_crank (4x) -> 2/2 plane_launch (geser tuas merah ke zona hijau)
	ov_sub[0] = 0
	ov_done[0] = ""
	ov.setup(GameManager.get_vehicle_config("V11"))
	_assert_eq(ov._action_row.visible, false, "V11 plane_crank hides bottom buttons")
	for p_i: int in SpecialMinigameOverlay.ALT_TARGET_STROKES:
		ov._on_alt_button_pressed(p_i % 2 == 0)
	_assert_eq(ov.minigame_kind, "plane_launch", "V11 stage 2 is plane_launch")
	_assert_eq(ov._action_row.visible, false, "V11 plane_launch hides bottom buttons")
	ov._begin_throttle_drag(Vector2(440.0, 320.0))
	ov._update_throttle_drag(Vector2(440.0, 224.0)) # ~0.738 in [0.62..0.85]
	ov._end_throttle_drag()
	_assert_eq(ov_done[0], "V11", "V11 completes both minigames via direct throttle drag")

	# 5. V12 Kapal Bocor di Kali: 1/2 ship_leaks (3 bocor) -> 2/2 ship_bail (tap-tap pompa 4x)
	ov_sub[0] = 0
	ov_done[0] = ""
	ov.setup(GameManager.get_vehicle_config("V12"))
	for l_i: int in SpecialMinigameOverlay.SHIP_TARGET_PLUGS:
		if ov.current_stage_num != 1:
			break
		ov._plug_ship_leak(l_i)
	_assert_eq(ov.minigame_kind, "ship_bail", "V12 stage 2 is ship_bail")
	_assert_eq(ov._action_row.visible, false, "V12 ship_bail hides bottom buttons")
	for _sb_i: int in 4:
		if ov_done[0] == "V12":
			break
		ov._handle_ship_bail_tap(Vector2(370.0, 200.0))
	_assert_eq(ov_done[0], "V12", "V12 completes both minigames via direct pump taps")

	# 6. V13 Tank: 1/2 tank_belt (drag-snap rantai) -> 2/2 tank_cork (tarik gabus kanan)
	ov_done[0] = ""
	ov.setup(GameManager.get_vehicle_config("V13"))
	for _tb_i: int in 2:
		if ov.current_stage_num != 1:
			break
		ov._snap_belt_link(_tb_i)
	_assert_eq(ov.minigame_kind, "tank_cork", "V13 stage 2 is tank_cork")
	ov._pop_tank_cork()
	_assert_eq(ov_done[0], "V13", "V13 completes both unique minigames")

	# 7. V14 Buldozer: 1/2 dozer_mud (gosok lumpur) -> 2/2 dozer_rocks (lempar batu)
	ov_done[0] = ""
	ov.setup(GameManager.get_vehicle_config("V14"))
	for _dm_i: int in 5:
		if ov.current_stage_num != 1:
			break
		ov._mud_cleaned[_dm_i] = true
	ov._scrub_mud_at(Vector2(-999.0, -999.0))
	_assert_eq(ov.minigame_kind, "dozer_rocks", "V14 stage 2 is dozer_rocks")
	for _dr_i: int in 3:
		if ov_done[0] == "V14":
			break
		ov._flick_rock(_dr_i, Vector2(0.0, -1.0))
	_assert_eq(ov_done[0], "V14", "V14 completes both unique minigames")

	# 8. V15 Forklift: 1/2 fork_stack (jatuhkan kardus) -> 2/2 fork_crank (putar roda kerek)
	ov_done[0] = ""
	ov.setup(GameManager.get_vehicle_config("V15"))
	for _fs_i: int in 2:
		if ov.current_stage_num != 1:
			break
		ov._stack_crate_x = 0.0
		ov._handle_fork_stack_tap()
	_assert_eq(ov.minigame_kind, "fork_crank", "V15 stage 2 is fork_crank")
	ov._crank_pct = 1.0
	ov._advance_stage()
	_assert_eq(ov_done[0], "V15", "V15 completes both unique minigames")

	# 9. V16 Gerobak Sorong: 1/2 barrow_nails (cabut paku atas) -> 2/2 barrow_toss (ketapel karung semen)
	ov_done[0] = ""
	ov.setup(GameManager.get_vehicle_config("V16"))
	for _bn_i: int in 3:
		if ov.current_stage_num != 1:
			break
		ov._pop_nail(_bn_i)
	_assert_eq(ov.minigame_kind, "barrow_toss", "V16 stage 2 is barrow_toss")
	for _bt_i: int in 2:
		if ov_done[0] == "V16":
			break
		ov._toss_tray_x = 0.0
		ov._toss_aim_vec = Vector2(0.0, 0.72)
		ov._launch_cement_sack()
	_assert_eq(ov_done[0], "V16", "V16 completes both unique minigames")

	# 10. V17 UFO: 1/2 ufo_wires (sambung kabel neon) -> 2/2 ufo_simon (ikuti pola cahaya alien)
	ov_done[0] = ""
	ov.setup(GameManager.get_vehicle_config("V17"))
	for _uw_i: int in 2:
		if ov.current_stage_num != 1:
			break
		ov._snap_wire(_uw_i)
	_assert_eq(ov.minigame_kind, "ufo_simon", "V17 stage 2 is ufo_simon")
	ov._simon_demo_active = false
	for _us_i: int in 3:
		if ov_done[0] == "V17":
			break
		var want_i: int = ov._simon_seq[ov._simon_input_idx]
		ov._simon_input_idx += 1
		if ov._simon_input_idx >= 3:
			ov._advance_stage()
		else:
			_assert_true(want_i >= 0 and want_i <= 2, "V17 simon step valid")
	_assert_eq(ov_done[0], "V17", "V17 completes both unique minigames")

	# Uji seluruh upgrade peralatan (wrench, patch, compressor) ikut berdampak pada kendaraan spesial!
	var prev_upg: Dictionary = SaveManager.get_state().get("upgrades", {}).duplicate(true)
	SaveManager.get_state()["upgrades"]["patch_level"] = 10
	SaveManager.get_state()["upgrades"]["compressor_level"] = 10
	SaveManager.get_state()["upgrades"]["wrench_level"] = 10
	ov.setup(GameManager.get_vehicle_config("V09"))
	_assert_true(ov._heli_zone_half_rad > SpecialMinigameOverlay.HELI_ZONE_HALF_RAD + 0.15, "patch_level widens V09 heli rotor lock zone")
	ov.setup(GameManager.get_vehicle_config("V11"))
	ov._enter_substage(2)
	_assert_true(ov._plane_zone_min < SpecialMinigameOverlay.PLANE_ZONE_MIN - 0.05 and ov._plane_zone_max > SpecialMinigameOverlay.PLANE_ZONE_MAX + 0.05, "compressor_level widens V11 plane throttle safe zone")
	ov.setup(GameManager.get_vehicle_config("V12"))
	ov._enter_substage(2)
	_assert_true(ov._ship_bail_tap_gain > SpecialMinigameOverlay.SHIP_BAIL_TAP_GAIN + 0.08, "compressor_level increases V12 bail power per tap")
	var double_hits_seen: int = 0
	for _dt_i: int in 25:
		if ov._roll_double_action():
			double_hits_seen += 1
	_assert_true(double_hits_seen >= 10, "wrench_level enables double action rolls on special vehicles")
	SaveManager.get_state()["upgrades"] = prev_upg

	ov.queue_free()
	await get_tree().process_frame


func root_add_temp(n: Node) -> void:
	get_tree().root.add_child(n)


func _test_main_scene_gameplay_modals_back_and_orphans() -> void:
	# Gunakan path save terisolasi agar tes tidak mengotori data pemain asli
	var prev_path: String = SaveManager.save_path
	SaveManager.save_path = TEST_SAVE_PATH
	_cleanup_test_save_files([TEST_SAVE_PATH, TEST_SAVE_PATH + ".tmp", TEST_SAVE_PATH + ".bak"])
	SaveManager.reset_to_new_game()

	var main_scene: PackedScene = load("res://scenes/Main.tscn") as PackedScene
	_assert_true(main_scene != null, "Main.tscn loads")
	var main_inst: Main = main_scene.instantiate() as Main
	get_tree().root.add_child(main_inst)

	# Tunggu startup warmup selesai
	for _i: int in 12:
		await get_tree().process_frame
		if main_inst.is_warmup_done():
			break
	_assert_true(main_inst.is_warmup_done(), "Main startup warmup completes")

	# Pastikan tidak ada SubViewport produksi memakai MSAA != DISABLED
	for node in main_inst.find_children("*", "SubViewport", true, false):
		var sv: SubViewport = node as SubViewport
		_assert_eq(sv.msaa_3d, Viewport.MSAA_DISABLED, "SubViewport msaa_3d disabled")

	# Regresi performa: seluruh kendaraan V01..V07 sudah pre-warmed saat startup, dan WorkbenchSubViewport mati di Main Menu!
	for vid: String in ["V01", "V02", "V03", "V04", "V05", "V06", "V07"]:
		_assert_true(MeshFactory._mesh_cache.has("vehicle_body_" + vid), "Startup prewarms vehicle body mesh " + vid)
		_assert_true(MeshFactory._mesh_cache.has("wheel_v2_" + vid), "Startup prewarms vehicle wheel mesh " + vid)
	_assert_eq(main_inst.ui.workbench_subviewport.render_target_update_mode, SubViewport.UPDATE_DISABLED, "WorkbenchSubViewport disabled on Main Menu")
	_assert_eq(main_inst.ui.workbench_3d.is_processing(), false, "Workbench3D does not tick on Main Menu")
	_assert_eq(main_inst.workshop.camera_rig.is_processing(), false, "CameraRig3D does not tick when idle (no shake)")

	# Cek layering CanvasLayer sesuai Android Guide §A.3.3
	_assert_true(main_inst.ui.hud_layer.layer < main_inst.ui.menu_layer.layer, "HudLayer < MenuLayer")
	_assert_true(main_inst.ui.menu_layer.layer < main_inst.ui.modal_layer.layer, "MenuLayer < ModalLayer")
	_assert_true(main_inst.ui.modal_layer.layer < main_inst.ui.system_layer.layer, "ModalLayer < SystemLayer")

	# Cek tombol Back pada MainMenu membuka ConfirmExit, lalu Back kedua menutup ConfirmExit
	main_inst.ui.handle_back_request()
	_assert_eq(main_inst.ui.get_top_modal_id(), "confirm_exit", "Back on MainMenu opens confirm_exit")
	main_inst.ui.handle_back_request()
	_assert_eq(main_inst.ui.has_open_modal(), false, "Second Back closes confirm_exit")

	# Cek buka-tutup Shop & Settings berkali-kali tidak membocorkan Orphan Node
	await get_tree().process_frame
	var orphan_before: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	for _k: int in 5:
		main_inst.ui.open_shop(false)
		main_inst.ui.open_settings()
		main_inst.ui.handle_back_request() # tutup settings
		main_inst.ui.handle_back_request() # tutup shop
	await get_tree().process_frame
	var orphan_after: int = int(Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT))
	_assert_true(orphan_after <= orphan_before, "No orphan node leak across open/close cycles")

	# Simulasi 1 shift penuh: beli upgrade, selesaikan kendaraan, pause via focus_out, dan reset
	GameManager.add_money(50000)
	_assert_true(GameManager.buy_upgrade("wrench_level"), "Buy wrench_level succeeds")
	_assert_eq(GameManager.get_upgrade_level("wrench_level"), 2, "Wrench level incremented to 2")
	_assert_eq(GameManager.buy_or_equip_cosmetic("tent", "tent_pecel"), false, "Refuses tent_pecel when money < 75000")
	GameManager.add_money(50000)
	_assert_true(GameManager.buy_or_equip_cosmetic("tent", "tent_pecel"), "Buy & equip tent_pecel succeeds")
	_assert_eq(GameManager.get_equipped_cosmetic("tent"), "tent_pecel", "tent_pecel equipped")

	# Uji 6 kategori kosmetik & bonus pasifnya
	_assert_eq(GameManager.get_total_cosmetic_count(), 30, "Total cosmetics == 30 across 6 categories")
	GameManager.add_money(3000000)
	_assert_true(GameManager.buy_or_equip_cosmetic("sign", "sign_neon"), "Buy sign_neon succeeds")
	_assert_true(GameManager.buy_or_equip_cosmetic("outfit", "outfit_racing"), "Buy outfit_racing succeeds")
	_assert_true(GameManager.buy_or_equip_cosmetic("pet", "pet_parrot"), "Buy pet_parrot succeeds")
	_assert_true(GameManager.buy_or_equip_cosmetic("decor", "decor_bensin"), "Buy decor_bensin succeeds")
	_assert_true(GameManager.buy_or_equip_cosmetic("lamp", "lamp_spot"), "Buy lamp_spot succeeds")
	_assert_eq(GameManager.get_cosmetic_tip_bonus(), 1000 + 2500 + 800 + 1800, "Combined cosmetic tip bonus exact")
	_assert_approx(GameManager.get_cosmetic_shift_bonus_sec(), 2.0, 0.01, "pet_parrot adds +2s shift")
	_assert_approx(GameManager.get_double_bolt_chance(), 0.18, 0.001, "outfit_racing adds +8% double bolt chance")
	_assert_true(GameManager.buy_or_equip_cosmetic("pet", "pet_shiba"), "Buy pet_shiba succeeds")
	_assert_true(GameManager.buy_or_equip_cosmetic("decor", "decor_coffee"), "Buy decor_coffee succeeds")
	_assert_true(GameManager.buy_or_equip_cosmetic("lamp", "lamp_lantern"), "Buy lamp_lantern succeeds")
	_assert_approx(GameManager.get_cosmetic_patience_slow_bonus(), 0.19, 0.001, "Shiba + Coffee + Lantern slow patience by 19%")

	# Cek tombol kategori pada Tab Dekorasi di Shop memenuhi ukuran sentuh >= 48x48 dan masuk layar
	main_inst.ui.open_shop(false)
	main_inst.ui.shop_tabs.current_tab = 1
	await get_tree().process_frame
	var shop_screen_rect := Rect2(Vector2.ZERO, main_inst.get_viewport().get_visible_rect().size)
	for cat_k: String in GameManager.COSMETIC_CATEGORY_ORDER:
		main_inst.ui._on_cosmetic_category_selected(cat_k)
		await get_tree().process_frame
		var cbtn: Button = main_inst.ui._cosmetic_cat_buttons[cat_k] as Button
		var cr: Rect2 = cbtn.get_global_rect()
		_assert_true(cr.size.x >= 48.0 and cr.size.y >= 48.0, "Cosmetic cat button >= 48x48: " + cat_k)
		_assert_true(shop_screen_rect.encloses(cr), "Cosmetic cat button inside viewport: " + cat_k)
	main_inst.ui.close_all_modals()
	await get_tree().process_frame

	main_inst.start_new_shift()
	await get_tree().process_frame
	_assert_true(GameManager.is_shift_active, "Shift active after start_new_shift")
	_assert_eq(main_inst.ui.workbench_subviewport.render_target_update_mode, SubViewport.UPDATE_ONCE, "WorkbenchSubViewport uses UPDATE_ONCE during idle Stage 0")
	_assert_eq(main_inst.ui.workbench_3d.is_processing(), false, "Workbench3D idle during Stage 0")

	# Cek Back saat gameplay membuka PauseModal, dan Back kedua melanjutkan kerja
	main_inst.ui.handle_back_request()
	_assert_eq(main_inst.ui.get_top_modal_id(), "pause", "Back in gameplay opens pause")
	_assert_eq(get_tree().paused, true, "SceneTree paused while pause modal open")
	_assert_eq(main_inst.ui.workbench_subviewport.render_target_update_mode, SubViewport.UPDATE_DISABLED, "WorkbenchSubViewport disabled while modal open")
	main_inst.ui.handle_back_request()
	_assert_eq(main_inst.ui.has_open_modal(), false, "Back closes pause")
	_assert_eq(get_tree().paused, false, "SceneTree unpaused after closing pause")

	# Cek Stage 1 mengaktifkan WorkbenchSubViewport tanpa memproses Stage1Bolts tiap frame saat tidak terkunci
	main_inst.ui.set_active_stage(1)
	main_inst.ui.stage_1.setup(4)
	_assert_eq(main_inst.ui.workbench_subviewport.render_target_update_mode, SubViewport.UPDATE_WHEN_VISIBLE, "WorkbenchSubViewport active during Stage 1")
	_assert_eq(main_inst.ui.workbench_3d.is_processing(), true, "Workbench3D active during Stage 1")
	_assert_eq(main_inst.ui.stage_1.is_processing(), false, "Stage1Bolts does not poll _process when unlocked")

	# Cek Stage 2 & Stage 3 aktif & dapat diselesaikan untuk kendaraan
	main_inst._try_spawn_vehicle()
	await get_tree().process_frame
	_assert_true(main_inst._queue[0] != null, "Vehicle spawned into Slot 1")
	main_inst._complete_vehicle_at_slot(0, true)
	_assert_eq(GameManager.shift_vehicles_served, 1, "Served count incremented")
	_assert_true(GameManager.shift_earned_money > 0, "Shift earned money > 0")

	# Cek IAP sultan_pack via AdsManager simulation
	AdsManager.purchase_iap("sultan_pack")
	await get_tree().create_timer(0.7, true, false, true).timeout
	_assert_eq(GameManager.is_ads_removed(), true, "sultan_pack removes ads")
	_assert_eq(GameManager.has_sultan_pack(), true, "sultan_pack unlocked")
	_assert_eq(GameManager.get_equipped_cosmetic("tent"), "tent_sultan", "sultan_pack equips tent_sultan")

	# Cek ErrorScreen kebal terhadap tombol Back
	main_inst.ui.show_fatal_error("Uji error screen")
	main_inst.ui.handle_back_request()
	_assert_eq(main_inst.ui.error_screen.visible, true, "ErrorScreen cannot be dismissed by Back")
	main_inst.ui.error_screen.visible = false

	# Cek target sentuh >= 48x48 dan seluruh tombol terlihat berada dalam layar
	var screen_rect := Rect2(Vector2.ZERO, main_inst.get_viewport().get_visible_rect().size)
	for node in main_inst.find_children("*", "Button", true, false):
		var btn: Button = node as Button
		if btn.is_visible_in_tree():
			var r: Rect2 = btn.get_global_rect()
			_assert_true(r.size.x >= 48.0 and r.size.y >= 48.0, "Touch target >= 48x48 for " + btn.name)
			_assert_true(screen_rect.encloses(r), "Button inside viewport: " + btn.name)

	# Cek progresi Hari 1 -> Hari 10+
	for _d: int in 9:
		GameManager.advance_to_next_day()
	_assert_eq(GameManager.get_current_day(), 10, "Progressed cleanly to Day 10")
	_assert_eq(GameManager.get_available_vehicles_for_day(GameManager.get_current_day()).size(), 17, "All 17 vehicles active at Day 10")

	# Regresi: bangkrut di Hari 10 -> tutup bengkel -> bar kesabaran tersembunyi -> toko pasca-shift ->
	# tombol Menu Utama / Back tidak membekukan layar di HUD mati, dan tombol Mulai Hari Berikutnya aktif penuh!
	main_inst.start_new_shift()
	for slot_i: int in 3:
		var v_cfg: Dictionary = GameManager.get_vehicle_config(["V04", "V05", "V06"][slot_i])
		var v_inst: Vehicle3D = main_inst.workshop.acquire_vehicle(v_cfg)
		main_inst._queue[slot_i] = v_inst
		v_inst.slot_index = slot_i
		v_inst.global_position = WorkshopScene3D.SLOT_POSITIONS[slot_i]
	main_inst.ui.update_patience_bars(main_inst._queue, main_inst.workshop.camera_rig.camera, 1.0)
	main_inst._end_shift(true)
	_assert_eq(main_inst.ui.recap_modal.visible, true, "Bankrupt opens daily recap modal")
	for slot_i: int in 3:
		_assert_eq(main_inst.ui._patience_cards[slot_i].visible, false, "Patience bar hidden after shift ends")

	# Simulasikan klik "Lanjut ke Toko & Hari Berikutnya" + interstitial selesai
	SaveManager.get_state()["is_ads_removed"] = true
	main_inst.ui._on_recap_continue_pressed()
	_assert_eq(GameManager.get_current_day(), 11, "Continuing from recap advances to Day 11")
	_assert_eq(main_inst.ui.shop_modal.visible, true, "Post-day shop opens after recap")
	_assert_eq(main_inst.ui.shop_next_day_btn.visible, true, "Next day button visible in post-day shop")

	# Klik Kembali / Back di toko pasca-shift harus aman kembali ke Menu Utama (anti-freeze!)
	main_inst.ui.handle_back_request()
	_assert_eq(main_inst.ui.shop_modal.visible, false, "Back closes post-day shop")
	_assert_eq(main_inst.ui.main_menu_panel.visible, true, "Closing post-day shop returns cleanly to Main Menu")
	_assert_eq(main_inst.ui.hud_root.visible, false, "Dead HUD hidden after closing post-day shop")

	# Buka toko pasca-shift lagi dan klik "Mulai Hari Berikutnya" -> Hari 11 langsung aktif normal
	main_inst.ui.open_shop(true)
	main_inst.ui.shop_next_day_btn.pressed.emit()
	_assert_eq(GameManager.is_shift_active, true, "Next day shift becomes active")
	_assert_eq(GameManager.current_reputation, GameManager.MAX_REPUTATION, "Reputation restored on next day")
	_assert_eq(main_inst.ui.day_hud_label.text, "Hari 11", "HUD day updated to Hari 11")
	_assert_eq(main_inst.ui.shop_modal.visible, false, "Shop closed on next day start")
	_assert_eq(get_tree().paused, false, "Tree unpaused on next day start")

	# Uji bonus +30% kesabaran saat pelanggan mulai dilayani di Slot 1 (tidak langsung kabur)
	var v_wait: Vehicle3D = main_inst.workshop.acquire_vehicle(GameManager.get_vehicle_config("V04"))
	main_inst._queue[0] = v_wait
	v_wait.slot_index = 0
	v_wait.patience_remaining = v_wait.patience_max * 0.10
	main_inst._begin_work_on_slot1()
	_assert_approx(v_wait.get_patience_ratio(), 0.40, 0.005, "Serving a waiting customer at 10% patience boosts it by +30% to 40%")
	_assert_eq(v_wait.has_started_service, true, "Customer marked as service started")

	# Jika kendaraan di belakangnya kabur, pelanggan yang sedang dilayani tidak mendapat bonus dobel
	var v_behind: Vehicle3D = main_inst.workshop.acquire_vehicle(GameManager.get_vehicle_config("V02"))
	main_inst._queue[1] = v_behind
	v_behind.slot_index = 1
	v_wait.patience_remaining = v_wait.patience_max * 0.25
	main_inst._handle_impatient_vehicles([1])
	_assert_approx(v_wait.get_patience_ratio(), 0.25, 0.005, "Already-served customer does not receive duplicate +30% patience boost")

	# Bonus +30% terbatasi maksimum 100% (tidak melebihi patience_max)
	var v_high: Vehicle3D = main_inst.workshop.acquire_vehicle(GameManager.get_vehicle_config("V03"))
	main_inst._queue[0] = v_high
	v_high.slot_index = 0
	v_high.patience_remaining = v_high.patience_max * 0.85
	main_inst._begin_work_on_slot1()
	_assert_approx(v_high.get_patience_ratio(), 1.0, 0.001, "Service-start patience bonus clamps cleanly at 100%")

	# Uji maju antrean (Slot 2 -> Slot 1): +15% sabar, sedangkan masuk Slot 0 (mulai dilayani) tetap +30% (bukan +45%)
	main_inst._clear_all_queued_vehicles()
	var v_mid: Vehicle3D = main_inst.workshop.acquire_vehicle(GameManager.get_vehicle_config("V04"))
	var v_back: Vehicle3D = main_inst.workshop.acquire_vehicle(GameManager.get_vehicle_config("V05"))
	main_inst._queue[0] = null
	main_inst._queue[1] = v_mid
	v_mid.slot_index = 1
	v_mid.patience_remaining = v_mid.patience_max * 0.20
	main_inst._queue[2] = v_back
	v_back.slot_index = 2
	v_back.patience_remaining = v_back.patience_max * 0.40
	main_inst._compact_queue_and_advance()
	_assert_approx(v_mid.get_patience_ratio(), 0.50, 0.005, "Advancing from Slot 1 to Slot 0 (served) adds +30%, NOT +45%")
	_assert_approx(v_back.get_patience_ratio(), 0.55, 0.005, "Advancing from Slot 2 to Slot 1 (still waiting) adds +15%")

	# Uji loncat langsung Slot 2 -> Slot 0 (mulai dilayani): tetap hanya +30%, bukan +45%
	main_inst._clear_all_queued_vehicles()
	var v_jump: Vehicle3D = main_inst.workshop.acquire_vehicle(GameManager.get_vehicle_config("V06"))
	main_inst._queue[0] = null
	main_inst._queue[1] = null
	main_inst._queue[2] = v_jump
	v_jump.slot_index = 2
	v_jump.patience_remaining = v_jump.patience_max * 0.20
	main_inst._compact_queue_and_advance()
	_assert_approx(v_jump.get_patience_ratio(), 0.50, 0.005, "Jumping directly from Slot 2 to Slot 0 (served) adds +30%, NOT +45%")

	# Uji animasi mekanik per step (Stage 1 Buka Baut -> Stage 2 Tambal -> Stage 3 Pompa -> Celebrate -> Idle)
	var ws: WorkshopScene3D = main_inst.workshop
	ws.reset_mechanic_to_idle()
	_assert_eq(ws.get_mechanic_stage(), WorkshopScene3D.MechanicStage.IDLE, "Mechanic starts in IDLE after reset")
	ws.set_mechanic_stage(WorkshopScene3D.MechanicStage.BOLTS, "V04")
	ws.trigger_mechanic_bolt_turn()
	for _s1_f: int in 25:
		ws._process(0.04)
	_assert_eq(ws.get_mechanic_stage(), WorkshopScene3D.MechanicStage.BOLTS, "Mechanic enters Stage 1 BOLTS")
	_assert_true(ws._char_root.position.distance_to(WorkshopScene3D.MECH_POS_STAGE1) < 0.08, "Mechanic walks to Stage 1 vehicle wheel station")
	_assert_true(ws._char_wrench_mi.visible and not ws._char_mallet_mi.visible and not ws._char_nozzle_mi.visible, "Mechanic holds wrench in Stage 1")

	# Transisi Stage 1 -> Stage 2 (menggendong ban mini saat berlari, lalu pakai palu karet + ban kerja saat tiba)
	ws.set_mechanic_stage(WorkshopScene3D.MechanicStage.PATCH, "V04")
	ws._process(0.04)
	_assert_true(ws._char_carried_tire_mi.visible, "Mechanic carries mini tire while running to Stage 2 mat")
	for _s2_f: int in 30:
		ws._process(0.04)
	_assert_true(ws._char_root.position.distance_to(WorkshopScene3D.MECH_POS_STAGE2) < 0.08, "Mechanic arrives at Stage 2 work mat")
	_assert_true(ws._char_mallet_mi.visible and ws._work_tire_node.visible and not ws._char_carried_tire_mi.visible, "Mechanic holds patch mallet beside work tire in Stage 2")

	# Transisi Stage 2 -> Stage 3 (kompresor, selang udara, & ban mengembang mengikuti PSI)
	ws.trigger_mechanic_patch_slam(true)
	ws.set_mechanic_stage(WorkshopScene3D.MechanicStage.PUMP, "V04")
	ws.update_mechanic_pump(0.0, false)
	for _s3_f: int in 25:
		ws._process(0.04)
	var flat_y: float = ws._work_tire_mesh.scale.y
	_assert_true(ws._char_root.position.distance_to(WorkshopScene3D.MECH_POS_STAGE3) < 0.08, "Mechanic arrives at Stage 3 compressor station")
	_assert_true(ws._char_nozzle_mi.visible and ws._air_hose_seg1.visible and ws._work_tire_node.visible, "Mechanic holds air nozzle with hose in Stage 3")
	ws.update_mechanic_pump(0.72, true)
	ws.trigger_mechanic_pump_stroke()
	ws._process(0.04)
	_assert_true(ws._work_tire_mesh.scale.y > flat_y + 0.35, "Work tire visually inflates in Stage 3 as PSI rises")

	# Selebrasi & kembali tenang ke skala Vector3.ONE (bebas scale drift)
	ws.set_mechanic_stage(WorkshopScene3D.MechanicStage.IDLE)
	ws.trigger_mechanic_celebrate()
	for _sc_f: int in 35:
		ws._process(0.04)
	_assert_approx(ws._char_root.scale.x, 1.0, 0.01, "Mechanic scale returns cleanly to 1.0 after celebration")
	_assert_approx(ws._char_root.scale.y, 1.0, 0.01, "Mechanic vertical scale returns cleanly to 1.0 after celebration")
	ws.reset_mechanic_to_idle()
	_assert_true(not ws._work_tire_node.visible and not ws._air_hose_seg1.visible, "Work props hide cleanly on idle reset")

	# Uji Rolling Door 3D Main Menu, 4 tombol vertikal (Mulai, Toko & Upgrade, Pengaturan, Credits), & modal Credits
	main_inst._on_return_to_menu()
	for _rd_c: int in 25:
		ws._process(0.05)
	_assert_true(ws.is_rolling_door_closed(), "Rolling door targets closed on Main Menu")
	_assert_true(ws._rolling_door_slats_mi.visible and ws._rolling_door_sign_node.visible, "3D rolling door slats and TUTUP sign visible when closed")
	_assert_eq(main_inst.ui.menu_play_btn.text, "Mulai", "Main menu has Mulai button")
	_assert_eq(main_inst.ui.menu_shop_btn.text, "Toko & Upgrade", "Main menu has Toko & Upgrade button")
	_assert_eq(main_inst.ui.menu_settings_btn.text, "Pengaturan", "Main menu has Pengaturan button")
	_assert_eq(main_inst.ui.menu_credits_btn.text, "Credits", "Main menu has Credits button")
	await get_tree().process_frame
	await get_tree().process_frame
	var menu_items: Array[Button] = [
		main_inst.ui.menu_play_btn,
		main_inst.ui.menu_shop_btn,
		main_inst.ui.menu_settings_btn,
		main_inst.ui.menu_credits_btn,
	]
	for m_i: int in menu_items.size():
		var mb: Button = menu_items[m_i]
		_assert_true(mb.flat and mb.action_mode == BaseButton.ACTION_MODE_BUTTON_RELEASE, "Rolling menu item %d is text-only & release-activated" % m_i)
		_assert_true(mb.size.y >= 46.0, "Rolling menu item %d touch target height >= 46 px" % m_i)
		if m_i > 0:
			var prev_r: Rect2 = menu_items[m_i - 1].get_global_rect()
			var cur_r: Rect2 = mb.get_global_rect()
			_assert_true((cur_r.position.y - prev_r.end.y) >= 12.0, "Anti-mistap dead-zone >= 12 px between menu item %d and %d" % [m_i - 1, m_i])

	# Buka modal Credits & tutup kembali
	main_inst.ui.open_credits()
	_assert_eq(main_inst.ui.get_top_modal_id(), "credits", "Credits modal opens on stack")
	_assert_true(main_inst.ui.credits_modal.visible, "Credits modal visible when opened")
	main_inst.ui.close_top_modal()
	_assert_true(not main_inst.ui.credits_modal.visible, "Credits modal closes cleanly")

	# Buka Toko dari Main Menu -> Rolling Door terbuka agar preview interior terlihat, tutup -> menutup kembali
	main_inst.ui.open_shop(false)
	_assert_true(not ws.is_rolling_door_closed(), "Rolling door opens when browsing Shop from Main Menu")
	main_inst.ui.close_top_modal()
	_assert_true(ws.is_rolling_door_closed(), "Rolling door closes again when returning from Shop to Main Menu")

	# Mulai shift -> Rolling Door terbuka penuh & sungai di belakang mengalir
	main_inst.start_new_shift()
	var boat_x0: float = ws._river_boat_node.position.x
	for _rd_o: int in 25:
		ws._process(0.05)
	_assert_true(not ws.is_rolling_door_closed() and not ws._rolling_door_slats_mi.visible, "Rolling door rolls fully open when shift starts")
	_assert_true(ws._river_ripples.size() >= 6 and ws._river_boat_node != null, "3D river ripples and wooden boat exist behind workshop")
	_assert_true(ws._river_boat_node.position.x != boat_x0, "3D river boat drifts smoothly along the river")
	_assert_eq(main_inst.ui.main_menu_panel.get_child_count(), 1, "Main menu has only bottom RollingDoorMenuCard without top title banner")

	# Uji integrasi kendaraan absurd di antrean biasa (V08 di jalan + V12 kapal laut di sungai!)
	main_inst.start_new_shift()
	_assert_true(main_inst._try_spawn_vehicle("V08"), "V08 train joins regular Slot 0 queue")
	var q_train: Vehicle3D = main_inst._queue[0]
	_assert_true(q_train != null and q_train.vehicle_id == "V08", "V08 occupies queue slot 0")
	_assert_eq(main_inst.ui.special_overlay.visible, true, "2-stage special minigame opens automatically when V08 hits Slot 0")
	_assert_eq(main_inst.ui.special_overlay.current_stage_num, 1, "V08 opens at stage 1/2")
	_assert_eq(main_inst.ui.workbench_subviewport.render_target_update_mode, SubViewport.UPDATE_WHEN_VISIBLE, "WorkbenchSubViewport renders 3D special workbench during absurd minigame")
	_assert_eq(main_inst.ui.workbench_3d.is_processing(), false, "Regular Workbench3D pauses during absurd minigame")
	_assert_eq(main_inst.ui.special_workbench_3d.is_processing(), true, "SpecialWorkbench3D ticks during absurd minigame")
	for mk: String in MeshFactory._tri_counts.keys():
		if mk.begins_with("swb_"):
			_assert_true(int(MeshFactory._tri_counts[mk]) <= 2000, "SpecialWorkbench mesh <= 2000 tris: " + mk)

	# Kapal laut V12 ikut antrean (Slot 1) tetapi secara visual berlayar di sungai belakang toko!
	_assert_true(main_inst._try_spawn_vehicle("V12"), "V12 ship joins regular Slot 1 queue")
	var q_ship: Vehicle3D = main_inst._queue[1]
	_assert_true(q_ship != null and q_ship.vehicle_id == "V12", "V12 occupies queue slot 1")
	var ship_local: Vector3 = main_inst.workshop._workshop_root.to_local(main_inst.workshop.get_river_ship_rest_pos())
	_assert_true(ship_local.z < -4.5, "V12 queue target stays in river behind workshop")

	# Tambahkan mobil biasa V02 di Slot 2 sebelum tick spawn timer agar antrean 3 slot penuh deterministik
	_assert_true(main_inst._try_spawn_vehicle("V02"), "V02 regular car queues behind V12")

	# Patience bar kendaraan (kereta & kapal) tetap berkurang normal selama shift berjalan
	var train_p0: float = q_train.patience_remaining
	var ship_p0: float = q_ship.patience_remaining
	main_inst._process(1.0)
	_assert_true(q_train.patience_remaining < train_p0, "V08 queue patience drains normally")
	_assert_true(q_ship.patience_remaining < ship_p0, "V12 queue patience drains normally")
	main_inst.ui.update_patience_bars(main_inst._queue, main_inst.workshop.camera_rig.camera, 1.0)
	_assert_eq(main_inst.ui._patience_cards[0].visible, true, "Patience bar visible for V08 train")
	_assert_eq(main_inst.ui._patience_cards[1].visible, true, "Patience bar visible for V12 ship")

	# Selesaikan V08 -> V12 maju ke Slot 0 (buka 2-stage minigame kapal!), V02 ke Slot 1!
	var money_before_tr: int = GameManager.get_money()
	var served_before_tr: int = GameManager.shift_vehicles_served
	main_inst._on_special_minigame_completed("V08", true)
	_assert_true(GameManager.get_money() > money_before_tr, "Completing V08 awards payout")
	_assert_eq(GameManager.shift_vehicles_served, served_before_tr + 1, "Served count increments for V08")
	_assert_eq(main_inst._queue[0].vehicle_id, "V12", "V12 ship advances to Slot 0 in unified queue")
	_assert_eq(main_inst._queue[1].vehicle_id, "V02", "V02 advances to Slot 1")
	_assert_eq(main_inst.ui.special_overlay.visible, true, "V12 starts its 2-stage minigame at Slot 0")
	_assert_eq(main_inst.ui.special_overlay.vehicle_id, "V12", "Special overlay switched to V12")

	# Selesaikan tahap 1 kapal -> semprotan air bocor mati; selesaikan kapal -> kembali ke Stage 1 mobil V02!
	main_inst._on_special_substage_completed("V12", 1)
	_assert_eq(q_ship._special_rig._leak_jet_node.visible, false, "V12 water leak jet hides after stage 1/2")
	main_inst._on_special_minigame_completed("V12", true)
	_assert_eq(q_ship.is_departing, true, "V12 sails away after completion")
	_assert_eq(main_inst._queue[0].vehicle_id, "V02", "Regular V02 advances to Slot 0 after V12")
	_assert_eq(main_inst.ui.special_overlay.visible, false, "Special overlay hides when regular car starts")
	_assert_eq(main_inst.ui.stage_1.visible, true, "Regular Stage 1 bolts resumes for V02")

	# Jika kesabaran kendaraan absurd habis, reputasi berkurang 1 seperti kendaraan biasa!
	main_inst._clear_all_queued_vehicles()
	var rep_before_exp: int = GameManager.current_reputation
	main_inst._try_spawn_vehicle("V09")
	main_inst._queue[0].patience_remaining = 0.01
	main_inst._process(0.1)
	_assert_eq(GameManager.current_reputation, rep_before_exp - 1, "Expired absurd vehicle reduces reputation by 1 heart")

	# Uji Debug Mode (F1): buka panel, waktu & kesabaran membeku, lompat langsung ke tahap 2 spesial & tahap 3 reguler, lalu reset normal
	var f1_ev := InputEventKey.new()
	f1_ev.keycode = KEY_F1
	f1_ev.pressed = true
	main_inst.ui._input(f1_ev)
	_assert_eq(main_inst.ui.debug_panel.visible, true, "F1 opens DebugPanel")
	_assert_eq(main_inst._debug_infinite_time, true, "F1 enables infinite time mode")
	_assert_eq(main_inst.ui.timer_label.text, "∞", "Timer displays ∞ in debug infinite time")

	main_inst.ui.debug_spawn_requested.emit("V12", 2)
	_assert_eq(main_inst.ui.special_overlay.vehicle_id, "V12", "Debug spawns V12 ship")
	_assert_eq(main_inst.ui.special_overlay.current_stage_num, 2, "Debug jumps V12 straight to stage 2/2")
	var dbg_t0: float = main_inst._shift_time_left
	var dbg_p0: float = main_inst._queue[0].patience_remaining
	main_inst._process(99.0)
	_assert_approx(main_inst._shift_time_left, dbg_t0, 0.001, "Debug infinite time freezes shift clock")
	_assert_approx(main_inst._queue[0].patience_remaining, dbg_p0, 0.001, "Debug infinite time freezes patience drain")

	main_inst.ui.debug_spawn_requested.emit("V04", 3)
	_assert_eq(main_inst.ui.stage_3.visible, true, "Debug jumps regular V04 straight to Stage 3 pump")

	# Uji 5 kendaraan spesial baru V13..V17 (mesh <= 2000 tris, antrean, debug jump tahap 1/2 & 2/2, translasi EN)
	for nvid: String in ["V13", "V14", "V15", "V16", "V17"]:
		_assert_true(GameManager.is_special_vehicle(nvid), nvid + " recognized as special vehicle")
		var ncfg: Dictionary = GameManager.get_special_vehicle_config(nvid)
		_assert_true(not ncfg.is_empty(), nvid + " has special config")
		main_inst.ui.debug_spawn_requested.emit(nvid, 1)
		_assert_eq(main_inst._queue[0].vehicle_id, nvid, nvid + " spawns in queue slot 0")
		_assert_eq(main_inst.ui.special_overlay.visible, true, nvid + " opens special overlay stage 1/2")
		_assert_eq(main_inst.ui.special_overlay.current_stage_num, 1, nvid + " starts at stage 1/2")
		_assert_eq(main_inst.ui.special_overlay.minigame_kind, str(ncfg["minigame_1"]), nvid + " binds stage 1 minigame")
		main_inst.ui.debug_spawn_requested.emit(nvid, 2)
		_assert_eq(main_inst.ui.special_overlay.current_stage_num, 2, nvid + " jumps to stage 2/2")
		_assert_eq(main_inst.ui.special_overlay.minigame_kind, str(ncfg["minigame_2"]), nvid + " binds stage 2 minigame")
		var b_key: String = "special_body_v1_%s" % nvid
		_assert_true(MeshFactory._tri_counts.has(b_key), nvid + " body mesh built")
		if MeshFactory._tri_counts.has(b_key):
			_assert_true(int(MeshFactory._tri_counts[b_key]) <= 2000, nvid + " body mesh <= 2000 tris")
	for mk2: String in MeshFactory._tri_counts.keys():
		if mk2.begins_with("swb_") or mk2.begins_with("special_"):
			_assert_true(int(MeshFactory._tri_counts[mk2]) <= 2000, "Special mesh <= 2000 tris: " + mk2)

	main_inst.ui.debug_reset_normal_requested.emit()
	_assert_eq(main_inst._debug_infinite_time, false, "Reset Normal turns off infinite time")
	_assert_true(main_inst._spawn_timer <= 1.0, "Reset Normal restores spawner timer")
	main_inst.ui.toggle_debug_panel()
	_assert_eq(main_inst.ui.debug_panel.visible, false, "F1 toggles DebugPanel closed")

	# Uji Lokalisasi Live (Bahasa Indonesia <-> English) + persistensi SaveManager
	GameManager.set_language("en")
	_assert_eq(Loc.lang, "en", "Loc switches to English")
	_assert_eq(main_inst.ui.menu_play_btn.text, "Play", "Main menu Play translates to English")
	_assert_eq(main_inst.ui.menu_shop_btn.text, "Shop & Upgrades", "Main menu Shop translates to English")
	_assert_eq(main_inst.ui.menu_settings_btn.text, "Settings", "Main menu Settings translates to English")
	_assert_eq(GameManager.format_rp(15000), "Rp 15,000", "Currency uses comma separator in English")
	_assert_eq(ws._closed_sign_lbl.text, "CLOSED", "3D rolling door sign switches to CLOSED in English")
	_assert_eq(Loc.special_title("V08", 1, "FALLBACK"), "STRAY TRAIN!", "Special vehicle V08 title translates")
	_assert_eq(Loc.special_title("V13", 1, "FALLBACK"), "BROKEN TRACK!", "Special vehicle V13 title translates")
	_assert_eq(Loc.special_title("V17", 2, "FALLBACK"), "UFO SIGNAL!", "Special vehicle V17 title translates")
	_assert_eq(Loc.vehicle_name("V16", "FALLBACK"), "Turbo Wheelbarrow", "Special vehicle V16 name translates")
	_assert_eq(Loc.upgrade_name("wrench_level", "FALLBACK"), "Electric Wrench", "Upgrade name translates")
	main_inst.ui.open_shop(false)
	_assert_eq(main_inst.ui.shop_tabs.get_tab_title(0), "Tools", "Shop tab 0 translates to Tools")
	_assert_eq(main_inst.ui.shop_tabs.get_tab_title(1), "Decor", "Shop tab 1 translates to Decor")
	_assert_eq(main_inst.ui.shop_tabs.get_tab_title(2), "Bundles", "Shop tab 2 translates to Bundles")
	main_inst.ui.close_all_modals()
	SaveManager.save_now()
	var reloaded_lang: Dictionary = SaveManager.load_from_path(TEST_SAVE_PATH)
	_assert_eq(str((reloaded_lang["settings"] as Dictionary)["language"]), "en", "Language persists in encrypted save file")
	GameManager.set_language("id")
	_assert_eq(main_inst.ui.menu_play_btn.text, "Mulai", "Main menu reverts cleanly to Indonesian")
	_assert_eq(ws._closed_sign_lbl.text, "TUTUP", "3D rolling door sign reverts to TUTUP in Indonesian")
	_assert_eq(GameManager.format_rp(15000), "Rp 15.000", "Currency uses dot separator in Indonesian")

	# Uji toggle music_enabled bekerja dua arah (ON -> OFF -> ON)
	GameManager.set_setting("music_enabled", true)
	main_inst.ui._music_toggle.pressed.emit()
	_assert_eq(GameManager.is_music_enabled(), false, "Music toggle turns music OFF")
	main_inst.ui._music_toggle.pressed.emit()
	_assert_eq(GameManager.is_music_enabled(), true, "Music toggle turns music back ON")

	# Bersihkan scene & file uji
	main_inst.queue_free()
	await get_tree().process_frame
	_cleanup_test_save_files([TEST_SAVE_PATH, TEST_SAVE_PATH + ".tmp", TEST_SAVE_PATH + ".bak"])
	SaveManager.save_path = prev_path


func _cleanup_test_save_files(paths: Array[String]) -> void:
	for p: String in paths:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
