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
		_:
			samples = _gen_ui_click()
	return make_pcm16_wav(samples, MIX_RATE, false)


func _gen_wrench_tap() -> PackedFloat32Array:
	var n: int = int(0.085 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-t * 48.0)
		var metal: float = sin(TAU * 920.0 * t) * 0.55 + sin(TAU * 1840.0 * t) * 0.30 + sin(TAU * 2760.0 * t) * 0.15
		var click: float = sin(TAU * 260.0 * t) * exp(-t * 95.0) * 0.5
		out[i] = clampf((metal * env + click) * 0.65, -0.95, 0.95)
	return out


func _gen_patch_good() -> PackedFloat32Array:
	var n: int = int(0.18 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / float(MIX_RATE)
		var thump_freq: float = lerpf(180.0, 420.0, clampf(t / 0.08, 0.0, 1.0))
		var pop: float = sin(TAU * thump_freq * t) * exp(-t * 28.0) * 0.55
		var chime: float = 0.0
		if t >= 0.05:
			var tc: float = t - 0.05
			chime = sin(TAU * 660.0 * tc) * exp(-tc * 22.0) * 0.45
		out[i] = clampf(pop + chime, -0.95, 0.95)
	return out


func _gen_patch_perfect() -> PackedFloat32Array:
	var n: int = int(0.32 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var freqs: Array[float] = [523.25, 659.25, 783.99, 1046.5]
	for i: int in n:
		var t: float = float(i) / float(MIX_RATE)
		var sum_val: float = 0.0
		for k: int in freqs.size():
			var start_t: float = float(k) * 0.045
			if t >= start_t:
				var dt_k: float = t - start_t
				var env_k: float = exp(-dt_k * 14.0) * minf(1.0, dt_k / 0.005)
				sum_val += (sin(TAU * freqs[k] * dt_k) + 0.25 * sin(TAU * freqs[k] * 2.0 * dt_k)) * env_k * 0.32
		out[i] = clampf(sum_val, -0.95, 0.95)
	return out


func _gen_pump_tick() -> PackedFloat32Array:
	var n: int = int(0.06 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4207
	for i: int in n:
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-t * 60.0)
		var hiss: float = rng.randf_range(-1.0, 1.0) * 0.28
		var tone: float = sin(TAU * 310.0 * t) * 0.40
		out[i] = clampf((hiss + tone) * env, -0.90, 0.90)
	return out


func _gen_tire_pop() -> PackedFloat32Array:
	var n: int = int(0.40 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	var rng := RandomNumberGenerator.new()
	rng.seed = 9091
	for i: int in n:
		var t: float = float(i) / float(MIX_RATE)
		var boom_freq: float = lerpf(160.0, 38.0, clampf(t / 0.22, 0.0, 1.0))
		var boom: float = sin(TAU * boom_freq * t) * exp(-t * 10.0) * 0.72
		var noise: float = rng.randf_range(-1.0, 1.0) * exp(-t * 8.5) * 0.45
		out[i] = clampf(boom + noise, -0.95, 0.95)
	return out


func _gen_horn_angry() -> PackedFloat32Array:
	var n: int = int(0.44 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / float(MIX_RATE)
		var pulse_1: float = 1.0 if (t >= 0.0 and t < 0.14) else 0.0
		var pulse_2: float = 1.0 if (t >= 0.18 and t < 0.42) else 0.0
		var gate: float = maxf(pulse_1, pulse_2)
		var f1: float = 340.0
		var f2: float = 415.0
		var brass: float = 0.0
		for h: int in [1, 2, 3]:
			var fh: float = float(h)
			brass += (sin(TAU * f1 * fh * t) + sin(TAU * f2 * fh * t)) / (fh * 1.4)
		out[i] = clampf(brass * gate * 0.28, -0.92, 0.92)
	return out


func _gen_cash_register() -> PackedFloat32Array:
	var n: int = int(0.36 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / float(MIX_RATE)
		var ka: float = sin(TAU * 1318.5 * t) * exp(-t * 24.0) * 0.42
		var ching: float = 0.0
		if t >= 0.07:
			var tc: float = t - 0.07
			ching = (sin(TAU * 2093.0 * tc) + 0.45 * sin(TAU * 3136.0 * tc)) * exp(-tc * 11.0) * 0.48
		out[i] = clampf(ka + ching, -0.95, 0.95)
	return out


func _gen_ui_click() -> PackedFloat32Array:
	var n: int = int(0.042 * float(MIX_RATE))
	var out := PackedFloat32Array()
	out.resize(n)
	for i: int in n:
		var t: float = float(i) / float(MIX_RATE)
		var env: float = exp(-t * 85.0)
		out[i] = clampf(sin(TAU * 620.0 * t) * env * 0.42, -0.85, 0.85)
	return out
