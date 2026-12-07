extends Node

## AdsManager: Wrapper AdMob (Rewarded & Interstitial) dan IAP (Google Play Billing)
## dengan mode Simulation Fallback (0.5 detik) saat plugin native tidak tersedia atau di desktop.

signal rewarded_ad_completed(reward_type: String)
signal rewarded_ad_failed(reward_type: String, reason: String)
signal interstitial_closed()
signal iap_purchased(product_id: String)
signal iap_failed(product_id: String, reason: String)
signal ad_simulation_started(ad_kind: String, label: String)
signal ad_simulation_finished()

const SIMULATION_DELAY_SEC: float = 0.5

var _is_busy: bool = false
var _native_admob: Object = null
var _native_billing: Object = null


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_detect_native_plugins()


func is_busy() -> bool:
	return _is_busy


func is_native_ads_available() -> bool:
	return _native_admob != null


func is_native_billing_available() -> bool:
	return _native_billing != null


func show_rewarded(reward_type: String) -> void:
	if _is_busy:
		rewarded_ad_failed.emit(reward_type, "Iklan sedang berjalan.")
		return
	_is_busy = true

	if _native_admob != null and _native_admob.has_method("show_rewarded_ad"):
		ad_simulation_started.emit("rewarded", "Memuat iklan hadiah...")
		_native_admob.call("show_rewarded_ad", reward_type)
		# Catatan: Saat SDK native terpasang, callback native perlu menyambungkan completion.
		# Jika fallback belum diikat, selesaikan aman setelah jeda singkat agar tidak deadlock.
		await get_tree().create_timer(SIMULATION_DELAY_SEC, true, false, true).timeout
		_is_busy = false
		ad_simulation_finished.emit()
		rewarded_ad_completed.emit(reward_type)
		return

	ad_simulation_started.emit("rewarded", "Simulasi Iklan Berhadiah (%s)..." % reward_type)
	await get_tree().create_timer(SIMULATION_DELAY_SEC, true, false, true).timeout
	if not is_inside_tree():
		_is_busy = false
		return
	_is_busy = false
	ad_simulation_finished.emit()
	rewarded_ad_completed.emit(reward_type)


func show_interstitial_if_eligible(day_number: int, is_ads_removed: bool) -> void:
	# Aturan GDD §5.2: Lindungi pemain baru pada Hari 1 dan Hari 2 (D <= 2).
	if is_ads_removed or day_number <= 2:
		interstitial_closed.emit()
		return
	if _is_busy:
		interstitial_closed.emit()
		return
	_is_busy = true

	if _native_admob != null and _native_admob.has_method("show_interstitial_ad"):
		ad_simulation_started.emit("interstitial", "Memuat jeda iklan...")
		_native_admob.call("show_interstitial_ad")
		await get_tree().create_timer(SIMULATION_DELAY_SEC, true, false, true).timeout
		_is_busy = false
		ad_simulation_finished.emit()
		interstitial_closed.emit()
		return

	ad_simulation_started.emit("interstitial", "Simulasi Iklan Jeda Hari...")
	await get_tree().create_timer(SIMULATION_DELAY_SEC, true, false, true).timeout
	if not is_inside_tree():
		_is_busy = false
		return
	_is_busy = false
	ad_simulation_finished.emit()
	interstitial_closed.emit()


func purchase_iap(product_id: String) -> void:
	if _is_busy:
		iap_failed.emit(product_id, "Transaksi lain sedang diproses.")
		return
	_is_busy = true

	if _native_billing != null and _native_billing.has_method("purchase"):
		ad_simulation_started.emit("iap", "Memproses Google Play Billing...")
		_native_billing.call("purchase", product_id)
		await get_tree().create_timer(SIMULATION_DELAY_SEC, true, false, true).timeout
		_is_busy = false
		ad_simulation_finished.emit()
		iap_purchased.emit(product_id)
		return

	ad_simulation_started.emit("iap", "Simulasi Pembelian IAP (%s)..." % product_id)
	await get_tree().create_timer(SIMULATION_DELAY_SEC, true, false, true).timeout
	if not is_inside_tree():
		_is_busy = false
		return
	_is_busy = false
	ad_simulation_finished.emit()
	iap_purchased.emit(product_id)


func _detect_native_plugins() -> void:
	for admob_name: String in ["PoingGodotAdMob", "AdMob", "GodotAdMob"]:
		if Engine.has_singleton(admob_name):
			_native_admob = Engine.get_singleton(admob_name)
			break
	for billing_name: String in ["GodotGooglePlayBilling", "PlayBilling"]:
		if Engine.has_singleton(billing_name):
			_native_billing = Engine.get_singleton(billing_name)
			break
