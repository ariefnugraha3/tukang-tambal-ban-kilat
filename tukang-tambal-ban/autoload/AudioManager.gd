extends Node

## AudioManager: Sintesis 7 SFX prosedural GDD + UI click tanpa file audio eksternal.
## Mematuhi Android Guide §A.2:
## - Seluruh AudioStreamWAV memakai TAIL_PAD = 16 sampel di ujung buffer untuk mencegah SIGSEGV AudioTrack.
## - Tidak pernah memakai AudioServer.add_bus() (menggunakan default_bus_layout.tres atau set_bus_count()).
## - Mendukung warmup bertahap per frame agar startup tidak memblokir main thread HP kentang.

const TAIL_PAD: int = 16
const MIX_RATE: int = 22050
const SFX_POOL_SIZE: int = 10
const UI_POOL_SIZE: int = 4
const BGM_PATH: String = "res://assets/audio/bgm_workshop_beat.ogg"
const BGM_BPM: float = 128.0
const BGM_SECONDS_PER_BEAT: float = 60.0 / BGM_BPM

const SFX_ORDER: Array[String] = [
	"wrench_tap",
	"patch_good",
	"patch_perfect",
	"pump_tick",
	"tire_pop",
	"horn_angry",
	"cash_register",
	"ui_click",
	"train_horn",
	"heli_thump",
	"drone_buzz",
	"plane_zoom",
	"ship_horn",
	"metal_clang",
	"tape_slap",
	"water_plug",
]

var _sfx_streams: Dictionary[String, AudioStreamWAV] = {}
var _sfx_players: Array[AudioStreamPlayer] = []
var _ui_players: Array[AudioStreamPlayer] = []
var _music_player: AudioStreamPlayer = null
var _music_stream: AudioStream = null
var _music_tween: Tween = null
var _music_mode: String = "menu"
var _music_started: bool = false
var _sfx_cursor: int = 0
var _ui_cursor: int = 0
var _warmup_index: int = 0
var _sfx_enabled: bool = true
var _music_enabled: bool = true
var _is_ready_for_play: bool = false


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_ensure_buses_safe()
	_build_player_pools()
	_setup_music_player()
	_is_ready_for_play = true
	if SaveManager != null:
		var st: Dictionary = SaveManager.get_state()
		var settings: Dictionary = st.get("settings", {}) as Dictionary
		set_sfx_enabled(bool(settings.get("sfx_enabled", true)))
		set_music_enabled(bool(settings.get("music_enabled", true)))


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		stop_music()


func _exit_tree() -> void:
	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	_music_tween = null
	if _music_player != null:
		_music_player.stop()
		_music_player.stream = null
	_music_stream = null
	for p: AudioStreamPlayer in _sfx_players:
		p.stop()
		p.stream = null
	for u: AudioStreamPlayer in _ui_players:
		u.stop()
		u.stream = null
	_sfx_streams.clear()


func is_warmup_complete() -> bool:
	return _warmup_index >= SFX_ORDER.size()


func step_warmup(batch_count: int = 2) -> bool:
	var built: int = 0
	while _warmup_index < SFX_ORDER.size() and built < batch_count:
		var sfx_id: String = SFX_ORDER[_warmup_index]
		if not _sfx_streams.has(sfx_id):
			_sfx_streams[sfx_id] = _synthesize_sfx(sfx_id)
		_warmup_index += 1
		built += 1
	return is_warmup_complete()


func ensure_all_sfx_ready() -> void:
	for sfx_id: String in SFX_ORDER:
		if not _sfx_streams.has(sfx_id):
			_sfx_streams[sfx_id] = _synthesize_sfx(sfx_id)
	_warmup_index = SFX_ORDER.size()


func set_sfx_enabled(enabled: bool) -> void:
	_sfx_enabled = enabled
	for bus_name: StringName in [&"SFX", &"UI"]:
		var idx: int = AudioServer.get_bus_index(bus_name)
		if idx != -1:
			AudioServer.set_bus_mute(idx, not enabled)


func is_sfx_enabled() -> bool:
	return _sfx_enabled


func set_music_enabled(enabled: bool) -> void:
	_music_enabled = enabled
	var idx: int = AudioServer.get_bus_index(&"Music")
	if idx != -1:
		AudioServer.set_bus_mute(idx, not enabled)
	if _music_player == null:
		return
	if enabled and _music_started and _music_stream != null and not _music_player.playing:
		_music_player.play()
	elif not enabled and _music_player.playing:
		_music_player.stop()


func is_music_enabled() -> bool:
	return _music_enabled


func start_music() -> void:
	_music_started = true
	if _music_player == null:
		_setup_music_player()
	if _music_player == null or _music_stream == null:
		return
	if _music_enabled and not _music_player.playing:
		_music_player.play()
	set_music_mode(_music_mode, true)


func stop_music() -> void:
	_music_started = false
	if _music_player != null and _music_player.playing:
		_music_player.stop()


func set_music_mode(mode: String, immediate: bool = false) -> void:
	_music_mode = mode
	if _music_player == null:
		return
	var target_db: float = -6.5
	var target_pitch: float = 1.0
	match mode:
		"gameplay":
			target_db = -2.5
			target_pitch = 1.0
		"rush":
			target_db = -1.5
			target_pitch = 1.06
		"ducked":
			target_db = -10.5
			target_pitch = 1.0
		"ad":
			target_db = -28.0
			target_pitch = 1.0
		_:
			# "menu"
			target_db = -6.5
			target_pitch = 1.0

	if _music_tween != null and _music_tween.is_valid():
		_music_tween.kill()
	if immediate or not is_inside_tree():
		_music_player.volume_db = target_db
		_music_player.pitch_scale = target_pitch
		return
	_music_tween = create_tween().set_parallel(true)
	_music_tween.tween_property(_music_player, "volume_db", target_db, 0.30).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	_music_tween.tween_property(_music_player, "pitch_scale", target_pitch, 0.35).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)


func get_music_mode() -> String:
	return _music_mode


func is_music_playing() -> bool:
	return _music_player != null and _music_player.playing


func get_music_song_time() -> float:
	if _music_player == null or not _music_player.playing:
		return 0.0
	return _music_player.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency()


func get_sfx_stream(sfx_id: String) -> AudioStreamWAV:
	if not _sfx_streams.has(sfx_id) and sfx_id in SFX_ORDER:
		_sfx_streams[sfx_id] = _synthesize_sfx(sfx_id)
	return _sfx_streams.get(sfx_id, null) as AudioStreamWAV


func has_valid_tail_padding(sfx_id: String) -> bool:
	var stream: AudioStreamWAV = get_sfx_stream(sfx_id)
	if stream == null:
		return false
	var sample_count: int = stream.data.size() / 2
	if sample_count <= TAIL_PAD:
		return false
	if stream.loop_mode == AudioStreamWAV.LOOP_DISABLED:
		# Cek 16 sampel ekor bernilai 0.
		var start_idx: int = (sample_count - TAIL_PAD) * 2
		for p: int in TAIL_PAD:
			if stream.data.decode_s16(start_idx + p * 2) != 0:
				return false
		return true
	return stream.loop_end > 0 and (sample_count - stream.loop_end) >= TAIL_PAD


func play_sfx(sfx_id: String, pitch_scale: float = 1.0, volume_db: float = -2.0) -> void:
	if not _sfx_enabled or not _is_ready_for_play:
		return
	var stream: AudioStreamWAV = get_sfx_stream(sfx_id)
	if stream == null:
		return
	var pool: Array[AudioStreamPlayer] = _ui_players if sfx_id == "ui_click" else _sfx_players
	if pool.is_empty():
		return
	var player: AudioStreamPlayer
	if sfx_id == "ui_click":
		player = pool[_ui_cursor % pool.size()]
		_ui_cursor = (_ui_cursor + 1) % pool.size()
	else:
		player = pool[_sfx_cursor % pool.size()]
		_sfx_cursor = (_sfx_cursor + 1) % pool.size()
	player.stream = stream
	player.pitch_scale = clampf(pitch_scale, 0.5, 2.5)
	player.volume_db = volume_db
	player.play()


func play_wrench_tap(bolt_index: int) -> void:
	var pitch: float = 1.0 + (float(bolt_index) * 0.08)
	play_sfx("wrench_tap", pitch, -1.5)


func _ensure_buses_safe() -> void:
	# Jangan pernah memanggil AudioServer.add_bus() agar urutan Master tidak bergeser di Android/Web.
	var required: Array[StringName] = [&"SFX", &"UI", &"Music"]
	var missing: Array[StringName] = []
	for bus_name: StringName in required:
		if AudioServer.get_bus_index(bus_name) == -1:
			missing.append(bus_name)
	if missing.is_empty():
		return
	var base_count: int = AudioServer.get_bus_count()
	AudioServer.set_bus_count(base_count + missing.size())
	for i: int in missing.size():
		var bus_idx: int = base_count + i
		AudioServer.set_bus_name(bus_idx, missing[i])
		AudioServer.set_bus_send(bus_idx, &"Master")


func _build_player_pools() -> void:
	for i: int in SFX_POOL_SIZE:
		var p := AudioStreamPlayer.new()
		p.name = "SfxPlayer_%d" % i
		p.bus = &"SFX"
		p.max_polyphony = 2
		add_child(p)
		_sfx_players.append(p)

	for j: int in UI_POOL_SIZE:
		var u := AudioStreamPlayer.new()
		u.name = "UiPlayer_%d" % j
		u.bus = &"UI"
		u.max_polyphony = 2
		add_child(u)
		_ui_players.append(u)


func _setup_music_player() -> void:
	if _music_player != null:
		return
	_music_player = AudioStreamPlayer.new()
	_music_player.name = "MusicPlayer"
	_music_player.bus = &"Music"
	_music_player.volume_db = -6.5
	_music_player.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_music_player)

	if ResourceLoader.exists(BGM_PATH):
		_music_stream = load(BGM_PATH) as AudioStream
		if _music_stream is AudioStreamOggVorbis:
			var ogg: AudioStreamOggVorbis = _music_stream as AudioStreamOggVorbis
			ogg.loop = true
			ogg.bpm = BGM_BPM
			ogg.bar_beats = 4
		_music_player.stream = _music_stream


static func make_pcm16_wav(samples: PackedFloat32Array, mix_rate: int, looping: bool) -> AudioStreamWAV:
	var n: int = samples.size()
	var pcm := PackedByteArray()
	pcm.resize((n + TAIL_PAD) * 2)
	for i: int in n:
		var v: int = clampi(int(round(samples[i] * 32767.0)), -32768, 32767)
		pcm.encode_s16(i * 2, v)
	for p: int in TAIL_PAD:
		var src_idx: int = (p % n) if (looping and n > 0) else -1
		var v_pad: int = clampi(int(round(samples[src_idx] * 32767.0)), -32768, 32767) if src_idx >= 0 else 0
		pcm.encode_s16((n + p) * 2, v_pad)
	var s := AudioStreamWAV.new()
	s.format = AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate = mix_rate
	s.stereo = false
	s.data = pcm
	if looping:
		s.loop_mode = AudioStreamWAV.LOOP_FORWARD
		s.loop_begin = 0
		s.loop_end = n
	return s


func _synthesize_sfx(sfx_id: String) -> AudioStreamWAV:
	var samples: PackedFloat32Array
	match sfx_id:
		"wrench_tap":
			samples = _gen_wrench_tap()
		"patch_good":
			samples = _gen_patch_good()
		"patch_perfect":
			samples = _gen_patch_perfect()
		"pump_tick":
			samples = _gen_pump_tick()
		"tire_pop":
			samples = _gen_tire_pop()
		"horn_angry":
			samples = _gen_horn_angry()
		"cash_register":
			samples = _gen_cash_register()
		"train_horn":
			samples = _gen_train_horn()
		"heli_thump":
			samples = _gen_heli_thump()
		"drone_buzz":
			samples = _gen_drone_buzz()
		"plane_zoom":
			samples = _gen_plane_zoom()
		"ship_horn":
			samples = _gen_ship_horn()
		"metal_clang":
			samples = _gen_metal_clang()
		"tape_slap":
			samples = _gen_tape_slap()
		"water_plug":
			samples = _gen_water_plug()
		_:
			samples = _gen_ui_click()
	return make_pcm16_wav(samples, MIX_RATE, false)


func _gen_wrench_tap() -> PackedFloat32Array:
	var n: int = int(0.085 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var w1: float = TAU * 920.0 * inv_rate
	var w2: float = TAU * 1840.0 * inv_rate
	var w3: float = TAU * 2760.0 * inv_rate
	var wc: float = TAU * 260.0 * inv_rate
	var decay_m: float = exp(-48.0 * inv_rate)
	var decay_c: float = exp(-95.0 * inv_rate)
	var env: float = 1.0
	var env_c: float = 0.5
	for i: int in n:
		var fi: float = float(i)
		var metal: float = sin(w1 * fi) * 0.55 + sin(w2 * fi) * 0.30 + sin(w3 * fi) * 0.15
		var click: float = sin(wc * fi) * env_c
		out[i] = clampf((metal * env + click) * 0.65, -0.95, 0.95)
		env *= decay_m
		env_c *= decay_c
	return out


func _gen_patch_good() -> PackedFloat32Array:
	var n: int = int(0.18 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var start_c: int = int(0.05 * float(MIX_RATE))
	var decay_p: float = exp(-28.0 * inv_rate)
	var decay_c: float = exp(-22.0 * inv_rate)
	var wc: float = TAU * 660.0 * inv_rate
	var env_p: float = 0.55
	var env_c: float = 0.45
	for i: int in n:
		var t: float = float(i) * inv_rate
		var u: float = minf(1.0, t * 12.5)
		var thump_freq: float = 180.0 + 240.0 * u
		var val: float = sin(TAU * thump_freq * t) * env_p
		if i >= start_c:
			val += sin(wc * float(i - start_c)) * env_c
			env_c *= decay_c
		out[i] = clampf(val, -0.95, 0.95)
		env_p *= decay_p
	return out


func _gen_patch_perfect() -> PackedFloat32Array:
	var n: int = int(0.32 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var decay_k: float = exp(-14.0 * inv_rate)
	var attack_len: int = maxi(1, int(0.005 * float(MIX_RATE)))
	var inv_attack: float = 1.0 / float(attack_len)
	var freqs: PackedFloat32Array = PackedFloat32Array([523.25, 659.25, 783.99, 1046.5])
	for k: int in 4:
		var start_i: int = int(float(k) * 0.045 * float(MIX_RATE))
		var w1: float = TAU * freqs[k] * inv_rate
		var w2: float = w1 * 2.0
		var env: float = 0.32
		for i: int in range(start_i, n):
			var di: int = i - start_i
			var att: float = float(di) * inv_attack if di < attack_len else 1.0
			var fdi: float = float(di)
			out[i] += (sin(w1 * fdi) + 0.25 * sin(w2 * fdi)) * env * att
			env *= decay_k
	for i: int in n:
		out[i] = clampf(out[i], -0.95, 0.95)
	return out


func _gen_pump_tick() -> PackedFloat32Array:
	var n: int = int(0.06 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var w: float = TAU * 310.0 * inv_rate
	var decay: float = exp(-60.0 * inv_rate)
	var env: float = 1.0
	var rng := RandomNumberGenerator.new()
	rng.seed = 4207
	for i: int in n:
		var hiss: float = rng.randf_range(-0.28, 0.28)
		var tone: float = sin(w * float(i)) * 0.40
		out[i] = clampf((hiss + tone) * env, -0.90, 0.90)
		env *= decay
	return out


func _gen_tire_pop() -> PackedFloat32Array:
	var n: int = int(0.40 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var decay_b: float = exp(-10.0 * inv_rate)
	var decay_n: float = exp(-8.5 * inv_rate)
	var env_b: float = 0.72
	var env_n: float = 0.45
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	for i: int in n:
		var t: float = float(i) * inv_rate
		var u: float = minf(1.0, t * (1.0 / 0.22))
		var boom_freq: float = 160.0 - 122.0 * u
		var boom: float = sin(TAU * boom_freq * t) * env_b
		var noise: float = rng.randf_range(-1.0, 1.0) * env_n
		out[i] = clampf(boom + noise, -0.95, 0.95)
		env_b *= decay_b
		env_n *= decay_n
	return out


func _gen_horn_angry() -> PackedFloat32Array:
	var n: int = int(0.44 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var p1_end: int = int(0.14 * float(MIX_RATE))
	var p2_start: int = int(0.18 * float(MIX_RATE))
	var p2_end: int = mini(n, int(0.42 * float(MIX_RATE)))
	var w1: float = TAU * 340.0 * inv_rate
	var w2: float = TAU * 415.0 * inv_rate
	var k1: float = 0.28 / 1.4
	var k2: float = 0.28 / 2.8
	var k3: float = 0.28 / 4.2
	for i: int in p1_end:
		var a1: float = w1 * float(i)
		var a2: float = w2 * float(i)
		var v: float = (sin(a1) + sin(a2)) * k1 + (sin(a1 * 2.0) + sin(a2 * 2.0)) * k2 + (sin(a1 * 3.0) + sin(a2 * 3.0)) * k3
		out[i] = clampf(v, -0.92, 0.92)
	for i: int in range(p2_start, p2_end):
		var a1: float = w1 * float(i)
		var a2: float = w2 * float(i)
		var v: float = (sin(a1) + sin(a2)) * k1 + (sin(a1 * 2.0) + sin(a2 * 2.0)) * k2 + (sin(a1 * 3.0) + sin(a2 * 3.0)) * k3
		out[i] = clampf(v, -0.92, 0.92)
	return out


func _gen_cash_register() -> PackedFloat32Array:
	var n: int = int(0.36 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var start_c: int = int(0.07 * float(MIX_RATE))
	var wk: float = TAU * 1318.5 * inv_rate
	var wc1: float = TAU * 2093.0 * inv_rate
	var wc2: float = TAU * 3136.0 * inv_rate
	var decay_k: float = exp(-24.0 * inv_rate)
	var decay_c: float = exp(-11.0 * inv_rate)
	var env_k: float = 0.42
	var env_c: float = 0.48
	for i: int in n:
		var val: float = sin(wk * float(i)) * env_k
		if i >= start_c:
			var dc: float = float(i - start_c)
			val += (sin(wc1 * dc) + 0.45 * sin(wc2 * dc)) * env_c
			env_c *= decay_c
		out[i] = clampf(val, -0.95, 0.95)
		env_k *= decay_k
	return out


func _gen_ui_click() -> PackedFloat32Array:
	var n: int = int(0.042 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var w: float = TAU * 620.0 * inv_rate
	var decay: float = exp(-85.0 * inv_rate)
	var env: float = 0.42
	for i: int in n:
		out[i] = clampf(sin(w * float(i)) * env, -0.85, 0.85)
		env *= decay
	return out


func _gen_train_horn() -> PackedFloat32Array:
	# Peluit uap kereta ceria dua kali "TUUT-TUUUUT!" (akor tiga nada hangat)
	var n: int = int(0.62 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var p1_end: int = int(0.18 * float(MIX_RATE))
	var p2_start: int = int(0.24 * float(MIX_RATE))
	var p2_end: int = int(0.58 * float(MIX_RATE))
	var f1: float = 392.0 # G4
	var f2: float = 493.88 # B4
	var f3: float = 587.33 # D5
	var rng := RandomNumberGenerator.new()
	rng.seed = 1008
	for i: int in n:
		var env: float = 0.0
		if i < p1_end:
			var u1: float = float(i) / float(maxi(1, p1_end))
			env = minf(1.0, u1 * 12.0) * minf(1.0, (1.0 - u1) * 7.0)
		elif i >= p2_start and i < p2_end:
			var u2: float = float(i - p2_start) / float(maxi(1, p2_end - p2_start))
			env = minf(1.0, u2 * 10.0) * minf(1.0, (1.0 - u2) * 5.0)
		if env <= 0.001:
			continue
		var t: float = float(i) * inv_rate
		var chord: float = (sin(TAU * f1 * t) * 0.42 + sin(TAU * f2 * t) * 0.34 + sin(TAU * f3 * t) * 0.24)
		var breath: float = rng.randf_range(-0.14, 0.14)
		out[i] = clampf((chord + breath) * env * 0.58, -0.92, 0.92)
	return out


func _gen_heli_thump() -> PackedFloat32Array:
	# Suara baling-baling helikopter lucu "wup-wup-wup-wup!"
	var n: int = int(0.46 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 2009
	var phase: float = 0.0
	for i: int in n:
		var t: float = float(i) * inv_rate
		var chop: float = 0.28 + 0.72 * pow(0.5 + 0.5 * sin(TAU * 13.0 * t), 2.2)
		var env: float = minf(1.0, t * 20.0) * minf(1.0, (0.46 - t) * 8.0)
		phase += TAU * (82.0 + 18.0 * sin(TAU * 13.0 * t)) * inv_rate
		var thump: float = sin(phase) * 0.55
		var air: float = rng.randf_range(-0.36, 0.36)
		out[i] = clampf((thump + air) * chop * env * 0.85, -0.92, 0.92)
	return out


func _gen_drone_buzz() -> PackedFloat32Array:
	# Dengungan drone mainan ngebut "bzzz-wiing!"
	var n: int = int(0.36 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var phase: float = 0.0
	for i: int in n:
		var t: float = float(i) * inv_rate
		var u: float = t / 0.36
		var freq: float = 340.0 + 190.0 * sin(u * PI) + 32.0 * sin(TAU * 28.0 * t)
		phase += TAU * freq * inv_rate
		var env: float = minf(1.0, u * 12.0) * minf(1.0, (1.0 - u) * 5.0)
		var val: float = sin(phase) * 0.45 + sin(phase * 2.0) * 0.24 + sin(phase * 3.0) * 0.12
		out[i] = clampf(val * env * 0.52, -0.88, 0.88)
	return out


func _gen_plane_zoom() -> PackedFloat32Array:
	# Suara pesawat baling-baling retro menukik "ngiuuung-brem!"
	var n: int = int(0.52 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4011
	var phase: float = 0.0
	for i: int in n:
		var t: float = float(i) * inv_rate
		var u: float = t / 0.52
		var freq: float = 165.0 + 145.0 * sin(u * PI) + 18.0 * sin(TAU * 22.0 * t)
		phase += TAU * freq * inv_rate
		var env: float = minf(1.0, u * 10.0) * minf(1.0, (1.0 - u) * 4.0)
		var engine: float = sin(phase) * 0.50 + sin(phase * 2.0) * 0.28 + rng.randf_range(-0.18, 0.18)
		out[i] = clampf(engine * env * 0.65, -0.92, 0.92)
	return out


func _gen_ship_horn() -> PackedFloat32Array:
	# Klakson kapal laut dalam dan lucu "BWOOOOOONG!"
	var n: int = int(0.76 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var f1: float = 110.0 # A2
	var f2: float = 138.59 # C#3
	var f3: float = 164.81 # E3
	for i: int in n:
		var t: float = float(i) * inv_rate
		var u: float = t / 0.76
		var env: float = minf(1.0, u * 9.0) * minf(1.0, (1.0 - u) * 3.8)
		var wobble: float = 1.0 + 0.012 * sin(TAU * 5.0 * t)
		var v: float = (
			sin(TAU * f1 * wobble * t) * 0.45
			+ sin(TAU * f1 * 2.0 * wobble * t) * 0.20
			+ sin(TAU * f2 * wobble * t) * 0.24
			+ sin(TAU * f3 * wobble * t) * 0.18
		)
		out[i] = clampf(v * env * 0.68, -0.94, 0.94)
	return out


func _gen_metal_clang() -> PackedFloat32Array:
	# Getok paku rel kereta "KLANG!"
	var n: int = int(0.20 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var d1: float = exp(-18.0 * inv_rate)
	var d2: float = exp(-28.0 * inv_rate)
	var e1: float = 0.85
	var e2: float = 0.55
	for i: int in n:
		var t: float = float(i) * inv_rate
		var bell: float = (sin(TAU * 780.0 * t) * 0.45 + sin(TAU * 1560.0 * t) * 0.30 + sin(TAU * 2340.0 * t) * 0.15) * e1
		var punch: float = sin(TAU * 190.0 * t) * e2
		out[i] = clampf((bell + punch) * 0.68, -0.94, 0.94)
		e1 *= d1
		e2 *= d2
	return out


func _gen_tape_slap() -> PackedFloat32Array:
	# Lakban ditempel cepat "SRAAAK-PLAK!"
	var n: int = int(0.14 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 6010
	var env_n: float = 0.80
	var dec_n: float = exp(-34.0 * inv_rate)
	var env_p: float = 0.72
	var dec_p: float = exp(-55.0 * inv_rate)
	for i: int in n:
		var t: float = float(i) * inv_rate
		var rip: float = rng.randf_range(-1.0, 1.0) * env_n
		var slap: float = sin(TAU * (420.0 - 220.0 * minf(1.0, t * 14.0)) * t) * env_p
		out[i] = clampf((rip * 0.58 + slap * 0.55), -0.92, 0.92)
		env_n *= dec_n
		env_p *= dec_p
	return out


func _gen_water_plug() -> PackedFloat32Array:
	# Sumbat ban karet ke kebocoran kapal "BLOOP-PLOP!"
	var n: int = int(0.18 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var inv_rate: float = 1.0 / float(MIX_RATE)
	var phase: float = 0.0
	var env: float = 0.90
	var dec: float = exp(-19.0 * inv_rate)
	for i: int in n:
		var t: float = float(i) * inv_rate
		var u: float = minf(1.0, t / 0.14)
		var freq: float = 210.0 + 390.0 * u * u
		phase += TAU * freq * inv_rate
		out[i] = clampf(sin(phase) * env * 0.75, -0.92, 0.92)
		env *= dec
	return out
