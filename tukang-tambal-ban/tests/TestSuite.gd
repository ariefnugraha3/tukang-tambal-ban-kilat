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
	_assert_eq(GameManager.get_available_vehicles_for_day(1).size(), 2, "Day 1 unlocks V01, V02")
	_assert_eq(GameManager.get_available_vehicles_for_day(10).size(), 7, "Day 10 unlocks all 7 vehicles")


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

	# Verifikasi seluruh kendaraan absurd spesial V08..V12 memiliki <= 2000 segitiga & konfigurasi lengkap
	var special_cfgs: Array[Dictionary] = GameManager.get_all_special_vehicles()
	_assert_eq(special_cfgs.size(), 5, "Exactly 5 absurd special vehicles registered (V08..V12)")
	SpecialVehicle3D.prewarm_all()
	for sid: String in ["V08", "V09", "V10", "V11", "V12"]:
		var scfg: Dictionary = GameManager.get_special_vehicle_config(sid)
		_assert_true(not scfg.is_empty(), "Special vehicle config exists for " + sid)
		var s_tris: int = MeshFactory.get_cached_triangle_count("special_body_v1_" + sid)
		_assert_true(s_tris > 80 and s_tris <= 2000, "special body tri budget <= 2000 for %s (got %d)" % [sid, s_tris])
	# Kapal laut V12 WAJIB berada di sungai belakang bengkel (z < -4.5 lokal)
	var ship_pos: Vector3 = SpecialVehicle3D.get_target_local_pos("V12")
	_assert_true(ship_pos.z < -4.5, "V12 ship spawns in river behind workshop (z < -4.5)")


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

	# Uji seluruh 5 minigame spesial absurd (V08..V12) hingga selesai!
	var ov := SpecialMinigameOverlay.new()
	ov.size = Vector2(540.0, 466.0)
	root_add_temp(ov)
	await get_tree().process_frame
	var ov_done := [""]
	var ov_perf := [false]
	ov.minigame_completed.connect(func(vid: String, perf: bool) -> void:
		ov_done[0] = vid
		ov_perf[0] = perf
	)

	# 1. V08 Kereta Api (ketok 5 paku rel aktif)
	ov_done[0] = ""
	ov.setup(GameManager.get_special_vehicle_config("V08"))
	for _tk: int in SpecialMinigameOverlay.TRAIN_TARGET_HITS:
		ov._hit_train_active_slot()
	_assert_eq(ov_done[0], "V08", "Special minigame V08 train_bolts completes")
	_assert_eq(ov_perf[0], true, "Special minigame V08 perfect bonus on 0 mistakes")

	# 2. V09 Helikopter (kunci 3 baut saat masuk zona emas bawah)
	ov_done[0] = ""
	ov.setup(GameManager.get_special_vehicle_config("V09"))
	for h_i: int in 3:
		ov._heli_angle = PI * 0.5 - ov._heli_bolt_angles[h_i]
		ov._heli_miss_cd = 0.0
		ov._on_center_button_pressed()
	_assert_eq(ov_done[0], "V09", "Special minigame V09 heli_rotor completes")

	# 3. V10 Drone COD (tempel 5 lakban)
	ov_done[0] = ""
	ov.setup(GameManager.get_special_vehicle_config("V10"))
	for d_i: int in 5:
		ov._fix_drone_crack(d_i)
	_assert_eq(ov_done[0], "V10", "Special minigame V10 drone_tape completes")

	# 4. V11 Pesawat Nyangkut (8 pompa/engkol bergantian + lepas landas)
	ov_done[0] = ""
	ov.setup(GameManager.get_special_vehicle_config("V11"))
	for p_i: int in SpecialMinigameOverlay.PLANE_TARGET_STROKES:
		ov._on_plane_button_pressed(p_i % 2 == 0)
	_assert_eq(ov._plane_ready_launch, true, "Special minigame V11 plane reaches launch state")
	ov._on_center_button_pressed()
	_assert_eq(ov_done[0], "V11", "Special minigame V11 plane_launch completes")

	# 5. V12 Kapal Bocor di Kali (gelombang 1: 2 bocor, gelombang 2: 3 bocor)
	ov_done[0] = ""
	ov.setup(GameManager.get_special_vehicle_config("V12"))
	ov._plug_ship_leak(0)
	ov._plug_ship_leak(1)
	_assert_eq(ov._ship_wave, 2, "Special minigame V12 ship advances to wave 2 after 2 plugs")
	for l_i: int in [2, 3, 4]:
		ov._plug_ship_leak(l_i)
	_assert_eq(ov_done[0], "V12", "Special minigame V12 ship_leaks completes")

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
	_assert_eq(GameManager.get_available_vehicles_for_day(GameManager.get_current_day()).size(), 7, "All 7 vehicles active at Day 10")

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

	# Uji integrasi kendaraan absurd spesial V12 (Kapal Laut di sungai belakang toko) -> jeda antrean -> reward -> kembali ke Stage 1!
	main_inst.start_new_shift()
	var v_q0: Vehicle3D = main_inst.workshop.acquire_vehicle(GameManager.get_vehicle_config("V04"))
	main_inst._queue[0] = v_q0
	v_q0.slot_index = 0
	main_inst._begin_work_on_slot1()
	main_inst.ui.stage_1._on_bolt_pressed(0) # Sudah buka 1 dari 4 baut
	var saved_next_bolt: int = main_inst.ui.stage_1._next_bolt_idx
	var saved_patience: float = v_q0.patience_remaining
	var money_before_sp: int = GameManager.get_money()
	var served_before_sp: int = GameManager.shift_vehicles_served

	var sp_ship: SpecialVehicle3D = main_inst.spawn_special_event_now("V12")
	_assert_true(sp_ship != null and sp_ship.is_active and sp_ship.vehicle_id == "V12", "Main spawns V12 ship in river behind workshop")
	_assert_true(main_inst.ui.special_event_btn.visible, "SpecialEventButton appears when special vehicle arrives")
	var sp_btn_rect: Rect2 = main_inst.ui.special_event_btn.get_global_rect()
	_assert_true(sp_btn_rect.size.x >= 48.0 and sp_btn_rect.size.y >= 48.0, "SpecialEventButton touch target >= 48x48")

	# Tap kapal -> buka minigame spesial, pause kesabaran antrean jalan, dan matikan WorkbenchSubViewport
	main_inst.ui.special_event_btn.pressed.emit()
	_assert_eq(main_inst._special_in_minigame, true, "Main enters special minigame mode")
	_assert_eq(main_inst.ui.special_overlay.visible, true, "SpecialMinigameOverlay becomes visible")
	_assert_eq(main_inst.ui.workbench_subviewport.render_target_update_mode, SubViewport.UPDATE_DISABLED, "WorkbenchSubViewport pauses during special minigame")
	main_inst._process(1.0)
	_assert_approx(v_q0.patience_remaining, saved_patience, 0.001, "Regular queue patience pauses during special minigame")

	# Selesaikan minigame kapal -> dapat uang besar, kembali ke Stage 1 tepat di baut sebelumnya!
	main_inst._on_special_minigame_completed("V12", true)
	_assert_eq(main_inst._special_in_minigame, false, "Main exits special minigame after completion")
	_assert_true(GameManager.get_money() > money_before_sp + 50000, "Completing V12 awards big special payout")
	_assert_eq(GameManager.shift_vehicles_served, served_before_sp + 1, "Served count increments for special vehicle")
	_assert_eq(main_inst.ui.stage_1.visible, true, "Stage 1 resumes cleanly after special minigame")
	_assert_eq(main_inst.ui.stage_1._next_bolt_idx, saved_next_bolt, "Stage 1 bolt progress preserved across special minigame")
	_assert_eq(sp_ship.is_departing, true, "Ship begins sailing away after completion")

	# Uji pembersihan kendaraan spesial saat kembali ke menu utama
	main_inst.spawn_special_event_now("V08")
	main_inst._on_return_to_menu()
	_assert_eq(main_inst.workshop.special_vehicle.is_active, false, "Special vehicle cleared cleanly on return to menu")
	_assert_eq(main_inst.ui.special_event_btn.visible, false, "SpecialEventButton hidden on return to menu")

	# Bersihkan scene & file uji
	main_inst.queue_free()
	await get_tree().process_frame
	_cleanup_test_save_files([TEST_SAVE_PATH, TEST_SAVE_PATH + ".tmp", TEST_SAVE_PATH + ".bak"])
	SaveManager.save_path = prev_path


func _cleanup_test_save_files(paths: Array[String]) -> void:
	for p: String in paths:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
