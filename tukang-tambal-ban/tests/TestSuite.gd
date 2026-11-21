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
	var v06_bounds: Vector2 = GameManager.get_pump_zone_bounds("V06")
	var v02_bounds: Vector2 = GameManager.get_pump_zone_bounds("V02")
	_assert_true((v06_bounds.y - v06_bounds.x) < (v02_bounds.y - v02_bounds.x), "V06 truck has narrower green zone")
	s3.queue_free()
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

	main_inst.start_new_shift()
	await get_tree().process_frame
	_assert_true(GameManager.is_shift_active, "Shift active after start_new_shift")

	# Cek Back saat gameplay membuka PauseModal, dan Back kedua melanjutkan kerja
	main_inst.ui.handle_back_request()
	_assert_eq(main_inst.ui.get_top_modal_id(), "pause", "Back in gameplay opens pause")
	_assert_eq(get_tree().paused, true, "SceneTree paused while pause modal open")
	main_inst.ui.handle_back_request()
	_assert_eq(main_inst.ui.has_open_modal(), false, "Back closes pause")
	_assert_eq(get_tree().paused, false, "SceneTree unpaused after closing pause")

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

	# Bersihkan scene & file uji
	main_inst.queue_free()
	await get_tree().process_frame
	_cleanup_test_save_files([TEST_SAVE_PATH, TEST_SAVE_PATH + ".tmp", TEST_SAVE_PATH + ".bak"])
	SaveManager.save_path = prev_path


func _cleanup_test_save_files(paths: Array[String]) -> void:
	for p: String in paths:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))
