class_name Main
extends Node

## Main: Controller utama gameplay, siklus shift harian (60-90 detik + bonus Ayam Jago),
## spawner kendaraan ber-Object Pooling, antrean 3 slot, alur 3 tahap micro-game,
## power-up Kompresor Turbo, serta koordinasi WorkshopScene3D dan UIManager.

const MAX_SLOTS: int = 3
const TURBO_COOLDOWN_SEC: float = 30.0
const OVERTIME_BONUS_SEC: float = 20.0
const QUEUE_ADVANCE_PATIENCE_BONUS_RATIO: float = 0.15
const SERVICE_START_PATIENCE_BONUS_RATIO: float = 0.30
const SPECIAL_FIRST_SPAWN_MIN_SEC: float = 11.0
const SPECIAL_FIRST_SPAWN_MAX_SEC: float = 14.0
const SPECIAL_NEXT_SPAWN_MIN_SEC: float = 18.0
const SPECIAL_NEXT_SPAWN_MAX_SEC: float = 25.0

var workshop: WorkshopScene3D = null
var ui: UIManager = null

var _queue: Array[Vehicle3D] = [null, null, null]
var _shift_time_left: float = 60.0
var _elapsed_shift_time: float = 0.0
var _spawn_timer: float = 0.6
var _turbo_cooldown: float = 0.0
var _overtime_used: bool = false
var _revive_used: bool = false
var _awaiting_end_prompt: bool = false
var _awaiting_interstitial: bool = false
var _music_rush_active: bool = false
var _warmup_done: bool = false
var _rng := RandomNumberGenerator.new()
var _lost_indices: Array[int] = []
var _cached_wait_mult: float = 1.0
var _special_spawn_timer: float = 12.0
var _special_bag: Array[String] = []
var _special_in_minigame: bool = false


func _ready() -> void:
	_rng.randomize()
	process_mode = Node.PROCESS_MODE_PAUSABLE

	workshop = WorkshopScene3D.new()
	workshop.name = "WorkshopScene3D"
	add_child(workshop)

	ui = UIManager.new()
	ui.name = "UIManager"
	add_child(ui)

	_connect_signals()
	_run_startup_warmup()


func _run_startup_warmup() -> void:
	ui.show_loading_curtain(true)
	# Render tirai loading terlebih dulu agar tidak ada jeda layar hitam sebelum frame pertama muncul.
	if not is_inside_tree():
		return
	await get_tree().process_frame

	# Warmup SFX & seluruh mesh kendaraan V01..V07 bertahap dalam 6 frame ringan (bebas spike & < 12 frame).
	var warmup_plan: Array[Dictionary] = [
		{"sfx": 2, "vehicles": ["V01"]},
		{"sfx": 1, "vehicles": ["V02"]},
		{"sfx": 2, "vehicles": ["V03"]},
		{"sfx": 1, "vehicles": ["V04"]},
		{"sfx": 2, "vehicles": ["V05"]},
		{"sfx": 0, "vehicles": ["V06", "V07"]},
	]
	for step: Dictionary in warmup_plan:
		var sfx_cnt: int = int(step["sfx"])
		if sfx_cnt > 0 and AudioManager != null:
			AudioManager.step_warmup(sfx_cnt)
		for vid: String in (step["vehicles"] as Array):
			Vehicle3D.prewarm_vehicle_type(vid)
		if not is_inside_tree():
			return
		await get_tree().process_frame

	if AudioManager != null:
		AudioManager.ensure_all_sfx_ready()
		AudioManager.set_music_mode("menu", true)
		AudioManager.start_music()
	SpecialVehicle3D.prewarm_all()
	workshop.finish_shader_warmup()
	workshop.set_rolling_door_closed(true, true)
	ui.show_loading_curtain(false)
	_warmup_done = true
	ui.show_main_menu()


func is_warmup_done() -> bool:
	return _warmup_done


func _connect_signals() -> void:
	ui.start_shift_requested.connect(start_new_shift)
	ui.pause_requested.connect(_on_pause_requested)
	ui.resume_requested.connect(_on_resume_requested)
	ui.turbo_requested.connect(_on_turbo_requested)
	ui.revive_accepted.connect(_on_revive_accepted)
	ui.revive_declined.connect(_on_revive_declined)
	ui.overtime_accepted.connect(_on_overtime_accepted)
	ui.overtime_declined.connect(_on_overtime_declined)
	ui.continue_to_shop_requested.connect(_on_continue_to_shop)
	ui.next_day_requested.connect(start_new_shift)
	ui.return_to_menu_requested.connect(_on_return_to_menu)
	ui.shop_visibility_changed.connect(_on_shop_visibility_changed)

	ui.stage_1.stage_completed.connect(_on_stage1_completed)
	ui.stage_1.mistake_occurred.connect(_on_stage1_mistake)
	ui.stage_1.bolt_progress_feedback.connect(_on_bolt_feedback)
	ui.stage_1.bolt_unscrewed.connect(_on_stage1_bolt_unscrewed)

	ui.stage_2.stage_completed.connect(_on_stage2_completed)
	ui.stage_2.mistake_occurred.connect(_on_stage2_mistake)

	ui.stage_3.stage_completed.connect(_on_stage3_completed)
	ui.stage_3.overpressure_exploded.connect(_on_stage3_exploded)
	ui.stage_3.pump_stroke.connect(_on_stage3_pump_stroke)

	ui.special_vehicle_tapped.connect(_on_special_vehicle_tapped)
	ui.special_overlay.minigame_completed.connect(_on_special_minigame_completed)
	ui.special_overlay.minigame_failed.connect(_on_special_minigame_failed)

	if AdsManager != null:
		AdsManager.rewarded_ad_completed.connect(_on_rewarded_ad_completed)
		AdsManager.rewarded_ad_failed.connect(_on_rewarded_ad_failed)
		AdsManager.interstitial_closed.connect(_on_interstitial_closed)


func start_new_shift() -> void:
	_clear_all_queued_vehicles()
	GameManager.clear_pause_reasons()

	_shift_time_left = GameManager.get_shift_duration()
	_elapsed_shift_time = 0.0
	_spawn_timer = 0.65
	_turbo_cooldown = 0.0
	_overtime_used = false
	_revive_used = false
	_awaiting_end_prompt = false
	_awaiting_interstitial = false
	_music_rush_active = false
	_special_in_minigame = false
	_special_spawn_timer = _rng.randf_range(SPECIAL_FIRST_SPAWN_MIN_SEC, SPECIAL_FIRST_SPAWN_MAX_SEC)
	if ui != null:
		ui.set_special_minigame_active(false)
	workshop.clear_special_vehicle()

	GameManager.start_shift()
	_cached_wait_mult = GameManager.get_waiting_patience_rate_multiplier()
	ui.show_gameplay_hud()
	ui.update_shift_timer(_shift_time_left)
	ui.update_turbo_button(0.0, false)
	workshop.reset_mechanic_to_idle()
	workshop.set_rolling_door_closed(false, false)
	if AudioManager != null:
		AudioManager.start_music()
		AudioManager.set_music_mode("gameplay")


func _clear_all_queued_vehicles() -> void:
	for i: int in MAX_SLOTS:
		if _queue[i] != null:
			_queue[i].deactivate_to_pool()
			_queue[i] = null
	for v: Vehicle3D in workshop.vehicle_pool:
		v.deactivate_to_pool()
	if ui != null:
		ui.hide_all_patience_bars()


func _process(delta: float) -> void:
	if not GameManager.is_shift_active or _awaiting_end_prompt:
		return

	_elapsed_shift_time += delta

	# Saat memainkan spesial minigame absurd, timer shift & kesabaran antrean jalan dijeda santai!
	if _special_in_minigame:
		ui.update_patience_bars(_queue, workshop.camera_rig.camera, _elapsed_shift_time)
		return

	_shift_time_left = maxf(0.0, _shift_time_left - delta)
	ui.update_shift_timer(_shift_time_left)

	var want_rush: bool = _shift_time_left <= 15.0 and _shift_time_left > 0.0
	if want_rush != _music_rush_active:
		_music_rush_active = want_rush
		if AudioManager != null:
			AudioManager.set_music_mode("rush" if want_rush else "gameplay")

	if _turbo_cooldown > 0.0:
		_turbo_cooldown = maxf(0.0, _turbo_cooldown - delta)
	ui.update_turbo_button(_turbo_cooldown, AdsManager.is_busy())

	# Spawner kendaraan berdasarkan interval harian (GDD §3.2)
	_spawn_timer -= delta
	if _spawn_timer <= 0.0:
		_spawn_timer = GameManager.get_spawn_interval()
		_try_spawn_vehicle()

	# Spawner event kendaraan absurd spesial (V08..V12) sesekali untuk komedi & bonus besar!
	_update_special_vehicle_event(delta)

	# Kurangi kesabaran seluruh kendaraan di antrean (tanpa alokasi Array tiap frame)
	_lost_indices.clear()
	for i: int in MAX_SLOTS:
		var v: Vehicle3D = _queue[i]
		if v == null or not v.is_active_in_queue or v.is_departing:
			continue
		var drain: float = delta if i == 0 else delta * _cached_wait_mult
		v.patience_remaining = maxf(0.0, v.patience_remaining - drain)
		if v.patience_remaining <= 0.0:
			_lost_indices.append(i)

	if not _lost_indices.is_empty():
		_handle_impatient_vehicles(_lost_indices)
		if _awaiting_end_prompt or not GameManager.is_shift_active:
			return

	ui.update_patience_bars(_queue, workshop.camera_rig.camera, _elapsed_shift_time)
	ui.update_special_event_button(workshop.special_vehicle, workshop.camera_rig.camera, _elapsed_shift_time)

	if ui.stage_3.visible:
		workshop.update_mechanic_pump(ui.stage_3.get_psi_norm(), ui.stage_3.is_actively_pumping())

	# Cek akhir waktu shift
	if _shift_time_left <= 0.0:
		_handle_shift_timer_expired()


func _try_spawn_vehicle() -> bool:
	var free_slot: int = -1
	for i: int in MAX_SLOTS:
		if _queue[i] == null:
			free_slot = i
			break
	if free_slot == -1:
		return false

	var cfg: Dictionary = GameManager.pick_random_vehicle_for_day(GameManager.get_current_day(), _rng)
	var v: Vehicle3D = workshop.acquire_vehicle(cfg)
	if v == null:
		return false

	_queue[free_slot] = v
	v.slot_index = free_slot
	v.move_to_world_pos(WorkshopScene3D.SLOT_POSITIONS[free_slot], 0.50)

	if free_slot == 0:
		_begin_work_on_slot1()
	return true


func _apply_patience_bonus(v: Vehicle3D, ratio: float, popup_text: String, pop_intensity: float = 0.30) -> void:
	if v == null or v.patience_remaining >= v.patience_max:
		return
	var before_p: float = v.patience_remaining
	var bonus_p: float = v.patience_max * ratio
	v.patience_remaining = minf(v.patience_max, v.patience_remaining + bonus_p)
	if v.patience_remaining - before_p > 0.05:
		v.play_squash_pop(pop_intensity)
		ui.spawn_floating_text(popup_text, v.get_label_world_pos(), workshop.camera_rig.camera, Palette.UI_EMERALD)


func _begin_work_on_slot1() -> void:
	var v: Vehicle3D = _queue[0]
	if v == null:
		ui.set_active_stage(0)
		workshop.set_mechanic_working(false)
		return
	if not v.has_started_service:
		v.has_started_service = true
		_apply_patience_bonus(v, SERVICE_START_PATIENCE_BONUS_RATIO, "+30% Sabar!", 0.35)
	if v.vehicle_id == "V01":
		# Sepeda Onthel langsung masuk Tahap 2 (GDD §2.2 & §3.1)
		v.is_working_stage = 2
		workshop.set_mechanic_stage(WorkshopScene3D.MechanicStage.PATCH, v.vehicle_id)
		ui.set_active_stage(2)
		ui.stage_2.setup(float(v.config["bar_speed"]), GameManager.get_bar_speed_multiplier())
	else:
		v.is_working_stage = 1
		workshop.set_mechanic_stage(WorkshopScene3D.MechanicStage.BOLTS, v.vehicle_id)
		ui.set_active_stage(1)
		ui.stage_1.setup(int(v.config["bolts"]))


func _compact_queue_and_advance(force_resume_slot1: bool = false) -> void:
	var packed: Array[Vehicle3D] = []
	for i: int in MAX_SLOTS:
		if _queue[i] != null:
			packed.append(_queue[i])
	for i: int in MAX_SLOTS:
		if i < packed.size():
			var v: Vehicle3D = packed[i]
			var prev_slot: int = v.slot_index
			_queue[i] = v
			v.slot_index = i
			if prev_slot != i:
				v.move_to_world_pos(WorkshopScene3D.SLOT_POSITIONS[i], 0.36)
				# Maju antrean (masih menunggu, i > 0): +15% sabar.
				# Jika masuk Slot 1 (i == 0 / mulai dilayani), cukup +30% di _begin_work_on_slot1 (bukan 45%).
				if prev_slot > i and i > 0:
					_apply_patience_bonus(v, QUEUE_ADVANCE_PATIENCE_BONUS_RATIO, "+15% Sabar!", 0.25)
		else:
			_queue[i] = null

	if _queue[0] != null:
		if force_resume_slot1 or not _queue[0].has_started_service:
			_begin_work_on_slot1()
	else:
		ui.set_active_stage(0)
		workshop.set_mechanic_working(false)


func _complete_vehicle_at_slot(slot_idx: int, force_perfect: bool = false) -> void:
	var v: Vehicle3D = _queue[slot_idx]
	if v == null:
		return
	_queue[slot_idx] = null
	v.is_active_in_queue = false
	v.is_departing = true

	var is_perfect: bool = force_perfect or v.stage2_perfect
	var earned: int = GameManager.record_vehicle_completed(v.config, is_perfect, v.get_patience_ratio())
	var label_txt: String = "+%s%s" % [GameManager.format_rp(earned), " ★PERFECT!" if is_perfect else ""]
	ui.spawn_floating_text(label_txt, v.get_label_world_pos(), workshop.camera_rig.camera, Palette.ACCENT_GOLD if is_perfect else Color("2E8B57"))

	v.play_squash_pop(1.0)
	v.move_to_world_pos(WorkshopScene3D.EXIT_LEAVE_POS, 0.55, func() -> void: v.deactivate_to_pool())


func _handle_impatient_vehicles(lost_indices: Array[int]) -> void:
	# Iterasi mundur agar penghapusan aman
	var slot1_lost: bool = false
	for idx_pos: int in range(lost_indices.size() - 1, -1, -1):
		var s_idx: int = lost_indices[idx_pos]
		var v: Vehicle3D = _queue[s_idx]
		if v == null:
			continue
		if s_idx == 0:
			slot1_lost = true
		_queue[s_idx] = null
		v.is_active_in_queue = false
		v.is_departing = true
		v.play_angry_shake()
		if AudioManager != null:
			AudioManager.play_sfx("horn_angry")
		ui.spawn_floating_text("KABUR! -1 ♥", v.get_label_world_pos(), workshop.camera_rig.camera, Color("E8453C"))
		v.move_to_world_pos(WorkshopScene3D.EXIT_LEAVE_POS, 0.48, func() -> void: v.deactivate_to_pool())

		var rep_left: int = GameManager.lose_reputation(1)
		if rep_left <= 0:
			_handle_reputation_depleted()
			return

	if slot1_lost:
		ui.set_active_stage(0)
		workshop.trigger_mechanic_mistake()
	_compact_queue_and_advance()


func _handle_reputation_depleted() -> void:
	ui.set_active_stage(0)
	workshop.set_mechanic_working(false)
	if not _revive_used:
		_awaiting_end_prompt = true
		GameManager.push_pause_reason("modal")
		if AudioManager != null:
			AudioManager.set_music_mode("ducked")
		ui.open_revive_prompt()
	else:
		_end_shift(true)


func _handle_shift_timer_expired() -> void:
	if not _overtime_used:
		_awaiting_end_prompt = true
		ui.stage_3.reset_hold_state()
		GameManager.push_pause_reason("modal")
		if AudioManager != null:
			AudioManager.set_music_mode("ducked")
		ui.open_overtime_prompt()
	else:
		_end_shift(false)


func _end_shift(is_bankrupt: bool) -> void:
	_awaiting_end_prompt = false
	_music_rush_active = false
	_special_in_minigame = false
	ui.set_special_minigame_active(false)
	workshop.clear_special_vehicle()
	ui.set_active_stage(0)
	workshop.reset_mechanic_to_idle()
	workshop.set_rolling_door_closed(true, false)
	_clear_all_queued_vehicles()
	GameManager.clear_pause_reasons()
	GameManager.finish_shift(is_bankrupt)
	if AudioManager != null:
		AudioManager.set_music_mode("ducked")
	ui.open_daily_recap(GameManager.get_current_day(), GameManager.shift_earned_money, GameManager.shift_vehicles_served, is_bankrupt)


# --- Micro-Game Signal Handlers ---

func _on_stage1_completed() -> void:
	var v: Vehicle3D = _queue[0]
	if v == null or not GameManager.is_shift_active:
		return
	v.play_squash_pop(0.75)
	v.is_working_stage = 2
	workshop.set_mechanic_stage(WorkshopScene3D.MechanicStage.PATCH, v.vehicle_id)
	ui.set_active_stage(2)
	ui.stage_2.setup(float(v.config["bar_speed"]), GameManager.get_bar_speed_multiplier())


func _on_stage1_bolt_unscrewed(_bolt_idx: int, _remaining: int) -> void:
	workshop.trigger_mechanic_bolt_turn()
	var v: Vehicle3D = _queue[0]
	if v != null:
		v.play_squash_pop(0.24)


func _on_stage1_mistake(_reason: String) -> void:
	workshop.camera_rig.trigger_micro_shake(0.38)
	workshop.trigger_mechanic_mistake()
	var v: Vehicle3D = _queue[0]
	if v != null:
		ui.spawn_floating_text("SALAH URUT!", v.get_label_world_pos(), workshop.camera_rig.camera, Color("E8453C"))


func _on_bolt_feedback(text: String, color: Color) -> void:
	var v: Vehicle3D = _queue[0]
	if v != null:
		ui.spawn_floating_text(text, v.get_label_world_pos(), workshop.camera_rig.camera, color)


func _on_stage2_completed(is_perfect: bool) -> void:
	var v: Vehicle3D = _queue[0]
	if v == null or not GameManager.is_shift_active:
		return
	v.stage2_perfect = is_perfect
	v.play_squash_pop(0.9 if is_perfect else 0.6)
	workshop.trigger_mechanic_patch_slam(is_perfect)
	if is_perfect:
		ui.spawn_floating_text("PERFECT! +25%", v.get_label_world_pos(), workshop.camera_rig.camera, Palette.ACCENT_GOLD)
	v.is_working_stage = 3
	workshop.set_mechanic_stage(WorkshopScene3D.MechanicStage.PUMP, v.vehicle_id)
	ui.set_active_stage(3)
	ui.stage_3.setup(v.vehicle_id, is_perfect)
	workshop.update_mechanic_pump(ui.stage_3.get_psi_norm(), false)


func _on_stage2_mistake(_reason: String) -> void:
	workshop.camera_rig.trigger_micro_shake(0.45)
	workshop.trigger_mechanic_mistake()
	var v: Vehicle3D = _queue[0]
	if v != null:
		if v.vehicle_id == "V07":
			v.patience_remaining = maxf(0.1, v.patience_remaining - 3.0)
			ui.spawn_floating_text("VIP KESAL! -3d", v.get_label_world_pos(), workshop.camera_rig.camera, Color("E8453C"))
		else:
			ui.spawn_floating_text("MELESET!", v.get_label_world_pos(), workshop.camera_rig.camera, Color("E8453C"))


func _on_stage3_pump_stroke(psi_norm: float) -> void:
	workshop.update_mechanic_pump(psi_norm, true)
	workshop.trigger_mechanic_pump_stroke()


func _on_stage3_completed() -> void:
	if _queue[0] == null or not GameManager.is_shift_active:
		return
	if AudioManager != null:
		AudioManager.play_sfx("cash_register")
	workshop.trigger_mechanic_celebrate()
	_complete_vehicle_at_slot(0, false)
	_compact_queue_and_advance()


func _on_stage3_exploded() -> void:
	workshop.trigger_tire_explosion_fx()
	var v: Vehicle3D = _queue[0]
	if v != null:
		if v.vehicle_id == "V07":
			v.patience_remaining = maxf(0.1, v.patience_remaining - 3.0)
			ui.spawn_floating_text("BOOM! VIP -3d", v.get_label_world_pos(), workshop.camera_rig.camera, Color("E8453C"))
		else:
			ui.spawn_floating_text("BOOM! +1.5d", v.get_label_world_pos(), workshop.camera_rig.camera, Color("E8453C"))


# --- Pause, Turbo, Monetization & Flow Handlers ---

func _on_pause_requested() -> void:
	if not GameManager.is_shift_active:
		if ui != null and ui.hud_root.visible and not ui.has_open_modal():
			_on_return_to_menu()
		return
	ui.stage_3.reset_hold_state()
	GameManager.push_pause_reason("pause_menu")
	if AudioManager != null:
		AudioManager.set_music_mode("ducked")
	ui.open_pause()


func _on_resume_requested() -> void:
	ui.hide_pause_modal()
	GameManager.pop_pause_reason("pause_menu")
	if AudioManager != null:
		AudioManager.set_music_mode("rush" if _music_rush_active else "gameplay")


func _on_return_to_menu() -> void:
	_special_in_minigame = false
	ui.set_special_minigame_active(false)
	workshop.clear_special_vehicle()
	_clear_all_queued_vehicles()
	workshop.reset_mechanic_to_idle()
	workshop.set_rolling_door_closed(true, false)
	_awaiting_end_prompt = false
	_awaiting_interstitial = false
	_music_rush_active = false
	GameManager.is_shift_active = false
	GameManager.clear_pause_reasons()
	SaveManager.save_now()
	if AudioManager != null:
		AudioManager.set_music_mode("menu")
	ui.show_main_menu()


func _on_shop_visibility_changed(is_open: bool) -> void:
	if workshop == null:
		return
	if is_open:
		workshop.set_rolling_door_closed(false, false)
	elif not GameManager.is_shift_active and ui != null and ui.main_menu_panel.visible:
		workshop.set_rolling_door_closed(true, false)


func _has_any_queued_vehicle() -> bool:
	for v: Vehicle3D in _queue:
		if v != null:
			return true
	return false


func _on_turbo_requested() -> void:
	if not GameManager.is_shift_active or _special_in_minigame or _turbo_cooldown > 0.0 or AdsManager.is_busy():
		return
	if not _has_any_queued_vehicle():
		ui.spawn_floating_text("ANTREAN KOSONG!", WorkshopScene3D.SLOT_POSITIONS[0] + Vector3(0.0, 0.8, 0.0), workshop.camera_rig.camera, Palette.CARAMEL)
		return
	ui.stage_3.reset_hold_state()
	GameManager.push_pause_reason("ad")
	AdsManager.show_rewarded("turbo")


func _on_revive_accepted() -> void:
	_revive_used = true
	AdsManager.show_rewarded("revive")


func _on_revive_declined() -> void:
	GameManager.pop_pause_reason("modal")
	_end_shift(true)


func _on_overtime_accepted() -> void:
	_overtime_used = true
	AdsManager.show_rewarded("overtime")


func _on_overtime_declined() -> void:
	GameManager.pop_pause_reason("modal")
	_end_shift(false)


func _on_rewarded_ad_completed(reward_type: String) -> void:
	match reward_type:
		"turbo":
			GameManager.pop_pause_reason("ad")
			if AudioManager != null:
				AudioManager.set_music_mode("rush" if _music_rush_active else "gameplay")
			_turbo_cooldown = TURBO_COOLDOWN_SEC
			var completed_any: bool = false
			for i: int in MAX_SLOTS:
				if _queue[i] != null:
					_complete_vehicle_at_slot(i, true)
					completed_any = true
			if completed_any:
				if AudioManager != null:
					AudioManager.play_sfx("cash_register")
				workshop.trigger_mechanic_celebrate()
			ui.set_active_stage(0)
			workshop.set_mechanic_working(false)
			ui.update_turbo_button(_turbo_cooldown, false)
		"overtime":
			_shift_time_left += OVERTIME_BONUS_SEC
			_awaiting_end_prompt = false
			GameManager.pop_pause_reason("modal")
			_music_rush_active = _shift_time_left <= 15.0
			if AudioManager != null:
				AudioManager.set_music_mode("rush" if _music_rush_active else "gameplay")
			ui.update_shift_timer(_shift_time_left)
		"revive":
			GameManager.revive_reputation()
			for i: int in MAX_SLOTS:
				if _queue[i] != null:
					_queue[i].patience_remaining = _queue[i].patience_max
			_awaiting_end_prompt = false
			GameManager.pop_pause_reason("modal")
			if AudioManager != null:
				AudioManager.set_music_mode("rush" if _music_rush_active else "gameplay")
			_compact_queue_and_advance(true)
		"double_salary":
			var bonus: int = GameManager.double_shift_earnings()
			if AudioManager != null:
				AudioManager.play_sfx("cash_register")
				AudioManager.set_music_mode("ducked")
			ui.recap_earned_label.text = "%s (+2x BONUS!)" % GameManager.format_rp(GameManager.shift_earned_money)
			if bonus > 0:
				ui.recap_double_btn.disabled = true


func _on_rewarded_ad_failed(reward_type: String, _reason: String) -> void:
	if reward_type == "turbo":
		GameManager.pop_pause_reason("ad")
		if AudioManager != null:
			AudioManager.set_music_mode("rush" if _music_rush_active else "gameplay")
	elif reward_type == "overtime":
		GameManager.pop_pause_reason("modal")
		_end_shift(false)
	elif reward_type == "revive":
		GameManager.pop_pause_reason("modal")
		_end_shift(true)


func _on_continue_to_shop() -> void:
	if _awaiting_interstitial:
		return
	_awaiting_interstitial = true
	AdsManager.show_interstitial_if_eligible(GameManager.get_current_day(), GameManager.is_ads_removed())


func _on_interstitial_closed() -> void:
	if not _awaiting_interstitial:
		return
	_awaiting_interstitial = false
	GameManager.advance_to_next_day()
	if AudioManager != null:
		AudioManager.set_music_mode("ducked")
	ui.open_shop(true)


# --- Special Absurd Vehicle Events (V08..V12) ---

func _refill_special_bag() -> void:
	_special_bag = ["V08", "V09", "V10", "V11", "V12"]
	for i: int in range(_special_bag.size() - 1, 0, -1):
		var j: int = _rng.randi_range(0, i)
		var tmp: String = _special_bag[i]
		_special_bag[i] = _special_bag[j]
		_special_bag[j] = tmp


func _pick_next_special_id() -> String:
	if _special_bag.is_empty():
		_refill_special_bag()
	return _special_bag.pop_back()


func _update_special_vehicle_event(delta: float) -> void:
	var sp: SpecialVehicle3D = workshop.special_vehicle
	if sp == null:
		return
	if sp.is_busy():
		if sp.is_active and not sp.is_serving and not sp.is_departing:
			sp.patience_remaining = maxf(0.0, sp.patience_remaining - delta)
			if sp.patience_remaining <= 0.0:
				var dep_sfx: String = str(sp.config.get("sfx_depart", "horn_angry"))
				if AudioManager != null:
					AudioManager.play_sfx(dep_sfx, 0.9, -4.0)
				ui.spawn_floating_text("CABUT!", sp.get_badge_world_pos(), workshop.camera_rig.camera, Palette.UI_CORAL)
				sp.begin_depart(false)
				_special_spawn_timer = _rng.randf_range(SPECIAL_NEXT_SPAWN_MIN_SEC, SPECIAL_NEXT_SPAWN_MAX_SEC)
		return

	_special_spawn_timer -= delta
	if _special_spawn_timer <= 0.0 and _shift_time_left > 10.0:
		spawn_special_event_now(_pick_next_special_id())


func spawn_special_event_now(special_id: String = "") -> SpecialVehicle3D:
	if workshop == null or workshop.special_vehicle == null:
		return null
	var sid: String = special_id if not special_id.is_empty() else _pick_next_special_id()
	var cfg: Dictionary = GameManager.get_special_vehicle_config(sid)
	if cfg.is_empty():
		return null
	var sp: SpecialVehicle3D = workshop.spawn_special_vehicle(cfg)
	if sp != null:
		var arr_sfx: String = str(cfg.get("sfx_arrive", "horn_angry"))
		if AudioManager != null:
			AudioManager.play_sfx(arr_sfx)
		ui.spawn_floating_text(str(cfg.get("callout", "EVENT SPESIAL!")), sp.get_badge_world_pos(), workshop.camera_rig.camera, Palette.ACCENT_GOLD)
		ui.update_special_event_button(sp, workshop.camera_rig.camera, _elapsed_shift_time)
	return sp


func _on_special_vehicle_tapped() -> void:
	if not GameManager.is_shift_active or _special_in_minigame:
		return
	var sp: SpecialVehicle3D = workshop.special_vehicle
	if sp == null or not sp.is_active or sp.is_departing:
		return
	sp.is_serving = true
	_special_in_minigame = true
	ui.set_special_minigame_active(true, sp.config)


func _on_special_minigame_completed(_vid: String, perfect_bonus: bool) -> void:
	var sp: SpecialVehicle3D = workshop.special_vehicle
	_special_in_minigame = false
	ui.set_special_minigame_active(false)
	if sp != null:
		var earned: int = GameManager.record_special_completed(sp.config, perfect_bonus)
		var label_txt: String = "SPESIAL +%s%s" % [GameManager.format_rp(earned), " ★PERFECT!" if perfect_bonus else ""]
		ui.spawn_floating_text(label_txt, sp.get_badge_world_pos(), workshop.camera_rig.camera, Palette.ACCENT_GOLD)
		workshop.trigger_special_complete_fx(sp.get_badge_world_pos())
		var dep_sfx: String = str(sp.config.get("sfx_depart", "cash_register"))
		if AudioManager != null:
			AudioManager.play_sfx("cash_register")
			AudioManager.play_sfx(dep_sfx, 1.08, -3.5)
		sp.begin_depart(true)
	_special_spawn_timer = _rng.randf_range(SPECIAL_NEXT_SPAWN_MIN_SEC, SPECIAL_NEXT_SPAWN_MAX_SEC)


func _on_special_minigame_failed(_vid: String) -> void:
	var sp: SpecialVehicle3D = workshop.special_vehicle
	_special_in_minigame = false
	ui.set_special_minigame_active(false)
	if sp != null:
		ui.spawn_floating_text("KABUR DEH!", sp.get_badge_world_pos(), workshop.camera_rig.camera, Palette.UI_CORAL)
		var dep_sfx: String = str(sp.config.get("sfx_depart", "horn_angry"))
		if AudioManager != null:
			AudioManager.play_sfx(dep_sfx, 0.82, -3.5)
		sp.begin_depart(false)
	_special_spawn_timer = _rng.randf_range(SPECIAL_NEXT_SPAWN_MIN_SEC, SPECIAL_NEXT_SPAWN_MAX_SEC)
