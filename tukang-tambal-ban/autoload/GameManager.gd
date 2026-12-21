extends Node

## GameManager: State global, tabel konfigurasi GDD (V01-V07, Upgrade Lv 1-10, Kosmetik, IAP),
## formula kesulitan harian, pause reference-counted, manajemen kualitas mobile (MSAA OFF),
## dan lifecycle save Android.

signal money_changed(new_amount: int)
signal reputation_changed(new_reputation: int)
signal day_started(day_number: int)
signal day_ended(earned_money: int, vehicles_served: int, is_bankrupt: bool)
signal upgrade_purchased(upgrade_id: String, new_level: int)
signal cosmetic_changed(category: String, item_id: String)
signal settings_changed()
signal language_changed(lang_code: String)
signal pause_state_changed(is_paused: bool)
signal quality_settings_applied(scale_3d: float, msaa_mode: Viewport.MSAA)
signal iap_state_changed()

const MAX_REPUTATION: int = 3
const MAX_UPGRADE_LEVEL: int = 10
const BASE_PUMP_MIN_PSI: float = 30.0
const BASE_PUMP_MAX_PSI: float = 36.0
const BASE_PUMP_FILL_RATE: float = 28.0
const MAX_PUMP_PSI: float = 50.0

const VEHICLES_CONFIG: Array[Dictionary] = [
	{
		"id": "V01",
		"name": "Sepeda Onthel",
		"start_day": 1,
		"bolts": 0,
		"bar_speed": 240.0,
		"base_patience": 18.0,
		"base_pay": 5000,
		"spawn_weight": 22,
		"special": "skip_stage_1",
	},
	{
		"id": "V02",
		"name": "Motor Matic",
		"start_day": 1,
		"bolts": 2,
		"bar_speed": 300.0,
		"base_patience": 15.0,
		"base_pay": 10000,
		"spawn_weight": 38,
		"special": "standard",
	},
	{
		"id": "V03",
		"name": "Motor Ojol",
		"start_day": 2,
		"bolts": 2,
		"bar_speed": 360.0,
		"base_patience": 10.5,
		"base_pay": 12000,
		"spawn_weight": 26,
		"special": "ojol_tip",
	},
	{
		"id": "V04",
		"name": "Mobil Keluarga",
		"start_day": 3,
		"bolts": 4,
		"bar_speed": 390.0,
		"base_patience": 14.0,
		"base_pay": 22000,
		"spawn_weight": 20,
		"special": "standard",
	},
	{
		"id": "V05",
		"name": "Angkot",
		"start_day": 5,
		"bolts": 4,
		"bar_speed": 440.0,
		"base_patience": 11.5,
		"base_pay": 25000,
		"spawn_weight": 18,
		"special": "blink_below_30",
	},
	{
		"id": "V06",
		"name": "Truk Engkel",
		"start_day": 7,
		"bolts": 6,
		"bar_speed": 470.0,
		"base_patience": 17.5,
		"base_pay": 40000,
		"spawn_weight": 14,
		"special": "narrow_pump_15",
	},
	{
		"id": "V07",
		"name": "Mobil VIP",
		"start_day": 10,
		"bolts": 4,
		"bar_speed": 540.0,
		"base_patience": 9.5,
		"base_pay": 75000,
		"spawn_weight": 10,
		"special": "vip_mistake_penalty",
	},
	{
		"id": "V08",
		"name": "Kereta Api Nyasar",
		"start_day": 2,
		"bolts": 0,
		"bar_speed": 310.0,
		"base_patience": 15.5,
		"base_pay": 38000,
		"spawn_weight": 16,
		"special": "absurd_2stage",
		"minigame_1": "train_bolts",
		"minigame_2": "train_steam",
		"title_1": "KERETA NYASAR!",
		"subtitle_1": "Ketok 3 paku rel yang loncat!",
		"title_2": "UAP MELUAP!",
		"subtitle_2": "Tap layar saat tuas di zona hijau/emas!",
		"sfx_arrive": "train_horn",
		"sfx_depart": "train_horn",
		"accent_hex": "D95B43",
	},
	{
		"id": "V09",
		"name": "Helikopter Bos",
		"start_day": 3,
		"bolts": 0,
		"bar_speed": 340.0,
		"base_patience": 15.0,
		"base_pay": 46000,
		"spawn_weight": 15,
		"special": "absurd_2stage",
		"minigame_1": "heli_rotor",
		"minigame_2": "heli_balance",
		"title_1": "HELI KENDOR!",
		"subtitle_1": "Tap layar saat baut lewat zona emas!",
		"title_2": "EKOR OLENG!",
		"subtitle_2": "Tap penyeimbang bertanda panah 4x!",
		"sfx_arrive": "heli_thump",
		"sfx_depart": "heli_thump",
		"accent_hex": "E8A444",
	},
	{
		"id": "V10",
		"name": "Drone Paket COD",
		"start_day": 2,
		"bolts": 0,
		"bar_speed": 290.0,
		"base_patience": 14.5,
		"base_pay": 30000,
		"spawn_weight": 18,
		"special": "absurd_2stage",
		"minigame_1": "drone_tape",
		"minigame_2": "drone_cod",
		"title_1": "DRONE COD!",
		"subtitle_1": "Tempel 3 lakban di titik retak!",
		"title_2": "PAKET GOYANG!",
		"subtitle_2": "Tap layar tepat di tengah pita emas!",
		"sfx_arrive": "drone_buzz",
		"sfx_depart": "drone_buzz",
		"accent_hex": "5C9A72",
	},
	{
		"id": "V11",
		"name": "Pesawat Nyangkut",
		"start_day": 3,
		"bolts": 0,
		"bar_speed": 360.0,
		"base_patience": 15.5,
		"base_pay": 52000,
		"spawn_weight": 15,
		"special": "absurd_2stage",
		"minigame_1": "plane_crank",
		"minigame_2": "plane_launch",
		"title_1": "MESIN BATUK!",
		"subtitle_1": "Tap tuas hijau & merah bergantian!",
		"title_2": "GAS LEPAS LANDAS!",
		"subtitle_2": "Geser tuas merah ke atas ke zona hijau!",
		"sfx_arrive": "plane_zoom",
		"sfx_depart": "plane_zoom",
		"accent_hex": "E07A5F",
	},
	{
		"id": "V12",
		"name": "Kapal Laut Nyasar",
		"start_day": 2,
		"bolts": 0,
		"bar_speed": 320.0,
		"base_patience": 16.5,
		"base_pay": 55000,
		"spawn_weight": 16,
		"special": "absurd_2stage",
		"minigame_1": "ship_leaks",
		"minigame_2": "ship_bail",
		"title_1": "KAPAL BOCOR!",
		"subtitle_1": "Sumbat 3 air mancur pakai ban!",
		"title_2": "KURAS AIR!",
		"subtitle_2": "Tap-tap pompa kuning sampai kering!",
		"sfx_arrive": "ship_horn",
		"sfx_depart": "ship_horn",
		"accent_hex": "3B9AD9",
	},
	{
		"id": "V13",
		"name": "Tank Nyasar",
		"start_day": 3,
		"bolts": 0,
		"bar_speed": 350.0,
		"base_patience": 16.5,
		"base_pay": 62000,
		"spawn_weight": 14,
		"special": "absurd_2stage",
		"minigame_1": "tank_belt",
		"minigame_2": "tank_cork",
		"title_1": "RANTAI PUTUS!",
		"subtitle_1": "",
		"title_2": "MERIAM SUMBAT!",
		"subtitle_2": "",
		"sfx_arrive": "metal_clang",
		"sfx_depart": "metal_clang",
		"accent_hex": "5E7A4A",
	},
	{
		"id": "V14",
		"name": "Buldozer Ngamuk",
		"start_day": 3,
		"bolts": 0,
		"bar_speed": 340.0,
		"base_patience": 16.5,
		"base_pay": 58000,
		"spawn_weight": 14,
		"special": "absurd_2stage",
		"minigame_1": "dozer_mud",
		"minigame_2": "dozer_rocks",
		"title_1": "SEKOP LUMPUR!",
		"subtitle_1": "",
		"title_2": "BATU NYANGKUT!",
		"subtitle_2": "",
		"sfx_arrive": "metal_clang",
		"sfx_depart": "pump_tick",
		"accent_hex": "E5A926",
	},
	{
		"id": "V15",
		"name": "Forklift Oleng",
		"start_day": 2,
		"bolts": 0,
		"bar_speed": 320.0,
		"base_patience": 16.0,
		"base_pay": 42000,
		"spawn_weight": 15,
		"special": "absurd_2stage",
		"minigame_1": "fork_stack",
		"minigame_2": "fork_crank",
		"title_1": "SUSUN KARDUS!",
		"subtitle_1": "",
		"title_2": "PUTAR KEREKAN!",
		"subtitle_2": "",
		"sfx_arrive": "wrench_tap",
		"sfx_depart": "pump_tick",
		"accent_hex": "EA6A2B",
	},
	{
		"id": "V16",
		"name": "Gerobak Sorong",
		"start_day": 1,
		"bolts": 0,
		"bar_speed": 280.0,
		"base_patience": 15.5,
		"base_pay": 26000,
		"spawn_weight": 17,
		"special": "absurd_2stage",
		"minigame_1": "barrow_nails",
		"minigame_2": "barrow_toss",
		"title_1": "CABUT PAKU!",
		"subtitle_1": "",
		"title_2": "LEMPAR SEMEN!",
		"subtitle_2": "",
		"sfx_arrive": "tape_slap",
		"sfx_depart": "patch_good",
		"accent_hex": "C96B35",
	},
	{
		"id": "V17",
		"name": "UFO Nyasar",
		"start_day": 2,
		"bolts": 0,
		"bar_speed": 340.0,
		"base_patience": 16.5,
		"base_pay": 68000,
		"spawn_weight": 15,
		"special": "absurd_2stage",
		"minigame_1": "ufo_wires",
		"minigame_2": "ufo_simon",
		"title_1": "KABEL ALIEN!",
		"subtitle_1": "",
		"title_2": "SANDI UFO!",
		"subtitle_2": "",
		"sfx_arrive": "drone_buzz",
		"sfx_depart": "plane_zoom",
		"accent_hex": "6E5AE0",
	},
]

const UPGRADES_CONFIG: Dictionary = {
	"wrench_level": {
		"id": "wrench_level",
		"name": "Kunci Pas Elektrik",
		"desc": "Peluang +10%/lv aksi ganda (2 baut / 2 aksi spesial sekaligus).",
		"base_cost": 15000,
		"mult": 1.55,
	},
	"patch_level": {
		"id": "patch_level",
		"name": "Lem Karet Vulkanisir",
		"desc": "Perlebar zona hijau/emas Tahap 2 & minigame spesial +5%/lv.",
		"base_cost": 20000,
		"mult": 1.60,
	},
	"compressor_level": {
		"id": "compressor_level",
		"name": "Kompresor Tabung Besar",
		"desc": "Perlebar zona aman pompa/gas +0.8 PSI/lv & laju isi/kuras +5%/lv.",
		"base_cost": 25000,
		"mult": 1.60,
	},
	"lounge_level": {
		"id": "lounge_level",
		"name": "Kursi Tunggu & Es Teh",
		"desc": "Memperlambat turunnya kesabaran di Slot 2 & 3 sebesar 5%/lv.",
		"base_cost": 18000,
		"mult": 1.50,
	},
	"tariff_level": {
		"id": "tariff_level",
		"name": "Tarif Bengkel Resmi",
		"desc": "Meningkatkan bayaran dasar seluruh kendaraan +12%/lv.",
		"base_cost": 30000,
		"mult": 1.70,
	},
}

const COSMETIC_CATEGORY_ORDER: Array[String] = ["tent", "sign", "outfit", "pet", "decor", "lamp"]

const COSMETIC_CATEGORY_META: Dictionary = {
	"tent": {"short": "Atap", "title": "Atap & Kanopi Bengkel", "badge": "ATAP"},
	"sign": {"short": "Plang", "title": "Plang Ban Bengkel", "badge": "PLANG"},
	"outfit": {"short": "Seragam", "title": "Seragam & Topi Mekanik", "badge": "BAJU"},
	"pet": {"short": "Hewan", "title": "Hewan Peliharaan Bengkel", "badge": "HEWAN"},
	"decor": {"short": "Dekor", "title": "Hiasan Bengkel & Trotoar", "badge": "DEKOR"},
	"lamp": {"short": "Lampu", "title": "Lampu & Suasana Malam", "badge": "LAMPU"},
}

const COSMETICS_CONFIG: Dictionary = {
	"tent": [
		{"id": "tent_default", "name": "Terpal Biru Standar", "price": 0, "desc": "Terpal klasik bengkel pinggir jalan.", "bonus_tag": "", "swatch_a": "487EA8", "swatch_b": "3B6A8F", "iap_only": false},
		{"id": "tent_emerald", "name": "Kanopi Daun Pandan", "price": 40000, "desc": "Atap hijau sejuk bergaris krem, bikin bengkel adem dipandang.", "bonus_tag": "", "swatch_a": "54916A", "swatch_b": "DCE8D3", "iap_only": false},
		{"id": "tent_pecel", "name": "Tenda Pecel Lele", "price": 75000, "desc": "Tenda oranye-kuning khas tenda malam pinggir jalan.", "bonus_tag": "", "swatch_a": "EB8228", "swatch_b": "FCE38A", "iap_only": false},
		{"id": "tent_baja", "name": "Kanopi Baja Ringan Merah", "price": 250000, "desc": "Kanopi kokoh warna merah berani berlapis lis baja.", "bonus_tag": "", "swatch_a": "C84337", "swatch_b": "A3352B", "iap_only": false},
		{"id": "tent_retro", "name": "Kanopi Retro Pastel", "price": 380000, "desc": "Garis mint & koral bergaya kafe bengkel estetik.", "bonus_tag": "", "swatch_a": "7EC4B0", "swatch_b": "E07A5F", "iap_only": false},
		{"id": "tent_sultan", "name": "Bengkel Modern Emas-Hitam", "price": 750000, "desc": "Tampilan premium emas-hitam bermahkota berkilau.", "bonus_tag": "", "swatch_a": "2A2320", "swatch_b": "F5B301", "iap_only": false},
		{"id": "tent_balap", "name": "Atap Paddock Juara", "price": 1200000, "desc": "Atap merah-emas ala tim balap pro + piala mini di lis atap.", "bonus_tag": "+Rp 3.000/unit", "swatch_a": "C6342C", "swatch_b": "F5B301", "iap_only": false},
	],
	"sign": [
		{"id": "sign_wood", "name": "Ban Bekas Klasik", "price": 0, "desc": "Ban bekas legendaris bertuliskan cat putih TAMBAL BAN khas pinggir jalan Indonesia.", "bonus_tag": "", "swatch_a": "2E2926", "swatch_b": "F7F4EC", "iap_only": false},
		{"id": "sign_retro", "name": "Ban Retro Whitewall", "price": 55000, "desc": "Ban klasik bergaris putih & biru enamel lengkap dengan paku krom.", "bonus_tag": "", "swatch_a": "354A61", "swatch_b": "FFFBF5", "iap_only": false},
		{"id": "sign_neon", "name": "Ban Neon Nyala", "price": 180000, "desc": "Ban bekas berbingkai cincin neon amber hangat yang mencolok di jalan.", "bonus_tag": "+Rp 1.000/unit", "swatch_a": "2B2420", "swatch_b": "FFAA44", "iap_only": false},
		{"id": "sign_sultan", "name": "Ban Emas Sultan", "price": 550000, "desc": "Ban hitam legam bervelg emas metalik, bintang kembar, & mahkota mini.", "bonus_tag": "+Rp 2.500/unit", "swatch_a": "1D1A18", "swatch_b": "F5B301", "iap_only": false},
	],
	"outfit": [
		{"id": "outfit_default", "name": "Kaos Oranye & Topi Biru", "price": 0, "desc": "Seragam mekanik andalan sehari-hari.", "bonus_tag": "", "swatch_a": "EB8228", "swatch_b": "487EA8", "iap_only": false},
		{"id": "outfit_denim", "name": "Wearpack Denim Bengkel", "price": 45000, "desc": "Baju kerja biru denim klasik, topi merah, & apron kulit.", "bonus_tag": "", "swatch_a": "4B6D8E", "swatch_b": "C84337", "iap_only": false},
		{"id": "outfit_ojol", "name": "Jaket Hijau Kilat", "price": 110000, "desc": "Jaket hijau segar & topi sport ala kru gerak cepat.", "bonus_tag": "", "swatch_a": "3BA55D", "swatch_b": "2B2420", "iap_only": false},
		{"id": "outfit_racing", "name": "Seragam Kru Pitstop", "price": 280000, "desc": "Baju pitstop merah-putih & kunci emas. Peluang dobel baut +8%.", "bonus_tag": "+8% Dobel Baut", "swatch_a": "C6342C", "swatch_b": "FAF1DF", "iap_only": false},
		{"id": "outfit_sultan", "name": "Jas Juragan Bengkel", "price": 650000, "desc": "Rompi espresso-emas, mahkota juragan, & kunci emas murni.", "bonus_tag": "+Rp 2.500/unit", "swatch_a": "2A2320", "swatch_b": "F5B301", "iap_only": false},
	],
	"pet": [
		{"id": "pet_none", "name": "Tidak Ada", "price": 0, "desc": "Fokus kerja sendiri tanpa hewan peliharaan.", "bonus_tag": "", "swatch_a": "E7D7BF", "swatch_b": "C4AD8E", "iap_only": false},
		{"id": "pet_cat_oyen", "name": "Kucing Oren Tidur", "price": 120000, "desc": "Otomatis memberi bonus tip +Rp 1.500 per kendaraan.", "bonus_tag": "+Rp 1.500/unit", "swatch_a": "D9822B", "swatch_b": "F9D371", "iap_only": false},
		{"id": "pet_rooster", "name": "Ayam Jago", "price": 300000, "desc": "Berkokok semangat, menambah +3 detik durasi shift harian.", "bonus_tag": "+3d Shift", "swatch_a": "FFFBF5", "swatch_b": "C84337", "iap_only": false},
		{"id": "pet_shiba", "name": "Anjing Penjaga Ceria", "price": 450000, "desc": "Berekor melambai menghibur pelanggan. Sabar antrean lebih awet 8%.", "bonus_tag": "-8% Sabar Antre", "swatch_a": "D88B44", "swatch_b": "FFFBF5", "iap_only": false},
		{"id": "pet_parrot", "name": "Burung Beo Bengkel", "price": 600000, "desc": "Pandai menyapa pelanggan! Tip +Rp 2.500 & +2 detik durasi shift.", "bonus_tag": "+Rp 2.500 & +2d", "swatch_a": "3E9B8B", "swatch_b": "FCE38A", "iap_only": false},
	],
	"decor": [
		{"id": "decor_none", "name": "Bengkel Polos", "price": 0, "desc": "Tampilan rapi bersih tanpa hiasan tambahan.", "bonus_tag": "", "swatch_a": "E7D7BF", "swatch_b": "C4AD8E", "iap_only": false},
		{"id": "decor_pennant", "name": "Bendera Rumbai Meriah", "price": 35000, "desc": "Untaian bendera segitiga warna-warni di bawah lis atap.", "bonus_tag": "", "swatch_a": "EB8228", "swatch_b": "7EC4B0", "iap_only": false},
		{"id": "decor_bensin", "name": "Rak Bensin Eceran", "price": 95000, "desc": "Rak botolan bensin eceran khas pinggir jalan. Tambah tip +Rp 800/unit.", "bonus_tag": "+Rp 800/unit", "swatch_a": "E8A636", "swatch_b": "C84337", "iap_only": false},
		{"id": "decor_coffee", "name": "Gerobak Warkop Mini", "price": 220000, "desc": "Kios kopi & toples kerupuk di samping bengkel. Sabar antre +6% awet.", "bonus_tag": "-6% Sabar Antre", "swatch_a": "8C4A1E", "swatch_b": "B5EAD7", "iap_only": false},
		{"id": "decor_trophy", "name": "Piala & Panji Juara", "price": 480000, "desc": "Panji kembar di gerbang & pajangan piala emas di meja kerja.", "bonus_tag": "+Rp 2.000/unit", "swatch_a": "F5B301", "swatch_b": "C84337", "iap_only": false},
	],
	"lamp": [
		{"id": "lamp_default", "name": "Lampu Jalan Standar", "price": 0, "desc": "Tiang lampu besi cokelat klasik dengan bohlam hangat.", "bonus_tag": "", "swatch_a": "5A2E12", "swatch_b": "FFAA44", "iap_only": false},
		{"id": "lamp_string", "name": "Lampu Bohlam Kafe", "price": 65000, "desc": "Deretan 7 bohlam gantung hangat ala kafe di bawah kanopi.", "bonus_tag": "", "swatch_a": "FFAA44", "swatch_b": "FFFBF5", "iap_only": false},
		{"id": "lamp_lantern", "name": "Lampion Merah Hangat", "price": 165000, "desc": "Lampion gantung bercahaya di gerbang & sudut atap. Sabar antre +5% awet.", "bonus_tag": "-5% Sabar Antre", "swatch_a": "D64538", "swatch_b": "F5B301", "iap_only": false},
		{"id": "lamp_spot", "name": "Lampu Sorot Showroom", "price": 420000, "desc": "3 lampu sorot perak modern & tiang lampu ganda yang elegan.", "bonus_tag": "+Rp 1.800/unit", "swatch_a": "E5DEC9", "swatch_b": "FFAA44", "iap_only": false},
	],
}

const IAP_PRODUCTS: Dictionary = {
	"remove_ads": {
		"id": "remove_ads",
		"name": "Bebas Iklan Paksa",
		"price_label": "Rp 19.000",
		"desc": "Menghapus seluruh iklan interstitial antar hari.",
	},
	"sultan_pack": {
		"id": "sultan_pack",
		"name": "Paket Bengkel Sultan",
		"price_label": "Rp 39.000",
		"desc": "Bebas Iklan + Rp 250.000 + Tenda Sultan + +15% zona tambal.",
	},
}

var current_reputation: int = MAX_REPUTATION
var shift_earned_money: int = 0
var shift_vehicles_served: int = 0
var is_shift_active: bool = false
var _pause_reasons: Array[String] = []
var _last_applied_3d_scale: float = 1.0
var _last_applied_msaa: Viewport.MSAA = Viewport.MSAA_DISABLED


func _ready() -> void:
	# Android Guide §A.3: Pastikan tombol Back Android tidak langsung menutup game.
	ProjectSettings.set_setting("application/config/quit_on_go_back", false)
	get_tree().set_quit_on_go_back(false)
	process_mode = Node.PROCESS_MODE_ALWAYS

	if AdsManager != null and not AdsManager.iap_purchased.is_connected(_on_iap_purchased):
		AdsManager.iap_purchased.connect(_on_iap_purchased)

	Loc.set_lang(get_language())
	apply_runtime_graphics_quality()
	_sync_audio_and_haptics()


func _notification(what: int) -> void:
	match what:
		NOTIFICATION_APPLICATION_FOCUS_OUT, NOTIFICATION_APPLICATION_PAUSED, NOTIFICATION_WM_WINDOW_FOCUS_OUT:
			push_pause_reason("lifecycle")
			if SaveManager != null:
				SaveManager.save_now()
		NOTIFICATION_APPLICATION_FOCUS_IN, NOTIFICATION_APPLICATION_RESUMED, NOTIFICATION_WM_WINDOW_FOCUS_IN:
			pop_pause_reason("lifecycle")
		NOTIFICATION_WM_CLOSE_REQUEST:
			if SaveManager != null:
				SaveManager.save_now()


# --- Quality & Android GPU Safety ---

static func effective_msaa_3d(preset_msaa: int, force_mobile: bool = false) -> Viewport.MSAA:
	# WAJIB di baris pertama: kunci MSAA 3D mobile mati untuk mencegah FBO leak GLES3 Android.
	if force_mobile or OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		return Viewport.MSAA_DISABLED
	match clampi(preset_msaa, 0, 2):
		1:
			return Viewport.MSAA_2X
		2:
			return Viewport.MSAA_4X
		_:
			return Viewport.MSAA_DISABLED


static func effective_resolution_scale(user_pct: int, preset_scale: float, is_auto: bool, force_mobile: bool = false) -> float:
	var s: float = (float(user_pct) / 100.0) * preset_scale
	if is_auto and (force_mobile or OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")):
		s = minf(s, 0.85)
	return clampf(s, 0.5, 1.0)


func apply_runtime_graphics_quality() -> void:
	var preset: String = get_quality_preset()
	var is_auto: bool = preset == "auto"
	var target_scale: float = 1.0
	var requested_msaa: int = 2
	var is_mobile_env: bool = OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios")

	match preset:
		"low":
			target_scale = effective_resolution_scale(100, 0.75, false)
			requested_msaa = 0
		"medium":
			target_scale = effective_resolution_scale(100, 0.85, false)
			requested_msaa = 0 if is_mobile_env else 1
		"high":
			target_scale = 1.0
			requested_msaa = 2
		_:
			# Auto: turunkan resolusi 3D ke <= 0.85 di HP agar 2D UI tetap tajam & 60 FPS stabil.
			target_scale = effective_resolution_scale(100, 0.85 if is_mobile_env else 1.0, true)
			requested_msaa = 0 if is_mobile_env else 2

	var msaa_mode: Viewport.MSAA = effective_msaa_3d(requested_msaa)
	var vp: Viewport = get_viewport()
	if vp != null:
		vp.msaa_3d = msaa_mode
		vp.scaling_3d_scale = target_scale
	_last_applied_3d_scale = target_scale
	_last_applied_msaa = msaa_mode
	quality_settings_applied.emit(target_scale, msaa_mode)


func get_last_applied_3d_scale() -> float:
	return _last_applied_3d_scale


func get_last_applied_msaa() -> Viewport.MSAA:
	return _last_applied_msaa


func get_particle_scale_multiplier() -> float:
	match get_quality_preset():
		"low":
			return 0.4
		"medium":
			return 0.7
		"high":
			return 1.0
		_:
			return 0.65 if (OS.has_feature("mobile") or OS.has_feature("android")) else 1.0


# --- Pause Reference Counter ---

func push_pause_reason(reason: String) -> void:
	if reason in _pause_reasons:
		return
	_pause_reasons.append(reason)
	_apply_pause_state()


func pop_pause_reason(reason: String) -> void:
	if not (reason in _pause_reasons):
		return
	_pause_reasons.erase(reason)
	_apply_pause_state()


func clear_pause_reasons() -> void:
	_pause_reasons.clear()
	_apply_pause_state()


func is_game_paused() -> bool:
	return not _pause_reasons.is_empty()


func _apply_pause_state() -> void:
	var paused_now: bool = not _pause_reasons.is_empty()
	if get_tree() != null:
		get_tree().paused = paused_now
	pause_state_changed.emit(paused_now)


# --- State Getters & Setters ---

func _state() -> Dictionary:
	return SaveManager.get_state()


func get_current_day() -> int:
	return int(_state().get("current_day", 1))


func get_money() -> int:
	return int(_state().get("money", 0))


func is_ads_removed() -> bool:
	return bool(_state().get("is_ads_removed", false))


func has_sultan_pack() -> bool:
	return bool(_state().get("has_sultan_pack", false))


func get_upgrade_level(upgrade_id: String) -> int:
	var upgrades: Dictionary = _state().get("upgrades", {}) as Dictionary
	return clampi(int(upgrades.get(upgrade_id, 1)), 1, MAX_UPGRADE_LEVEL)


func get_equipped_cosmetic(category: String) -> String:
	var eq: Dictionary = _state().get("equipped_cosmetics", {}) as Dictionary
	var def_id: String = str(SaveManager.COSMETIC_DEFAULTS.get(category, ""))
	return str(eq.get(category, def_id))


func get_cosmetic_entry(category: String, item_id: String) -> Dictionary:
	if not COSMETICS_CONFIG.has(category):
		return {}
	for entry: Dictionary in (COSMETICS_CONFIG[category] as Array):
		if str(entry["id"]) == item_id:
			return entry
	return {}


func get_total_cosmetic_count() -> int:
	var total: int = 0
	for cat: String in COSMETIC_CATEGORY_ORDER:
		total += (COSMETICS_CONFIG[cat] as Array).size()
	return total


func get_unlocked_cosmetic_count() -> int:
	var count: int = 0
	for cat: String in COSMETIC_CATEGORY_ORDER:
		for entry: Dictionary in (COSMETICS_CONFIG[cat] as Array):
			if is_cosmetic_unlocked(str(entry["id"])):
				count += 1
	return count


func get_cosmetic_tip_bonus() -> int:
	var bonus: int = 0
	match get_equipped_cosmetic("tent"):
		"tent_balap":
			bonus += 3000
	match get_equipped_cosmetic("sign"):
		"sign_neon":
			bonus += 1000
		"sign_sultan":
			bonus += 2500
	match get_equipped_cosmetic("outfit"):
		"outfit_sultan":
			bonus += 2500
	match get_equipped_cosmetic("pet"):
		"pet_cat_oyen":
			bonus += 1500
		"pet_parrot":
			bonus += 2500
	match get_equipped_cosmetic("decor"):
		"decor_bensin":
			bonus += 800
		"decor_trophy":
			bonus += 2000
	match get_equipped_cosmetic("lamp"):
		"lamp_spot":
			bonus += 1800
	return bonus


func get_cosmetic_shift_bonus_sec() -> float:
	match get_equipped_cosmetic("pet"):
		"pet_rooster":
			return 3.0
		"pet_parrot":
			return 2.0
	return 0.0


func get_cosmetic_patience_slow_bonus() -> float:
	var slow: float = 0.0
	if get_equipped_cosmetic("pet") == "pet_shiba":
		slow += 0.08
	if get_equipped_cosmetic("decor") == "decor_coffee":
		slow += 0.06
	if get_equipped_cosmetic("lamp") == "lamp_lantern":
		slow += 0.05
	return slow


func is_cosmetic_unlocked(item_id: String) -> bool:
	var unlocked: Array = _state().get("unlocked_cosmetics", []) as Array
	return item_id in unlocked


func is_music_enabled() -> bool:
	var settings: Dictionary = _state().get("settings", {}) as Dictionary
	return bool(settings.get("music_enabled", true))


func is_sfx_enabled() -> bool:
	var settings: Dictionary = _state().get("settings", {}) as Dictionary
	return bool(settings.get("sfx_enabled", true))


func is_vibration_enabled() -> bool:
	var settings: Dictionary = _state().get("settings", {}) as Dictionary
	return bool(settings.get("vibration_enabled", true))


func is_reduced_motion() -> bool:
	var settings: Dictionary = _state().get("settings", {}) as Dictionary
	return bool(settings.get("reduced_motion", false))


func get_quality_preset() -> String:
	var settings: Dictionary = _state().get("settings", {}) as Dictionary
	return str(settings.get("quality_preset", "auto"))


func get_language() -> String:
	var settings: Dictionary = _state().get("settings", {}) as Dictionary
	var code: String = str(settings.get("language", "id")).to_lower()
	return "en" if code == "en" else "id"


func set_language(lang_code: String) -> void:
	var normalized: String = "en" if lang_code.to_lower() == "en" else "id"
	set_setting("language", normalized)


func set_setting(key: String, value: Variant) -> void:
	var st: Dictionary = _state()
	var settings: Dictionary = st.get("settings", {}) as Dictionary
	if key == "language":
		var norm_lang: String = "en" if str(value).to_lower() == "en" else "id"
		settings["language"] = norm_lang
		st["settings"] = settings
		Loc.set_lang(norm_lang)
		SaveManager.request_save()
		language_changed.emit(norm_lang)
		settings_changed.emit()
		return
	settings[key] = value
	st["settings"] = settings
	_sync_audio_and_haptics()
	if key == "quality_preset":
		apply_runtime_graphics_quality()
	SaveManager.request_save()
	settings_changed.emit()


func _sync_audio_and_haptics() -> void:
	if AudioManager != null:
		AudioManager.set_sfx_enabled(is_sfx_enabled())
		AudioManager.set_music_enabled(is_music_enabled())


func vibrate_ms(duration_ms: int) -> void:
	if not is_vibration_enabled():
		return
	if OS.has_feature("mobile") or OS.has_feature("android") or OS.has_feature("ios"):
		Input.vibrate_handheld(duration_ms)


# --- Difficulty & Economy Formulas (GDD §3 & §4) ---

static func get_shift_duration_for_day(day_number: int, has_rooster: bool) -> float:
	var base: float = minf(90.0, 60.0 + float(maxi(1, day_number) - 1) * 2.0)
	return base + (3.0 if has_rooster else 0.0)


func get_shift_duration() -> float:
	var base: float = get_shift_duration_for_day(get_current_day(), false)
	return base + get_cosmetic_shift_bonus_sec()


static func get_spawn_interval_for_day(day_number: int) -> float:
	return maxf(2.2, 5.5 - float(maxi(1, day_number) - 1) * 0.25)


func get_spawn_interval() -> float:
	return get_spawn_interval_for_day(get_current_day())


static func get_bar_speed_multiplier_for_day(day_number: int) -> float:
	return 1.0 + minf(0.85, float(maxi(1, day_number) - 1) * 0.04)


func get_bar_speed_multiplier() -> float:
	return get_bar_speed_multiplier_for_day(get_current_day())


static func get_upgrade_cost_for_level(upgrade_id: String, current_level: int) -> int:
	if not UPGRADES_CONFIG.has(upgrade_id) or current_level >= MAX_UPGRADE_LEVEL:
		return -1
	var cfg: Dictionary = UPGRADES_CONFIG[upgrade_id] as Dictionary
	var base_cost: float = float(cfg["base_cost"])
	var mult: float = float(cfg["mult"])
	return int(round(base_cost * pow(mult, float(maxi(1, current_level) - 1))))


func get_upgrade_cost(upgrade_id: String) -> int:
	return get_upgrade_cost_for_level(upgrade_id, get_upgrade_level(upgrade_id))


func get_double_bolt_chance() -> float:
	var lvl: int = get_upgrade_level("wrench_level")
	var outfit_bonus: float = 0.08 if get_equipped_cosmetic("outfit") == "outfit_racing" else 0.0
	return clampf(0.10 * float(lvl - 1) + outfit_bonus, 0.0, 0.95)


func get_patch_zone_multiplier() -> float:
	var lvl: int = get_upgrade_level("patch_level")
	var bonus: float = 0.05 * float(lvl - 1)
	if has_sultan_pack():
		bonus += 0.15
	return 1.0 + bonus


func get_pump_zone_bounds(vehicle_id: String) -> Vector2:
	var lvl: int = get_upgrade_level("compressor_level")
	var base_width: float = BASE_PUMP_MAX_PSI - BASE_PUMP_MIN_PSI
	var extra_width: float = 0.8 * float(lvl - 1)
	var total_width: float = base_width + extra_width
	if vehicle_id == "V06":
		total_width *= 0.85
	var center: float = (BASE_PUMP_MIN_PSI + BASE_PUMP_MAX_PSI) * 0.5
	var half_w: float = total_width * 0.5
	return Vector2(clampf(center - half_w, 5.0, 45.0), clampf(center + half_w, 10.0, MAX_PUMP_PSI - 2.0))


func get_pump_fill_rate() -> float:
	var lvl: int = get_upgrade_level("compressor_level")
	return BASE_PUMP_FILL_RATE * (1.0 + 0.05 * float(lvl - 1))


func get_compressor_zone_extra_norm() -> float:
	var lvl: int = get_upgrade_level("compressor_level")
	return (0.8 * float(lvl - 1)) / MAX_PUMP_PSI


func get_compressor_rate_multiplier() -> float:
	var lvl: int = get_upgrade_level("compressor_level")
	return 1.0 + 0.05 * float(lvl - 1)


func get_waiting_patience_rate_multiplier() -> float:
	var lvl: int = get_upgrade_level("lounge_level")
	return maxf(0.25, 1.0 - 0.05 * float(lvl - 1) - get_cosmetic_patience_slow_bonus())


func get_tariff_multiplier() -> float:
	var lvl: int = get_upgrade_level("tariff_level")
	return 1.0 + 0.12 * float(lvl - 1)


func get_vehicle_config(vehicle_id: String) -> Dictionary:
	for cfg: Dictionary in VEHICLES_CONFIG:
		if str(cfg["id"]) == vehicle_id:
			return cfg
	return VEHICLES_CONFIG[0]


static func is_special_vehicle(vehicle_id: String) -> bool:
	return vehicle_id in ["V08", "V09", "V10", "V11", "V12", "V13", "V14", "V15", "V16", "V17"]


func get_special_vehicle_config(vehicle_id: String) -> Dictionary:
	if not is_special_vehicle(vehicle_id):
		return {}
	for cfg: Dictionary in VEHICLES_CONFIG:
		if str(cfg["id"]) == vehicle_id:
			return cfg
	return {}


func get_all_special_vehicles() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for cfg: Dictionary in VEHICLES_CONFIG:
		if str(cfg.get("special", "")) == "absurd_2stage":
			out.append(cfg)
	return out


func get_available_vehicles_for_day(day_number: int) -> Array[Dictionary]:
	var available: Array[Dictionary] = []
	for cfg: Dictionary in VEHICLES_CONFIG:
		if int(cfg["start_day"]) <= day_number:
			available.append(cfg)
	return available


func pick_random_vehicle_for_day(day_number: int, rng: RandomNumberGenerator, excluded_ids: Array[String] = []) -> Dictionary:
	var pool: Array[Dictionary] = []
	for cfg: Dictionary in get_available_vehicles_for_day(day_number):
		if not (str(cfg["id"]) in excluded_ids):
			pool.append(cfg)
	if pool.is_empty():
		pool = get_available_vehicles_for_day(day_number)
	var total_weight: int = 0
	for cfg: Dictionary in pool:
		total_weight += int(cfg["spawn_weight"])
	var roll: int = rng.randi_range(1, maxi(1, total_weight))
	var acc: int = 0
	for cfg: Dictionary in pool:
		acc += int(cfg["spawn_weight"])
		if roll <= acc:
			return cfg
	return pool[0]


# --- Economy & Shift Actions ---

func add_money(amount: int) -> void:
	if amount == 0:
		return
	var st: Dictionary = _state()
	var updated: int = maxi(0, int(st.get("money", 0)) + amount)
	st["money"] = updated
	money_changed.emit(updated)


func start_shift() -> void:
	current_reputation = MAX_REPUTATION
	shift_earned_money = 0
	shift_vehicles_served = 0
	is_shift_active = true
	reputation_changed.emit(current_reputation)
	money_changed.emit(get_money())
	day_started.emit(get_current_day())


func record_vehicle_completed(vehicle_cfg: Dictionary, patch_perfect: bool, patience_ratio: float) -> int:
	var base_pay: float = float(vehicle_cfg["base_pay"]) * get_tariff_multiplier()
	var pay_int: int = int(round(base_pay))
	var tip: int = 0
	if patch_perfect:
		tip += int(round(base_pay * 0.25))
	if str(vehicle_cfg["id"]) == "V03" and patience_ratio > 0.50:
		tip += 3000
	tip += get_cosmetic_tip_bonus()
	var total: int = pay_int + tip
	shift_earned_money += total
	shift_vehicles_served += 1
	add_money(total)
	return total


func lose_reputation(amount: int = 1) -> int:
	current_reputation = maxi(0, current_reputation - amount)
	reputation_changed.emit(current_reputation)
	return current_reputation


func revive_reputation() -> void:
	current_reputation = mini(MAX_REPUTATION, 2)
	reputation_changed.emit(current_reputation)


func double_shift_earnings() -> int:
	if shift_earned_money <= 0:
		return 0
	var bonus: int = shift_earned_money
	shift_earned_money += bonus
	add_money(bonus)
	SaveManager.save_now()
	return bonus


func finish_shift(is_bankrupt: bool) -> void:
	is_shift_active = false
	SaveManager.save_now()
	day_ended.emit(shift_earned_money, shift_vehicles_served, is_bankrupt)


func advance_to_next_day() -> void:
	var st: Dictionary = _state()
	st["current_day"] = get_current_day() + 1
	SaveManager.save_now()


func buy_upgrade(upgrade_id: String) -> bool:
	var current_lvl: int = get_upgrade_level(upgrade_id)
	if current_lvl >= MAX_UPGRADE_LEVEL:
		return false
	var cost: int = get_upgrade_cost(upgrade_id)
	if cost < 0 or get_money() < cost:
		return false
	var st: Dictionary = _state()
	var upgrades: Dictionary = st.get("upgrades", {}) as Dictionary
	var new_lvl: int = current_lvl + 1
	upgrades[upgrade_id] = new_lvl
	st["upgrades"] = upgrades
	add_money(-cost)
	SaveManager.request_save()
	upgrade_purchased.emit(upgrade_id, new_lvl)
	return true


func buy_or_equip_cosmetic(category: String, item_id: String) -> bool:
	if not COSMETICS_CONFIG.has(category):
		return false
	var item_cfg: Dictionary = {}
	for entry: Dictionary in (COSMETICS_CONFIG[category] as Array):
		if str(entry["id"]) == item_id:
			item_cfg = entry
			break
	if item_cfg.is_empty():
		return false

	var st: Dictionary = _state()
	var unlocked: Array = st.get("unlocked_cosmetics", []) as Array
	if not (item_id in unlocked):
		var price: int = int(item_cfg["price"])
		if get_money() < price:
			return false
		add_money(-price)
		unlocked.append(item_id)
		st["unlocked_cosmetics"] = unlocked

	var eq: Dictionary = st.get("equipped_cosmetics", {}) as Dictionary
	eq[category] = item_id
	st["equipped_cosmetics"] = eq
	SaveManager.request_save()
	cosmetic_changed.emit(category, item_id)
	return true


func _on_iap_purchased(product_id: String) -> void:
	var st: Dictionary = _state()
	match product_id:
		"remove_ads":
			st["is_ads_removed"] = true
		"sultan_pack":
			st["is_ads_removed"] = true
			st["has_sultan_pack"] = true
			add_money(250000)
			var unlocked: Array = st.get("unlocked_cosmetics", []) as Array
			if not ("tent_sultan" in unlocked):
				unlocked.append("tent_sultan")
			st["unlocked_cosmetics"] = unlocked
			var eq: Dictionary = st.get("equipped_cosmetics", {}) as Dictionary
			eq["tent"] = "tent_sultan"
			st["equipped_cosmetics"] = eq
			cosmetic_changed.emit("tent", "tent_sultan")
	SaveManager.save_now()
	iap_state_changed.emit()


static func format_rp(amount: int) -> String:
	var neg: bool = amount < 0
	var s: String = str(absi(amount))
	var out: String = ""
	var count: int = 0
	var sep: String = "," if Loc.is_en() else "."
	for i: int in range(s.length() - 1, -1, -1):
		out = s[i] + out
		count += 1
		if count == 3 and i > 0:
			out = sep + out
			count = 0
	return ("-Rp " if neg else "Rp ") + out
