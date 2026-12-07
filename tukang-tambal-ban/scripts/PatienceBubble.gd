class_name PatienceBubble
extends Control

## PatienceBubble: Bar kesabaran kendaraan yang ringkas & bersih di atas kendaraan.
## Hanya menampilkan bar kesabaran bergaya meteran otomotif minimalis tanpa ikon,
## dialog, maupun teks nama kendaraan agar diorama bengkel tetap lega terlihat.

const BAR_CANVAS_SIZE := Vector2(92.0, 20.0)
const BAR_RECT := Rect2(5.0, 4.0, 82.0, 11.0)
const CORNER_R: int = 5

const INK_DARK := Color("4A3020")
const TRACK_BG := Color("31241D")
const TRACK_NOTCH := Color(0.16, 0.11, 0.08, 0.45)
const ANGER_RED := Color("E83B35")

var vehicle_id: String = "V02"
var patience_ratio: float = 1.0
var is_active_slot: bool = false
var _anim_time: float = 0.0
var _last_draw_time: float = -1.0
var _last_ratio_q: int = 100
var _last_critical: bool = false

var _shadow_sb: StyleBoxFlat = null
var _track_sb: StyleBoxFlat = null
var _fill_sb: StyleBoxFlat = null
var _gloss_sb: StyleBoxFlat = null
var _border_sb: StyleBoxFlat = null


func _ready() -> void:
	custom_minimum_size = BAR_CANVAS_SIZE
	size = BAR_CANVAS_SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = false
	_ensure_styleboxes()


func _ensure_styleboxes() -> void:
	if _track_sb != null:
		return
	_shadow_sb = StyleBoxFlat.new()
	_shadow_sb.bg_color = Color(0.20, 0.12, 0.07, 0.28)
	_shadow_sb.set_corner_radius_all(CORNER_R)

	_track_sb = StyleBoxFlat.new()
	_track_sb.bg_color = TRACK_BG
	_track_sb.set_corner_radius_all(CORNER_R)

	_fill_sb = StyleBoxFlat.new()
	_fill_sb.bg_color = Palette.UI_EMERALD
	_fill_sb.set_corner_radius_all(CORNER_R - 1)

	_gloss_sb = StyleBoxFlat.new()
	_gloss_sb.bg_color = Color(1.0, 1.0, 1.0, 0.45)
	_gloss_sb.set_corner_radius_all(2)

	_border_sb = StyleBoxFlat.new()
	_border_sb.draw_center = false
	_border_sb.border_color = INK_DARK
	_border_sb.set_border_width_all(2)
	_border_sb.set_corner_radius_all(CORNER_R)


func update_state(v_id: String, _v_name: String, ratio: float, active_slot: bool, time_sec: float) -> void:
	var clamped: float = clampf(ratio, 0.0, 1.0)
	var ratio_q: int = int(round(clamped * 200.0))
	var critical: bool = clamped <= 0.28
	var changed: bool = (
		vehicle_id != v_id
		or is_active_slot != active_slot
		or ratio_q != _last_ratio_q
		or critical != _last_critical
	)

	vehicle_id = v_id
	patience_ratio = clamped
	is_active_slot = active_slot
	_anim_time = time_sec
	_last_ratio_q = ratio_q
	_last_critical = critical

	if changed or (critical and (_last_draw_time < 0.0 or absf(time_sec - _last_draw_time) >= 0.04)):
		_last_draw_time = time_sec
		queue_redraw()


func _draw() -> void:
	_ensure_styleboxes()
	var critical: bool = patience_ratio <= 0.28
	var shake := Vector2.ZERO
	if critical:
		shake = Vector2(
			sin(_anim_time * 46.0) * 1.2,
			cos(_anim_time * 58.0) * 0.7
		)

	var rect := Rect2(BAR_RECT.position + shake, BAR_RECT.size)

	# 1. Bayangan lembut di bawah bar agar kontras di atas trotoar krem
	draw_style_box(_shadow_sb, Rect2(rect.position + Vector2(0.0, 2.0), rect.size))

	# 2. Latar track dashboard gelap
	draw_style_box(_track_sb, rect)

	# 3. Isi bar kesabaran (hijau -> kuning -> merah berkedip saat kritis)
	var pad: float = 2.0
	var inner_w: float = rect.size.x - pad * 2.0
	var inner_h: float = rect.size.y - pad * 2.0
	var fill_w: float = inner_w * patience_ratio

	if fill_w > 1.5:
		var fill_col: Color
		var hi_col: Color
		if patience_ratio > 0.52:
			fill_col = Palette.UI_EMERALD
			hi_col = Color("8DE8B4")
		elif patience_ratio > 0.28:
			fill_col = Palette.UI_AMBER
			hi_col = Color("FFE288")
		else:
			var flash: bool = int(floor(_anim_time * 10.0)) % 2 == 0
			fill_col = Color("F0483E") if flash else Color("CC322A")
			hi_col = Color("FFA699")

		var fill_rect := Rect2(rect.position.x + pad, rect.position.y + pad, fill_w, inner_h)
		var fill_r: int = mini(CORNER_R - 1, int(floor(fill_w * 0.5)))
		_fill_sb.bg_color = fill_col
		_fill_sb.set_corner_radius_all(fill_r)
		draw_style_box(_fill_sb, fill_rect)

		# Kilau atas tipis agar terasa seperti indikator kaca dashboard
		var gloss_w: float = fill_w - 3.0
		if gloss_w > 2.0:
			var gloss_rect := Rect2(fill_rect.position.x + 1.5, fill_rect.position.y + 0.5, gloss_w, 2.2)
			_gloss_sb.bg_color = Color(hi_col.r, hi_col.g, hi_col.b, 0.62)
			draw_style_box(_gloss_sb, gloss_rect)

	# 4. Sekat segmen halus bergaya meteran otomotif (6 garis pembagi tipis)
	var segments: int = 6
	for s_i: int in range(1, segments):
		var nx: float = rect.position.x + pad + (inner_w * float(s_i) / float(segments))
		draw_line(
			Vector2(nx, rect.position.y + pad),
			Vector2(nx, rect.end.y - pad),
			TRACK_NOTCH,
			1.2
		)

	# 5. Bingkai luar tegas & bersih
	_border_sb.border_color = ANGER_RED if (critical and int(floor(_anim_time * 8.0)) % 2 == 0) else INK_DARK
	draw_style_box(_border_sb, rect)
