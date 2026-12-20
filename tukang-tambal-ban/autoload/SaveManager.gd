extends Node

## SaveManager: Penyimpanan JSON terenkripsi dan atomik ke user://savegame.dat.
## Menggabungkan spesifikasi GDD §8 dengan pola 4-langkah anti-corrupt (tmp -> verify -> .bak -> rename)
## serta validasi skema dan migrasi versi.

signal save_load_failed(reason: String)
signal save_loaded()

const SAVE_VERSION: int = 2
const DEFAULT_SAVE_PATH: String = "user://savegame.dat"
const ENCRYPTION_KEY: String = "TKB_K1l4t_G0d0t4_S4v3_K3y_2026!"

const VALID_UPGRADE_IDS: Array[String] = [
	"wrench_level",
	"patch_level",
	"compressor_level",
	"lounge_level",
	"tariff_level",
]
const VALID_TENTS: Array[String] = [
	"tent_default",
	"tent_emerald",
	"tent_pecel",
	"tent_baja",
	"tent_retro",
	"tent_sultan",
	"tent_balap",
]
const VALID_SIGNS: Array[String] = [
	"sign_wood",
	"sign_retro",
	"sign_neon",
	"sign_sultan",
]
const VALID_OUTFITS: Array[String] = [
	"outfit_default",
	"outfit_denim",
	"outfit_ojol",
	"outfit_racing",
	"outfit_sultan",
]
const VALID_PETS: Array[String] = [
	"pet_none",
	"pet_cat_oyen",
	"pet_rooster",
	"pet_shiba",
	"pet_parrot",
]
const VALID_DECORS: Array[String] = [
	"decor_none",
	"decor_pennant",
	"decor_bensin",
	"decor_coffee",
	"decor_trophy",
]
const VALID_LAMPS: Array[String] = [
	"lamp_default",
	"lamp_string",
	"lamp_lantern",
	"lamp_spot",
]
const COSMETIC_DEFAULTS: Dictionary = {
	"tent": "tent_default",
	"sign": "sign_wood",
	"outfit": "outfit_default",
	"pet": "pet_none",
	"decor": "decor_none",
	"lamp": "lamp_default",
}
const VALID_QUALITY_PRESETS: Array[String] = ["auto", "low", "medium", "high"]
const VALID_LANGUAGES: Array[String] = ["id", "en"]

var save_path: String = DEFAULT_SAVE_PATH
var state: Dictionary = {}
var has_corrupt_load_error: bool = false
var last_error_message: String = ""

var _valid_by_cat: Dictionary = {}
var _all_valid_cosmetics_set: Dictionary = {}
var _known_valid_mtime: Dictionary = {}
var _deferred_save_pending: bool = false
var _deferred_save_timer: float = 0.0


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_process(false)
	_init_cosmetic_lookup()
	load_or_init()


func request_save(delay_sec: float = 0.35) -> void:
	if has_corrupt_load_error:
		return
	_deferred_save_pending = true
	_deferred_save_timer = delay_sec
	set_process(true)


func _process(delta: float) -> void:
	if not _deferred_save_pending:
		set_process(false)
		return
	_deferred_save_timer -= delta
	if _deferred_save_timer <= 0.0:
		_deferred_save_pending = false
		set_process(false)
		save_now()


func _init_cosmetic_lookup() -> void:
	if not _all_valid_cosmetics_set.is_empty():
		return
	_valid_by_cat = {
		"tent": VALID_TENTS,
		"sign": VALID_SIGNS,
		"outfit": VALID_OUTFITS,
		"pet": VALID_PETS,
		"decor": VALID_DECORS,
		"lamp": VALID_LAMPS,
	}
	for cat_key: String in COSMETIC_DEFAULTS.keys():
		for vid: String in (_valid_by_cat[cat_key] as Array):
			_all_valid_cosmetics_set[vid] = true


static func create_default_state() -> Dictionary:
	return {
		"save_version": SAVE_VERSION,
		"current_day": 1,
		"money": 15000,
		"is_ads_removed": false,
		"has_sultan_pack": false,
		"upgrades": {
			"wrench_level": 1,
			"patch_level": 1,
			"compressor_level": 1,
			"lounge_level": 1,
			"tariff_level": 1,
		},
		"unlocked_cosmetics": [
			"tent_default",
			"sign_wood",
			"outfit_default",
			"pet_none",
			"decor_none",
			"lamp_default",
		],
		"equipped_cosmetics": {
			"tent": "tent_default",
			"sign": "sign_wood",
			"outfit": "outfit_default",
			"pet": "pet_none",
			"decor": "decor_none",
			"lamp": "lamp_default",
		},
		"settings": {
			"music_enabled": true,
			"sfx_enabled": true,
			"vibration_enabled": true,
			"reduced_motion": false,
			"quality_preset": "auto",
			"language": "id",
		},
	}


func get_state() -> Dictionary:
	if state.is_empty():
		state = create_default_state()
	return state


func load_or_init() -> bool:
	has_corrupt_load_error = false
	last_error_message = ""

	var primary_exists: bool = FileAccess.file_exists(save_path)
	var bak_path: String = save_path + ".bak"
	var bak_exists: bool = FileAccess.file_exists(bak_path)

	if not primary_exists and not bak_exists:
		state = create_default_state()
		_sync_loc_from_state()
		save_now()
		save_loaded.emit()
		return true

	for candidate_path: String in [save_path, bak_path]:
		if not FileAccess.file_exists(candidate_path):
			continue
		var loaded: Dictionary = _read_and_validate_file(candidate_path)
		if not loaded.is_empty():
			state = loaded
			_sync_loc_from_state()
			if candidate_path == bak_path:
				# Pulihkan file utama dari backup yang masih sehat.
				save_atomic_to(save_path, state)
			save_loaded.emit()
			return true

	# Kedua file ada namun korup/tidak valid -> tampilkan ErrorScreen agar pemain tidak diam-diam kehilangan data.
	has_corrupt_load_error = true
	state = create_default_state()
	_sync_loc_from_state()
	last_error_message = Loc.t("save_corrupt")
	save_load_failed.emit(last_error_message)
	return false


func _sync_loc_from_state() -> void:
	var st_dict: Dictionary = state.get("settings", {}) as Dictionary
	var lang_code: String = str(st_dict.get("language", "id")).to_lower()
	Loc.set_lang(lang_code if (lang_code in VALID_LANGUAGES) else "id")


func retry_load() -> bool:
	return load_or_init()


func reset_to_new_game() -> bool:
	has_corrupt_load_error = false
	last_error_message = ""
	state = create_default_state()
	_sync_loc_from_state()
	var ok: bool = save_now()
	if ok:
		save_loaded.emit()
	return ok


func save_now() -> bool:
	_deferred_save_pending = false
	set_process(false)
	if has_corrupt_load_error:
		return false
	if state.is_empty():
		state = create_default_state()
	state["save_version"] = SAVE_VERSION
	return save_atomic_to(save_path, state)


func save_atomic_to(target_path: String, data: Dictionary) -> bool:
	if _contains_invalid_float(data):
		last_error_message = "Data simpanan tidak valid (NaN/INF)."
		push_error("SaveManager: %s" % last_error_message)
		return false

	var sanitized: Dictionary = _sanitize_and_migrate(data)
	if sanitized.is_empty() or _contains_invalid_float(sanitized):
		last_error_message = "Data simpanan tidak valid atau struktur rusak."
		push_error("SaveManager: %s" % last_error_message)
		return false

	var json_text: String = JSON.stringify(sanitized)
	if json_text.is_empty() or json_text.contains("NaN") or json_text.contains("inf"):
		last_error_message = "Serialisasi JSON gagal atau mengandung nilai tak hingga."
		push_error("SaveManager: %s" % last_error_message)
		return false

	var tmp_path: String = target_path + ".tmp"
	var f_tmp: FileAccess = FileAccess.open_encrypted_with_pass(tmp_path, FileAccess.WRITE, ENCRYPTION_KEY)
	if f_tmp == null:
		last_error_message = "Gagal membuka file sementara (%s)." % error_string(FileAccess.get_open_error())
		push_error("SaveManager: %s" % last_error_message)
		return false

	f_tmp.store_string(json_text)
	f_tmp.close()

	# Langkah 2: Baca balik dan validasi file sementara sebelum dipercaya (cek integritas dekripsi + JSON).
	var f_ver: FileAccess = FileAccess.open_encrypted_with_pass(tmp_path, FileAccess.READ, ENCRYPTION_KEY)
	var ver_ok: bool = false
	if f_ver != null:
		var ver_txt: String = f_ver.get_as_text()
		f_ver.close()
		ver_ok = (ver_txt == json_text)
	if not ver_ok:
		_remove_file_if_exists(tmp_path)
		last_error_message = "Verifikasi baca balik file simpanan sementara gagal."
		push_error("SaveManager: %s" % last_error_message)
		return false

	# Langkah 3: Pindahkan file utama lama yang valid ke .bak.
	var bak_path: String = target_path + ".bak"
	if FileAccess.file_exists(target_path):
		var cur_mtime: int = int(FileAccess.get_modified_time(target_path))
		var primary_valid: bool = (_known_valid_mtime.has(target_path) and int(_known_valid_mtime[target_path]) == cur_mtime)
		if not primary_valid:
			var primary_check: Dictionary = _read_and_validate_file(target_path)
			primary_valid = not primary_check.is_empty()
		if primary_valid:
			_remove_file_if_exists(bak_path)
			var bak_err: Error = _rename_path(target_path, bak_path)
			if bak_err != OK:
				push_warning("SaveManager: gagal merotasi backup (%s)" % error_string(bak_err))
		else:
			_remove_file_if_exists(target_path)

	# Langkah 4: Rename .tmp menjadi file utama.
	var promote_err: Error = _rename_path(tmp_path, target_path)
	if promote_err != OK:
		last_error_message = "Gagal mengganti file simpanan utama (%s)." % error_string(promote_err)
		push_error("SaveManager: %s" % last_error_message)
		return false

	_known_valid_mtime[target_path] = int(FileAccess.get_modified_time(target_path))
	return true


func load_from_path(target_path: String) -> Dictionary:
	var bak_path: String = target_path + ".bak"
	for p: String in [target_path, bak_path]:
		if FileAccess.file_exists(p):
			var d: Dictionary = _read_and_validate_file(p)
			if not d.is_empty():
				return d
	return {}


func _read_and_validate_file(path: String) -> Dictionary:
	var f: FileAccess = FileAccess.open_encrypted_with_pass(path, FileAccess.READ, ENCRYPTION_KEY)
	if f == null:
		return {}
	var raw_text: String = f.get_as_text()
	f.close()
	if raw_text.is_empty():
		return {}

	var json := JSON.new()
	var parse_err: Error = json.parse(raw_text)
	if parse_err != OK:
		return {}

	var parsed: Variant = json.get_data()
	if not (parsed is Dictionary):
		return {}

	var raw_dict: Dictionary = parsed as Dictionary
	return _sanitize_and_migrate(raw_dict)


func _sanitize_and_migrate(raw: Dictionary) -> Dictionary:
	if raw.is_empty():
		return {}

	var version_val: int = 1
	if raw.has("save_version"):
		if not (raw["save_version"] is int or raw["save_version"] is float):
			return {}
		version_val = int(raw["save_version"])
	if version_val > SAVE_VERSION or version_val < 1:
		return {}

	# Cek struktur inti wajib agar file sampah tidak lolos diam-diam.
	if not raw.has("current_day") or not raw.has("money") or not raw.has("upgrades"):
		return {}
	if not (raw["upgrades"] is Dictionary):
		return {}

	var out: Dictionary = create_default_state()
	out["save_version"] = SAVE_VERSION

	var day_raw: Variant = raw.get("current_day", 1)
	if not (day_raw is int or day_raw is float):
		return {}
	out["current_day"] = maxi(1, int(day_raw))

	var money_raw: Variant = raw.get("money", 0)
	if not (money_raw is int or money_raw is float):
		return {}
	out["money"] = maxi(0, int(money_raw))

	out["is_ads_removed"] = bool(raw.get("is_ads_removed", false))
	out["has_sultan_pack"] = bool(raw.get("has_sultan_pack", false))

	var raw_upgrades: Dictionary = raw["upgrades"] as Dictionary
	var out_upgrades: Dictionary = out["upgrades"] as Dictionary
	for upg_id: String in VALID_UPGRADE_IDS:
		var lvl_raw: Variant = raw_upgrades.get(upg_id, 1)
		if lvl_raw is int or lvl_raw is float:
			out_upgrades[upg_id] = clampi(int(lvl_raw), 1, 10)

	_init_cosmetic_lookup()
	var unlocked: Array[String] = []
	var unlocked_set: Dictionary = {}
	for cat_key: String in COSMETIC_DEFAULTS.keys():
		var def_id: String = str(COSMETIC_DEFAULTS[cat_key])
		unlocked.append(def_id)
		unlocked_set[def_id] = true

	var raw_unlocked: Variant = raw.get("unlocked_cosmetics", [])
	if raw_unlocked is Array:
		for item: Variant in (raw_unlocked as Array):
			var s_item: String = str(item)
			if _all_valid_cosmetics_set.has(s_item) and not unlocked_set.has(s_item):
				unlocked.append(s_item)
				unlocked_set[s_item] = true
	if bool(out["has_sultan_pack"]) and not unlocked_set.has("tent_sultan"):
		unlocked.append("tent_sultan")
		unlocked_set["tent_sultan"] = true
	out["unlocked_cosmetics"] = unlocked

	var out_equipped: Dictionary = out["equipped_cosmetics"] as Dictionary
	var raw_equipped: Variant = raw.get("equipped_cosmetics", {})
	if raw_equipped is Dictionary:
		var eq_dict: Dictionary = raw_equipped as Dictionary
		for cat_key: String in COSMETIC_DEFAULTS.keys():
			var def_id: String = str(COSMETIC_DEFAULTS[cat_key])
			var chosen_id: String = str(eq_dict.get(cat_key, def_id))
			var valid_list: Array = _valid_by_cat[cat_key] as Array
			if unlocked_set.has(chosen_id) and (chosen_id in valid_list):
				out_equipped[cat_key] = chosen_id

	var out_settings: Dictionary = out["settings"] as Dictionary
	var raw_settings: Variant = raw.get("settings", {})
	if raw_settings is Dictionary:
		var st_dict: Dictionary = raw_settings as Dictionary
		out_settings["music_enabled"] = bool(st_dict.get("music_enabled", true))
		out_settings["sfx_enabled"] = bool(st_dict.get("sfx_enabled", true))
		out_settings["vibration_enabled"] = bool(st_dict.get("vibration_enabled", true))
		out_settings["reduced_motion"] = bool(st_dict.get("reduced_motion", false))
		var preset: String = str(st_dict.get("quality_preset", "auto")).to_lower()
		if preset in VALID_QUALITY_PRESETS:
			out_settings["quality_preset"] = preset
		var lang_code: String = str(st_dict.get("language", "id")).to_lower()
		if lang_code in VALID_LANGUAGES:
			out_settings["language"] = lang_code

	return out


func _contains_invalid_float(value: Variant) -> bool:
	if value is float:
		var f_val: float = value as float
		return is_nan(f_val) or is_inf(f_val)
	if value is Dictionary:
		var dict_val: Dictionary = value as Dictionary
		for k: Variant in dict_val.keys():
			if _contains_invalid_float(dict_val[k]):
				return true
	elif value is Array:
		var arr_val: Array = value as Array
		for item: Variant in arr_val:
			if _contains_invalid_float(item):
				return true
	return false


func _rename_path(src_res_or_user: String, dst_res_or_user: String) -> Error:
	var src_abs: String = ProjectSettings.globalize_path(src_res_or_user)
	var dst_abs: String = ProjectSettings.globalize_path(dst_res_or_user)
	if FileAccess.file_exists(dst_res_or_user):
		DirAccess.remove_absolute(dst_abs)
	return DirAccess.rename_absolute(src_abs, dst_abs)


func _remove_file_if_exists(path: String) -> void:
	if FileAccess.file_exists(path):
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
