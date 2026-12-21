class_name Loc
extends RefCounted

## Loc: Tabel lokalisasi statis ringan Bahasa Indonesia ("id") & English ("en").
## Mendukung pergantian bahasa langsung saat game berjalan tanpa restart.

static var lang: String = "id"

const UI_TEXT: Dictionary = {
	# Common / Buttons
	"lang_btn_id": {"id": "Indonesia", "en": "English"},
	"lang_short": {"id": "ID", "en": "EN"},
	"on": {"id": "Aktif", "en": "On"},
	"off": {"id": "Mati", "en": "Off"},
	"owned": {"id": "Aktif", "en": "Owned"},
	"buy": {"id": "Beli", "en": "Buy"},
	"equip": {"id": "Pasang", "en": "Equip"},
	"equipped": {"id": "Terpasang", "en": "Equipped"},
	"maxed": {"id": "Maksimal", "en": "MAX"},
	"back": {"id": "Kembali", "en": "Back"},
	"close": {"id": "Tutup", "en": "Close"},
	"cancel": {"id": "Batal", "en": "Cancel"},
	"main_menu": {"id": "Menu Utama", "en": "Main Menu"},
	"day_fmt": {"id": "Hari %d", "en": "Day %d"},
	"start_day_fmt": {"id": "Mulai Hari %d", "en": "Start Day %d"},
	"start_next_day": {"id": "Mulai Hari Berikutnya", "en": "Start Next Day"},

	# Main Menu
	"menu_play": {"id": "Mulai", "en": "Play"},
	"menu_shop": {"id": "Toko & Upgrade", "en": "Shop & Upgrades"},
	"menu_settings": {"id": "Pengaturan", "en": "Settings"},
	"menu_credits": {"id": "Credits", "en": "Credits"},
	"menu_status_fmt": {"id": "Atap: %s  •  Koleksi: %d/%d", "en": "Roof: %s  •  Collection: %d/%d"},
	"menu_sultan_badge": {"id": "Paket Bengkel Sultan & Bebas Iklan Aktif", "en": "Sultan Pack & No-Ads Active"},

	# Gameplay HUD
	"hud_reputation": {"id": "Reputasi", "en": "Reputation"},
	"hud_cash": {"id": "Kas Bengkel", "en": "Cash"},
	"hud_turbo_ready": {"id": "Turbo 2x (Iklan)", "en": "2x Turbo (Ad)"},
	"hud_turbo_cd_fmt": {"id": "Turbo (%ds)", "en": "Turbo (%ds)"},
	"hud_turbo_busy": {"id": "Turbo Aktif...", "en": "Turbo Active..."},

	# Daily Recap
	"recap_title_bankrupt_fmt": {"id": "Bengkel Tutup  —  Hari %d", "en": "Shop Closed  —  Day %d"},
	"recap_title_fmt": {"id": "Laporan Hari %d", "en": "Day %d Report"},
	"recap_served_fmt": {"id": "Kendaraan Selesai Diperbaiki: %d Unit", "en": "Vehicles Repaired: %d"},
	"recap_earn_cap": {"id": "Total Pendapatan Shift Hari Ini", "en": "Today's Shift Earnings"},
	"recap_double_btn": {"id": "Klaim 2x Gaji (Tonton Iklan)", "en": "Claim 2x Pay (Watch Ad)"},
	"recap_continue_btn": {"id": "Lanjut ke Toko & Hari Berikutnya", "en": "Go to Shop & Next Day"},
	"recap_double_bonus_fmt": {"id": "%s (+2x BONUS!)", "en": "%s (+2x BONUS!)"},

	# Shop Modal
	"shop_title": {"id": "Toko & Upgrade", "en": "Shop & Upgrades"},
	"shop_tab_tools": {"id": "Peralatan", "en": "Tools"},
	"shop_tab_decor": {"id": "Dekorasi", "en": "Decor"},
	"shop_tab_iap": {"id": "Paket IAP", "en": "Bundles"},
	"shop_badge_level": {"id": "LEVEL", "en": "LEVEL"},
	"shop_badge_pack": {"id": "PAKET", "en": "PACK"},
	"shop_collection_title": {"id": "Koleksi Dekorasi Bengkel", "en": "Shop Decor Collection"},
	"shop_collection_fmt": {"id": "%d / %d Terbuka", "en": "%d / %d Unlocked"},
	"shop_bonus_fmt": {"id": "  Bonus: %s  ", "en": "  Bonus: %s  "},

	# Settings Modal
	"settings_title": {"id": "Pengaturan Bengkel", "en": "Shop Settings"},
	"set_lang_title": {"id": "Bahasa / Language", "en": "Language / Bahasa"},
	"set_lang_sub": {"id": "Pilih bahasa tampilan game", "en": "Choose display language"},
	"set_music_title": {"id": "Musik Latar (BGM)", "en": "Background Music"},
	"set_music_sub": {"id": "Musik bengkel yang ngebeat", "en": "Upbeat workshop soundtrack"},
	"set_sfx_title": {"id": "Efek Suara (SFX)", "en": "Sound Effects"},
	"set_sfx_sub": {"id": "Suara alat bengkel & antarmuka", "en": "Tools, tires & UI sounds"},
	"set_vib_title": {"id": "Getaran Haptic", "en": "Haptic Vibration"},
	"set_vib_sub": {"id": "Umpan balik getar saat menambal", "en": "Vibration feedback while patching"},
	"set_motion_title": {"id": "Kurangi Efek Gerak", "en": "Reduce Motion"},
	"set_motion_sub": {"id": "Nonaktifkan guncangan kamera", "en": "Disable camera shake effects"},
	"set_quality_title": {"id": "Kualitas Grafis 3D", "en": "3D Graphics Quality"},
	"set_quality_sub": {"id": "Sesuaikan resolusi render diorama", "en": "Adjust diorama render resolution"},
	"quality_auto": {"id": "Auto", "en": "Auto"},
	"quality_low": {"id": "Low (Hemat)", "en": "Low (Saver)"},
	"quality_medium": {"id": "Medium", "en": "Medium"},
	"quality_high": {"id": "High", "en": "High"},
	"settings_save_close": {"id": "Simpan & Tutup", "en": "Save & Close"},

	# Pause / Revive / Overtime / Exit
	"pause_title": {"id": "Bengkel Dijeda", "en": "Paused"},
	"pause_resume": {"id": "Lanjutkan Kerja", "en": "Resume"},
	"pause_to_menu": {"id": "Kembali ke Menu Utama", "en": "Back to Main Menu"},

	"revive_title": {"id": "Reputasi Bengkel Habis", "en": "Out of Reputation"},
	"revive_desc": {
		"id": "Tonton iklan singkat untuk memulihkan 2 Hati Reputasi dan 100% kesabaran seluruh antrean.",
		"en": "Watch a short ad to restore 2 Reputation Hearts and refill 100% patience for the queue."
	},
	"revive_yes": {"id": "Selamatkan Reputasi (Iklan)", "en": "Save Reputation (Ad)"},
	"revive_no": {"id": "Tutup Bengkel Hari Ini", "en": "Close Shop for Today"},

	"overtime_title": {"id": "Waktu Shift Habis", "en": "Shift Time Up"},
	"overtime_desc": {
		"id": "Masih ada pelanggan menunggu di antrean. Tambah +20 Detik Waktu Lembur lewat iklan?",
		"en": "Customers are still waiting in line. Add +20 Seconds of Overtime via an ad?"
	},
	"overtime_yes": {"id": "Lembur +20 Detik (Iklan)", "en": "+20s Overtime (Ad)"},
	"overtime_no": {"id": "Selesaikan Hari Ini", "en": "Finish Day"},

	"exit_title": {"id": "Keluar dari Bengkel?", "en": "Quit Game?"},
	"exit_desc": {
		"id": "Seluruh progres dan kas bengkel akan disimpan otomatis sebelum keluar.",
		"en": "All your progress and cash are saved automatically before exiting."
	},
	"exit_yes": {"id": "Ya, Keluar", "en": "Yes, Quit"},

	# Credits
	"credits_title": {"id": "Credits", "en": "Credits"},
	"credits_sub": {"id": "Tukang Tambal Ban Kilat", "en": "Turbo Tire Repair"},
	"credits_k1": {"id": "Konsep & Permainan", "en": "Concept & Game"},
	"credits_v1": {"id": "Simulasi Bengkel Tambal Ban Pinggir Jalan Indonesia", "en": "Indonesian Roadside Tire Repair Simulator"},
	"credits_k2": {"id": "Engine", "en": "Engine"},
	"credits_v2": {"id": "Godot Engine 4.7", "en": "Godot Engine 4.7"},
	"credits_k3": {"id": "Tipografi (Gratis Komersial)", "en": "Fonts (Free Commercial)"},
	"credits_v3": {"id": "Chewy (Apache 2.0) & Balsamiq Sans (SIL OFL 1.1)", "en": "Chewy (Apache 2.0) & Balsamiq Sans (SIL OFL 1.1)"},
	"credits_k4": {"id": "Visual 3D & Audio", "en": "3D Visuals & Audio"},
	"credits_v4": {"id": "Diorama 3D Prosedural & Musik Bengkel 128 BPM", "en": "Procedural 3D Diorama & 128 BPM Workshop Beats"},

	# System Overlays & Errors
	"loading": {"id": "Menyiapkan Bengkel...", "en": "Opening Shop..."},
	"ad_title": {"id": "Iklan Bengkel", "en": "Sponsor Break"},
	"ad_loading": {"id": "Memuat Iklan...", "en": "Loading Ad..."},
	"error_title": {"id": "Kendala Data Simpanan", "en": "Save Data Error"},
	"error_retry": {"id": "Coba Muat Ulang", "en": "Retry Load"},
	"error_new": {"id": "Mulai Bengkel Baru", "en": "Start New Shop"},
	"save_corrupt": {
		"id": "Data simpanan rusak atau tidak dapat dibaca. Coba muat ulang atau mulai Bengkel Baru.",
		"en": "Save data is corrupted or unreadable. Try reloading or start a New Shop."
	},

	# AdsManager fallback messages
	"ad_busy": {"id": "Iklan sedang berjalan.", "en": "An ad is already playing."},
	"ad_loading_rewarded": {"id": "Memuat iklan hadiah...", "en": "Loading reward ad..."},
	"ad_sim_rewarded_fmt": {"id": "Simulasi Iklan Berhadiah (%s)...", "en": "Simulated Reward Ad (%s)..."},
	"ad_loading_inter": {"id": "Memuat jeda iklan...", "en": "Loading ad break..."},
	"ad_sim_inter": {"id": "Simulasi Iklan Jeda Hari...", "en": "Simulated Between-Day Ad..."},
	"iap_busy": {"id": "Transaksi lain sedang diproses.", "en": "Another transaction is in progress."},
	"iap_loading": {"id": "Memproses Google Play Billing...", "en": "Processing Google Play Billing..."},
	"iap_sim_fmt": {"id": "Simulasi Pembelian IAP (%s)...", "en": "Simulated IAP Purchase (%s)..."},

	# 3D Door Sign
	"sign_closed": {"id": "TUTUP", "en": "CLOSED"},

	# Debug Panel [F1]
	"dbg_inf_on": {"id": "∞ Waktu: ON", "en": "∞ Time: ON"},
	"dbg_inf_off": {"id": "∞ Waktu: OFF", "en": "∞ Time: OFF"},
	"dbg_normal": {"id": "Normal", "en": "Normal"},
	"dbg_stage_hdr": {"id": "Lompat Tahap Reguler (kendaraan terakhir):", "en": "Jump Regular Stage (last vehicle):"},
	"dbg_st1": {"id": "1. Baut", "en": "1. Bolts"},
	"dbg_st2": {"id": "2. Tambal", "en": "2. Patch"},
	"dbg_st3": {"id": "3. Pompa", "en": "3. Pump"},
	"dbg_spec_hdr": {"id": "Kendaraan Spesial (2 minigame / kendaraan):", "en": "Special Vehicles (2 minigames each):"},
	"dbg_reg_hdr": {"id": "Kendaraan Reguler:", "en": "Regular Vehicles:"},
	"dbg_hint": {"id": "Tekan F1 lagi untuk sembunyikan panel saat bermain.", "en": "Press F1 again to hide panel while playing."},
	"dbg_v08": {"id": "V08 Kereta", "en": "V08 Train"},
	"dbg_v08_1": {"id": "1/2 Paku", "en": "1/2 Spikes"},
	"dbg_v08_2": {"id": "2/2 Uap", "en": "2/2 Steam"},
	"dbg_v09": {"id": "V09 Heli", "en": "V09 Heli"},
	"dbg_v09_1": {"id": "1/2 Baut", "en": "1/2 Bolts"},
	"dbg_v09_2": {"id": "2/2 Ekor", "en": "2/2 Tail"},
	"dbg_v10": {"id": "V10 Drone", "en": "V10 Drone"},
	"dbg_v10_1": {"id": "1/2 Lakban", "en": "1/2 Tape"},
	"dbg_v10_2": {"id": "2/2 COD", "en": "2/2 Box"},
	"dbg_v11": {"id": "V11 Pesawat", "en": "V11 Plane"},
	"dbg_v11_1": {"id": "1/2 Engkol", "en": "1/2 Crank"},
	"dbg_v11_2": {"id": "2/2 Gas", "en": "2/2 Throttle"},
	"dbg_v12": {"id": "V12 Kapal", "en": "V12 Ship"},
	"dbg_v12_1": {"id": "1/2 Sumbat", "en": "1/2 Plug"},
	"dbg_v12_2": {"id": "2/2 Kuras", "en": "2/2 Bail"},
	"dbg_v13": {"id": "V13 Tank", "en": "V13 Tank"},
	"dbg_v13_1": {"id": "1/2 Rantai", "en": "1/2 Track"},
	"dbg_v13_2": {"id": "2/2 Cabut", "en": "2/2 Cork"},
	"dbg_v14": {"id": "V14 Buldozer", "en": "V14 Dozer"},
	"dbg_v14_1": {"id": "1/2 Gosok", "en": "1/2 Scrub"},
	"dbg_v14_2": {"id": "2/2 Lempar", "en": "2/2 Fling"},
	"dbg_v15": {"id": "V15 Forklift", "en": "V15 Forklift"},
	"dbg_v15_1": {"id": "1/2 Susun", "en": "1/2 Stack"},
	"dbg_v15_2": {"id": "2/2 Kerek", "en": "2/2 Winch"},
	"dbg_v16": {"id": "V16 Gerobak", "en": "V16 Barrow"},
	"dbg_v16_1": {"id": "1/2 Paku", "en": "1/2 Nails"},
	"dbg_v16_2": {"id": "2/2 Ketapel", "en": "2/2 Toss"},
	"dbg_v17": {"id": "V17 UFO", "en": "V17 UFO"},
	"dbg_v17_1": {"id": "1/2 Kabel", "en": "1/2 Wires"},
	"dbg_v17_2": {"id": "2/2 Sandi", "en": "2/2 Code"},
	"dbg_v01": {"id": "V01 Sepeda (Tambal)", "en": "V01 Bike (Patch)"},
	"dbg_v02": {"id": "V02 Matic (2 Baut)", "en": "V02 Scooter (2 Bolts)"},
	"dbg_v03": {"id": "V03 Bebek (3 Baut)", "en": "V03 Moped (3 Bolts)"},
	"dbg_v04": {"id": "V04 Sedan (4 Baut)", "en": "V04 Sedan (4 Bolts)"},
	"dbg_v05": {"id": "V05 Angkot (5 Baut)", "en": "V05 Minibus (5 Bolts)"},
	"dbg_v06": {"id": "V06 Truk (6 Baut)", "en": "V06 Truck (6 Bolts)"},
	"dbg_v07": {"id": "V07 VIP (4 Baut)", "en": "V07 VIP (4 Bolts)"},

	# Floating Gameplay & Minigame Feedback
	"fb_special": {"id": "SPESIAL!", "en": "SPECIAL!"},
	"fb_patience_30": {"id": "+30% Sabar!", "en": "+30% Patience!"},
	"fb_patience_15": {"id": "+15% Sabar!", "en": "+15% Patience!"},
	"fb_left": {"id": "KABUR! -1 ♥", "en": "LEFT! -1 ♥"},
	"fb_wrong_order": {"id": "SALAH URUT!", "en": "WRONG ORDER!"},
	"fb_double_bolt": {"id": "2x Baut!", "en": "2x Bolts!"},
	"fb_perfect_25": {"id": "PERFECT! +25%", "en": "PERFECT! +25%"},
	"fb_vip_mad": {"id": "VIP KESAL! -3d", "en": "VIP MAD! -3s"},
	"fb_miss": {"id": "MELESET!", "en": "MISS!"},
	"fb_boom_vip": {"id": "BOOM! VIP -3d", "en": "BOOM! VIP -3s"},
	"fb_boom": {"id": "BOOM! +1.5d", "en": "BOOM! +1.5s"},
	"fb_queue_empty": {"id": "ANTREAN KOSONG!", "en": "QUEUE EMPTY!"},
	"fb_stage1_done": {"id": "TAHAP 1 BERES!", "en": "STAGE 1 DONE!"},
	"fb_next_2_2": {"id": "LANJUT 2/2!", "en": "STAGE 2/2!"},
	"fb_too_late": {"id": "KELEWAT!", "en": "TOO LATE!"},
	"fb_too_fast": {"id": "KECEPETAN!", "en": "TOO FAST!"},
	"fb_tap_pump": {"id": "TAP POMPA!", "en": "TAP PUMP!"},
	"fb_splash": {"id": "BYUR!", "en": "SPLASH!"},
	"fb_perfect": {"id": "PERFECT!", "en": "PERFECT!"},
	"fb_nice_steam": {"id": "PAS!", "en": "NICE!"},
	"fb_sealed": {"id": "RAPAT!", "en": "SEALED!"},
	"fb_double_clang": {"id": "DOBEL KLANG!", "en": "DOUBLE CLANG!"},
	"fb_clang1": {"id": "KLANG!", "en": "CLANG!"},
	"fb_clang2": {"id": "DUK!", "en": "THUNK!"},
	"fb_clang3": {"id": "AMAN BOS!", "en": "ALL GOOD!"},
	"fb_double_lock": {"id": "DOBEL KLEK!", "en": "DOUBLE LOCK!"},
	"fb_lock": {"id": "KLEK!", "en": "LOCKED!"},
	"fb_rotor_safe": {"id": "KIPAS AMAN!", "en": "ROTOR SAFE!"},
	"fb_double": {"id": "DOBEL!", "en": "DOUBLE!"},
	"fb_sip": {"id": "SIP!", "en": "NICE!"},
	"fb_brum": {"id": "BRUM!", "en": "VROOM!"},
	"fb_wrong_side": {"id": "SALAH SISI!", "en": "WRONG SIDE!"},
	"fb_double_tape": {"id": "DOBEL LAKBAN!", "en": "DOUBLE TAPE!"},
	"fb_rip": {"id": "SRAAAK!", "en": "RIIIP!"},
	"fb_cod_safe": {"id": "COD AMAN!", "en": "BOX SAFE!"},
	"fb_splash_miss": {"id": "BYUR! MELESET!", "en": "SPLASH! MISS!"},
	"fb_double_plug": {"id": "DOBEL SUMBAT!", "en": "DOUBLE PLUG!"},
	"fb_plop_plugged": {"id": "PLOP! MAMPET!", "en": "PLOP! PLUGGED!"},
	"fb_cork_pop": {"id": "PLOP! LEGA!", "en": "POP! CLEAR!"},
	"fb_lift": {"id": "NAIK!", "en": "LIFT!"},
	"fb_warp_ready": {"id": "WUSS! PENUH!", "en": "ZAP! CHARGED!"},
	"fb_snap": {"id": "KLIK! PAS!", "en": "SNAP! FIT!"},
	"fb_clean": {"id": "KINCLONG!", "en": "SPARKLE!"},
	"fb_yeet": {"id": "WUSS!", "en": "FLING!"},
	"fb_stacked": {"id": "MANTAP!", "en": "STACKED!"},
	"fb_wind": {"id": "KREK!", "en": "CRANK!"},
	"fb_yank": {"id": "CRUT!", "en": "YOINK!"},
	"fb_goal": {"id": "PLUNG!", "en": "SWISH!"},
	"fb_connected": {"id": "ZAP!", "en": "LINKED!"},
	"fb_beep": {"id": "BIP!", "en": "BEEP!"},
	"fb_watch": {"id": "ULANG!", "en": "REPLAY!"},
	"btn_left": {"id": "KIRI", "en": "LEFT"},
	"btn_right": {"id": "KANAN", "en": "RIGHT"},
	"btn_pump": {"id": "POMPA", "en": "PUMP"},
	"btn_crank": {"id": "ENGKOL", "en": "CRANK"},
	"btn_tap": {"id": "TAP!", "en": "TAP!"},
}

const VEHICLE_EN: Dictionary = {
	"V01": {"name": "Vintage Bike"},
	"V02": {"name": "Scooter"},
	"V03": {"name": "Delivery Bike"},
	"V04": {"name": "Family Car"},
	"V05": {"name": "Minibus"},
	"V06": {"name": "Cargo Truck"},
	"V07": {"name": "VIP Limo"},
	"V08": {"name": "Lost Train", "title_1": "STRAY TRAIN!", "title_2": "STEAM OVERLOAD!"},
	"V09": {"name": "Boss Chopper", "title_1": "LOOSE ROTOR!", "title_2": "TAIL WOBBLE!"},
	"V10": {"name": "COD Drone", "title_1": "CRACKED DRONE!", "title_2": "SHAKY PARCEL!"},
	"V11": {"name": "Stranded Plane", "title_1": "ENGINE COUGH!", "title_2": "TAKEOFF THROTTLE!"},
	"V12": {"name": "Lost Ship", "title_1": "LEAKING HULL!", "title_2": "BAIL WATER!"},
	"V13": {"name": "Lost Tank", "title_1": "BROKEN TRACK!", "title_2": "CLOGGED BARREL!"},
	"V14": {"name": "Mad Bulldozer", "title_1": "MUDDY BLADE!", "title_2": "STUCK BOULDERS!"},
	"V15": {"name": "Wobble Forklift", "title_1": "STACK CRATES!", "title_2": "SPIN WINCH!"},
	"V16": {"name": "Turbo Wheelbarrow", "title_1": "PULL NAILS!", "title_2": "TOSS CEMENT!"},
	"V17": {"name": "Lost UFO", "title_1": "ALIEN WIRES!", "title_2": "UFO SIGNAL!"},
}

const UPGRADE_EN: Dictionary = {
	"wrench_level": {
		"name": "Electric Wrench",
		"desc": "+10%/lv chance for double action (2 bolts / 2 special hits at once).",
	},
	"patch_level": {
		"name": "Vulcanized Glue",
		"desc": "Widens Stage 2 & special minigame green/gold zones +5%/lv.",
	},
	"compressor_level": {
		"name": "Big Air Compressor",
		"desc": "Widens pump/throttle safe zone +0.8 PSI/lv & fill/bail rate +5%/lv.",
	},
	"lounge_level": {
		"name": "Waiting Bench & Iced Tea",
		"desc": "Slows queue patience drain in Slots 2 & 3 by 5%/lv.",
	},
	"tariff_level": {
		"name": "Official Shop Rates",
		"desc": "Boosts base payout for all vehicles +12%/lv.",
	},
}

const COSMETIC_CAT_EN: Dictionary = {
	"tent": {"short": "Roof", "title": "Shop Roof & Canopy", "badge": "ROOF"},
	"sign": {"short": "Sign", "title": "Tire Shop Sign", "badge": "SIGN"},
	"outfit": {"short": "Outfit", "title": "Mechanic Uniform & Hat", "badge": "SUIT"},
	"pet": {"short": "Pet", "title": "Workshop Pets", "badge": "PET"},
	"decor": {"short": "Decor", "title": "Sidewalk & Shop Decor", "badge": "DECOR"},
	"lamp": {"short": "Lamp", "title": "Lights & Night Vibe", "badge": "LAMP"},
}

const COSMETIC_EN: Dictionary = {
	# Tent / Roof
	"tent_default": {"name": "Classic Blue Tarp", "desc": "Classic Indonesian roadside shop tarp.", "bonus_tag": ""},
	"tent_emerald": {"name": "Pandan Leaf Canopy", "desc": "Cool green canopy with cream stripes for a fresh vibe.", "bonus_tag": ""},
	"tent_pecel": {"name": "Street Stall Tarp", "desc": "Iconic warm orange-yellow night stall awning.", "bonus_tag": ""},
	"tent_baja": {"name": "Red Steel Awning", "desc": "Sturdy crimson steel awning with crisp trim.", "bonus_tag": ""},
	"tent_retro": {"name": "Retro Pastel Canopy", "desc": "Mint & coral stripes for a cozy café-garage feel.", "bonus_tag": ""},
	"tent_sultan": {"name": "Black & Gold Modern", "desc": "Luxury matte black & gold roof crowned with shine.", "bonus_tag": ""},
	"tent_balap": {"name": "Champion Paddock Roof", "desc": "Pro racing red-gold roof topped with a mini trophy.", "bonus_tag": "+Rp 3,000/job"},

	# Sign
	"sign_wood": {"name": "Classic Painted Tire", "desc": "Legendary roadside tire hand-painted TAMBAL BAN.", "bonus_tag": ""},
	"sign_retro": {"name": "Whitewall Retro Tire", "desc": "Classic white-stripe enamel blue tire with chrome studs.", "bonus_tag": ""},
	"sign_neon": {"name": "Glowing Neon Tire", "desc": "Used tire framed in a warm amber neon ring.", "bonus_tag": "+Rp 1,000/job"},
	"sign_sultan": {"name": "Golden Sultan Tire", "desc": "Jet-black tire with gold rim, twin stars & mini crown.", "bonus_tag": "+Rp 2,500/job"},

	# Outfit
	"outfit_default": {"name": "Orange Tee & Blue Cap", "desc": "Reliable everyday mechanic uniform.", "bonus_tag": ""},
	"outfit_denim": {"name": "Denim Coveralls", "desc": "Classic blue denim workwear, red cap & leather apron.", "bonus_tag": ""},
	"outfit_ojol": {"name": "Turbo Green Jacket", "desc": "Sporty bright green pit jacket & cap.", "bonus_tag": ""},
	"outfit_racing": {"name": "Pitstop Crew Suit", "desc": "Red-white racing suit & gold wrench. +8% double bolt chance.", "bonus_tag": "+8% 2x Bolt"},
	"outfit_sultan": {"name": "Boss Gold Vest", "desc": "Espresso-gold vest, boss crown & pure gold wrench.", "bonus_tag": "+Rp 2,500/job"},

	# Pet
	"pet_none": {"name": "No Pet", "desc": "Work solo without any shop mascot.", "bonus_tag": ""},
	"pet_cat_oyen": {"name": "Sleepy Ginger Cat", "desc": "Brings lucky bonus tips of +Rp 1,500 per vehicle.", "bonus_tag": "+Rp 1,500/job"},
	"pet_rooster": {"name": "Rooster Buddy", "desc": "Crows loud at dawn, adding +3 seconds to every shift.", "bonus_tag": "+3s Shift"},
	"pet_shiba": {"name": "Cheerful Watchdog", "desc": "Wags its tail to cheer customers. Patience drains 8% slower.", "bonus_tag": "-8% Drain"},
	"pet_parrot": {"name": "Workshop Parrot", "desc": "Greets everyone! +Rp 2,500 tip & +2s shift duration.", "bonus_tag": "+Rp 2,500 & +2s"},

	# Decor
	"decor_none": {"name": "Clean Minimal", "desc": "Neat and simple workshop with no extra props.", "bonus_tag": ""},
	"decor_pennant": {"name": "Festive Pennants", "desc": "Colorful triangle flags strung beneath the canopy.", "bonus_tag": ""},
	"decor_bensin": {"name": "Roadside Fuel Rack", "desc": "Iconic bottled fuel rack. Adds +Rp 800 tip per vehicle.", "bonus_tag": "+Rp 800/job"},
	"decor_coffee": {"name": "Mini Coffee Cart", "desc": "Keeps waiting drivers happy. Patience drains 6% slower.", "bonus_tag": "-6% Drain"},
	"decor_trophy": {"name": "Trophy & Banners", "desc": "Twin gate banners and a golden workbench trophy.", "bonus_tag": "+Rp 2,000/job"},

	# Lamp
	"lamp_default": {"name": "Classic Street Lamp", "desc": "Brown iron lamppost with a warm bulb.", "bonus_tag": ""},
	"lamp_string": {"name": "Café String Lights", "desc": "Row of 7 warm hanging bulbs under the awning.", "bonus_tag": ""},
	"lamp_lantern": {"name": "Warm Red Lanterns", "desc": "Glowing hanging lanterns. Patience drains 5% slower.", "bonus_tag": "-5% Drain"},
	"lamp_spot": {"name": "Showroom Spotlights", "desc": "3 modern silver spotlights and sleek twin lamps.", "bonus_tag": "+Rp 1,800/job"},
}

const IAP_EN: Dictionary = {
	"remove_ads": {
		"name": "Remove Forced Ads",
		"desc": "Removes all between-day interstitial ads.",
	},
	"sultan_pack": {
		"name": "Sultan Shop Bundle",
		"desc": "No Ads + Rp 250,000 + Sultan Roof + +15% patch zone.",
	},
}


static func is_en() -> bool:
	return lang == "en"


static func set_lang(code: String) -> void:
	lang = "en" if code == "en" else "id"


static func t(key: String, id_fallback: String = "") -> String:
	if UI_TEXT.has(key):
		var entry: Dictionary = UI_TEXT[key] as Dictionary
		return str(entry.get(lang, entry.get("id", id_fallback)))
	return id_fallback if not id_fallback.is_empty() else key


static func tf(key: String, args: Array) -> String:
	return t(key) % args


static func vehicle_name(vehicle_id: String, fallback: String) -> String:
	if is_en() and VEHICLE_EN.has(vehicle_id):
		return str((VEHICLE_EN[vehicle_id] as Dictionary).get("name", fallback))
	return fallback


static func special_title(vehicle_id: String, stage_num: int, fallback: String) -> String:
	if is_en() and VEHICLE_EN.has(vehicle_id):
		var key: String = "title_1" if stage_num == 1 else "title_2"
		return str((VEHICLE_EN[vehicle_id] as Dictionary).get(key, fallback))
	return fallback


static func upgrade_name(upg_id: String, fallback: String) -> String:
	if is_en() and UPGRADE_EN.has(upg_id):
		return str((UPGRADE_EN[upg_id] as Dictionary).get("name", fallback))
	return fallback


static func upgrade_desc(upg_id: String, fallback: String) -> String:
	if is_en() and UPGRADE_EN.has(upg_id):
		return str((UPGRADE_EN[upg_id] as Dictionary).get("desc", fallback))
	return fallback


static func cosmetic_cat_meta(cat: String, field: String, fallback: String) -> String:
	if is_en() and COSMETIC_CAT_EN.has(cat):
		return str((COSMETIC_CAT_EN[cat] as Dictionary).get(field, fallback))
	return fallback


static func cosmetic_name(item_id: String, fallback: String) -> String:
	if is_en() and COSMETIC_EN.has(item_id):
		return str((COSMETIC_EN[item_id] as Dictionary).get("name", fallback))
	return fallback


static func cosmetic_desc(item_id: String, fallback: String) -> String:
	if is_en() and COSMETIC_EN.has(item_id):
		return str((COSMETIC_EN[item_id] as Dictionary).get("desc", fallback))
	return fallback


static func cosmetic_bonus(item_id: String, fallback: String) -> String:
	if is_en() and COSMETIC_EN.has(item_id):
		return str((COSMETIC_EN[item_id] as Dictionary).get("bonus_tag", fallback))
	return fallback


static func iap_name(prod_id: String, fallback: String) -> String:
	if is_en() and IAP_EN.has(prod_id):
		return str((IAP_EN[prod_id] as Dictionary).get("name", fallback))
	return fallback


static func iap_desc(prod_id: String, fallback: String) -> String:
	if is_en() and IAP_EN.has(prod_id):
		return str((IAP_EN[prod_id] as Dictionary).get("desc", fallback))
	return fallback


static func price_label(raw: String) -> String:
	return raw.replace(".", ",") if is_en() else raw
