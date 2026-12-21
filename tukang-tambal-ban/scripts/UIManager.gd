class_name UIManager
extends Node

## UIManager: Mengelola seluruh antarmuka portrait 540x960 (CanvasLayer hierarchy),
## safe-area Android, tipografi otomotif Russo One & Chakra Petch (SIL OFL 1.1)
## yang lucu, ekspresif, gratis komersial, dan tetap mudah terbaca di layar ponsel.

signal start_shift_requested()
signal pause_requested()
signal resume_requested()
signal turbo_requested()
signal revive_accepted()
signal revive_declined()
signal overtime_accepted()
signal overtime_declined()
signal continue_to_shop_requested()
signal next_day_requested()
signal return_to_menu_requested()
signal shop_visibility_changed(is_open: bool)
signal debug_spawn_requested(vehicle_id: String, start_stage: int)
signal debug_infinite_time_changed(enabled: bool)
signal debug_reset_normal_requested()


class RollingDoorBackdrop:
	extends Control

	var hood_h: float = 48.0
	var bar_h: float = 26.0
	var show_lock: bool = true
	var accent_stripe: Color = Color(0.0, 0.0, 0.0, 0.0)

	var _sb_shadow: StyleBoxFlat = null
	var _sb_hood: StyleBoxFlat = null
	var _sb_rail: StyleBoxFlat = null
	var _sb_bar: StyleBoxFlat = null
	var _sb_handle: StyleBoxFlat = null
	var _sb_lock: StyleBoxFlat = null

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_sb_shadow = StyleBoxFlat.new()
		_sb_shadow.bg_color = Color(0.11, 0.14, 0.17, 0.28)
		_sb_shadow.corner_radius_top_left = 4
		_sb_shadow.corner_radius_top_right = 4
		_sb_shadow.corner_radius_bottom_left = 3
		_sb_shadow.corner_radius_bottom_right = 3

		_sb_hood = StyleBoxFlat.new()
		_sb_hood.bg_color = Color("52626C")
		_sb_hood.border_color = Color("344047")
		_sb_hood.set_border_width_all(2)
		_sb_hood.border_width_bottom = 5
		_sb_hood.corner_radius_top_left = 3
		_sb_hood.corner_radius_top_right = 3
		_sb_hood.corner_radius_bottom_left = 2
		_sb_hood.corner_radius_bottom_right = 2

		_sb_rail = StyleBoxFlat.new()
		_sb_rail.bg_color = Color("4A5861")
		_sb_rail.border_color = Color("344047")
		_sb_rail.set_border_width_all(2)

		_sb_bar = StyleBoxFlat.new()
		_sb_bar.bg_color = Color("48565F")
		_sb_bar.border_color = Color("344047")
		_sb_bar.set_border_width_all(2)
		_sb_bar.border_width_bottom = 4
		_sb_bar.corner_radius_bottom_left = 3
		_sb_bar.corner_radius_bottom_right = 3

		_sb_handle = StyleBoxFlat.new()
		_sb_handle.bg_color = Color("2D373D")
		_sb_handle.border_color = Color("8698A2")
		_sb_handle.set_border_width_all(1)
		_sb_handle.set_corner_radius_all(2)

		_sb_lock = StyleBoxFlat.new()
		_sb_lock.bg_color = Palette.ACCENT_GOLD
		_sb_lock.border_color = Color("6E4B18")
		_sb_lock.set_border_width_all(2)
		_sb_lock.set_corner_radius_all(2)

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 40.0 or h < 80.0:
			return

		var eff_hood: float = minf(hood_h, h * 0.36)
		var eff_bar: float = minf(bar_h, h * 0.22)
		var rail_w: float = 11.0
		var body_x: float = rail_w
		var body_w: float = w - rail_w * 2.0
		var body_top: float = eff_hood - 3.0
		var body_bot: float = h - eff_bar + 2.0

		# 1. Bayangan lembut di belakang rangka rolling door
		draw_style_box(_sb_shadow, Rect2(Vector2(2.0, 6.0), Vector2(w, h - 2.0)))

		# 2. Latar dasar & bilah besi bergelombang horizontal (slats rolling door)
		draw_rect(Rect2(body_x, body_top, body_w, maxf(1.0, body_bot - body_top)), Color("C8D5DA"))
		var slat_h: float = 18.0
		var y_cur: float = body_top
		var slat_idx: int = 0
		while y_cur < body_bot:
			var seg_h: float = minf(slat_h, body_bot - y_cur)
			var face_col: Color = Color("D8E3E7") if (slat_idx % 2 == 0) else Color("CCD9DE")
			draw_rect(Rect2(body_x, y_cur, body_w, seg_h), face_col)
			if seg_h >= 5.0:
				draw_rect(Rect2(body_x, y_cur, body_w, 3.0), Color("EDF3F5"))
			if seg_h >= 12.0:
				draw_rect(Rect2(body_x, y_cur + seg_h - 4.0, body_w, 4.0), Color("9BAEB7"))
				draw_rect(Rect2(body_x, y_cur + seg_h - 1.5, body_w, 1.5), Color("758891"))
			y_cur += slat_h
			slat_idx += 1

		# Bayangan alur vertikal halus di tepi kiri-kanan bilah (masuk ke dalam rel)
		draw_rect(Rect2(body_x, body_top, 5.0, maxf(1.0, body_bot - body_top)), Color(0.18, 0.23, 0.27, 0.22))
		draw_rect(Rect2(body_x + body_w - 5.0, body_top, 5.0, maxf(1.0, body_bot - body_top)), Color(0.18, 0.23, 0.27, 0.22))
		draw_rect(Rect2(body_x, body_top, body_w, 6.0), Color(0.16, 0.21, 0.25, 0.22))

		# 3. Rel pemandu besi vertikal di sisi kiri & kanan
		draw_style_box(_sb_rail, Rect2(2.0, body_top - 2.0, rail_w, maxf(1.0, body_bot - body_top + 4.0)))
		draw_style_box(_sb_rail, Rect2(w - rail_w - 2.0, body_top - 2.0, rail_w, maxf(1.0, body_bot - body_top + 4.0)))

		# 4. Kotak gulungan atas (Rolling Door Hood) + paku keling sudut + garis aksen opsional
		draw_style_box(_sb_hood, Rect2(0.0, 0.0, w, eff_hood))
		if accent_stripe.a > 0.0:
			draw_rect(Rect2(6.0, eff_hood - 7.0, maxf(8.0, w - 12.0), 3.0), accent_stripe)
		for rx: float in [10.0, w - 10.0]:
			for ry: float in [10.0, maxf(10.0, eff_hood - 12.0)]:
				draw_circle(Vector2(rx, ry), 2.6, Color("8EA1AB"))

		# 5. Palang kunci bawah + 2 gagang tarik + gembok emas mungil di tengah
		draw_style_box(_sb_bar, Rect2(2.0, h - eff_bar, w - 4.0, eff_bar))
		draw_rect(Rect2(6.0, h - eff_bar + 2.0, w - 12.0, 2.0), Color("788B95"))
		var handle_w: float = clampf(w * 0.135, 22.0, 54.0)
		var handle_h: float = clampf(eff_bar * 0.40, 6.0, 10.0)
		var handle_pad: float = clampf(w * 0.085, 18.0, 44.0)
		var handle_y: float = h - eff_bar * 0.5 - handle_h * 0.5 - 1.0
		if w >= handle_pad * 2.0 + handle_w * 2.0 + 36.0:
			draw_style_box(_sb_handle, Rect2(handle_pad, handle_y, handle_w, handle_h))
			draw_style_box(_sb_handle, Rect2(w - handle_pad - handle_w, handle_y, handle_w, handle_h))

		# Gembok kuningan mungil di tengah palang bawah
		if show_lock and eff_bar >= 16.0:
			var cx: float = w * 0.5
			var is_small: bool = eff_bar < 24.0
			var lock_w: float = 12.0 if is_small else 16.0
			var lock_h: float = 10.0 if is_small else 13.0
			var shackle_r: float = 4.2 if is_small else 5.5
			var lock_y: float = h - eff_bar * 0.5 - (3.5 if is_small else 5.0)
			draw_arc(Vector2(cx, lock_y + 1.0), shackle_r, PI, TAU, 10, Color("E5DEC9"), 2.0 if is_small else 2.4, true)
			draw_style_box(_sb_lock, Rect2(cx - lock_w * 0.5, lock_y + 1.0, lock_w, lock_h))
			draw_rect(Rect2(cx - 1.5, lock_y + (4.0 if is_small else 5.0), 3.0, 4.0 if is_small else 5.0), Color("4A3012"))


class LicensePlateBackdrop:
	extends Control

	var plate_bg: Color = Color("F6F8FA")
	var border_col: Color = Color("1D2126")
	var rim_col: Color = Color("CFD5DD")
	var bolt_col: Color = Color("6C7580")

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = false

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w <= 8.0 or h <= 8.0:
			return
		# Bayangan tipis di bawah plat logam
		var sh_sb := StyleBoxFlat.new()
		sh_sb.bg_color = Color(0.08, 0.10, 0.12, 0.28)
		sh_sb.set_corner_radius_all(5)
		draw_style_box(sh_sb, Rect2(0.0, 2.5, w, h - 1.5))

		# Badan utama plat nomor TNKB (sudut agak mengotak, radius 4 px)
		var body_sb := StyleBoxFlat.new()
		body_sb.bg_color = plate_bg
		body_sb.border_color = rim_col
		body_sb.set_border_width_all(2)
		body_sb.set_corner_radius_all(4)
		draw_style_box(body_sb, Rect2(0.0, 0.0, w, h - 1.5))

		# Garis embos dalam khas plat nomor kendaraan Indonesia
		var inner_sb := StyleBoxFlat.new()
		inner_sb.bg_color = Color(0.0, 0.0, 0.0, 0.0)
		inner_sb.border_color = border_col
		inner_sb.set_border_width_all(2)
		inner_sb.set_corner_radius_all(3)
		draw_style_box(inner_sb, Rect2(3.0, 3.0, w - 6.0, h - 7.5))

		# 2 titik baut dudukan plat di sisi kiri & kanan atas-tengah
		draw_circle(Vector2(8.0, 8.0), 1.9, bolt_col)
		draw_circle(Vector2(w - 8.0, 8.0), 1.9, bolt_col)


class TireTreadBackdrop:
	extends Control

	static var _seed_counter: int = 1

	var accent_col: Color = Palette.UI_AMBER
	var is_pressed: bool = false
	var is_hovered: bool = false
	var is_disabled: bool = false
	var is_compact: bool = false

	var _worn_seed: int = 1
	var _cached_w: float = -1.0
	var _cached_h: float = -1.0
	var _cached_compact: bool = false
	var _outer_pts: PackedVector2Array = PackedVector2Array()
	var _inner_pts: PackedVector2Array = PackedVector2Array()
	var _top_profile: PackedVector2Array = PackedVector2Array()
	var _bot_profile: PackedVector2Array = PackedVector2Array()
	var _scuff_segs: Array[PackedVector2Array] = []

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		clip_contents = false
		_worn_seed = _seed_counter
		_seed_counter += 1

	static func _hash01(seed_val: int, idx: int) -> float:
		var n: int = (seed_val * 374761393 + idx * 668265263) ^ ((seed_val + idx) * 1274126177)
		n = (n ^ (n >> 13)) * 1274126177
		n = n ^ (n >> 16)
		return float(n & 0x7FFF) / 32767.0

	func _rebuild_worn_shape(w: float, body_h: float) -> void:
		_cached_w = w
		_cached_h = body_h
		_cached_compact = is_compact
		_outer_pts.clear()
		_inner_pts.clear()
		_top_profile.clear()
		_bot_profile.clear()
		_scuff_segs.clear()

		var s: int = _worn_seed
		var max_wear: float = 2.0 if is_compact else 3.2
		var chip_min: float = 2.0 if is_compact else 3.2
		var chip_max: float = 3.4 if is_compact else 5.8
		var seg_step: float = 16.0 if is_compact else 22.0
		var v_step: float = 11.0 if is_compact else 13.0

		# Sudut miring tak rata seperti pinggiran ban terkikis aspal
		var c_tl_x: float = lerpf(3.0 if is_compact else 4.0, 5.5 if is_compact else 9.0, _hash01(s, 1))
		var c_tl_y: float = lerpf(2.5 if is_compact else 3.5, 5.0 if is_compact else 8.0, _hash01(s, 2))
		var c_tr_x: float = lerpf(3.0 if is_compact else 4.0, 5.5 if is_compact else 9.0, _hash01(s, 3))
		var c_tr_y: float = lerpf(2.5 if is_compact else 3.5, 5.0 if is_compact else 8.0, _hash01(s, 4))
		var c_br_x: float = lerpf(3.0 if is_compact else 4.0, 5.5 if is_compact else 9.0, _hash01(s, 5))
		var c_br_y: float = lerpf(2.5 if is_compact else 3.5, 5.0 if is_compact else 8.0, _hash01(s, 6))
		var c_bl_x: float = lerpf(3.0 if is_compact else 4.0, 5.5 if is_compact else 9.0, _hash01(s, 7))
		var c_bl_y: float = lerpf(2.5 if is_compact else 3.5, 5.0 if is_compact else 8.0, _hash01(s, 8))

		var pts := PackedVector2Array()
		var idx_seq: int = 10

		# Tepi atas (kiri -> kanan)
		pts.append(Vector2(c_tl_x, lerpf(0.0, 1.4, _hash01(s, idx_seq))))
		_top_profile.append(pts[pts.size() - 1])
		idx_seq += 1
		var x_cur: float = c_tl_x + seg_step * lerpf(0.55, 1.0, _hash01(s, idx_seq))
		idx_seq += 1
		var last_was_chip: bool = false
		while x_cur < w - c_tr_x - 8.0:
			var roll: float = _hash01(s, idx_seq)
			idx_seq += 1
			if (not last_was_chip) and roll > 0.60:
				# Takikan kecil terkikis (trapesium tak simetris)
				var ch_w: float = lerpf(5.0 if is_compact else 7.0, 9.0 if is_compact else 15.0, _hash01(s, idx_seq))
				var ch_d: float = lerpf(chip_min, chip_max, _hash01(s, idx_seq + 1))
				var slope_in: float = lerpf(1.8, 3.8, _hash01(s, idx_seq + 2))
				idx_seq += 3
				if x_cur + ch_w < w - c_tr_x - 4.0:
					var p0 := Vector2(x_cur, lerpf(0.0, 1.2, _hash01(s, idx_seq)))
					var p1 := Vector2(x_cur + slope_in, ch_d)
					var p2 := Vector2(x_cur + ch_w - slope_in * 0.7, ch_d * lerpf(0.82, 1.0, _hash01(s, idx_seq + 1)))
					var p3 := Vector2(x_cur + ch_w, lerpf(0.0, 1.4, _hash01(s, idx_seq + 2)))
					idx_seq += 3
					for cp: Vector2 in [p0, p1, p2, p3]:
						pts.append(cp)
						_top_profile.append(cp)
					_scuff_segs.append(PackedVector2Array([p1 + Vector2(-1.0, 1.6), p2 + Vector2(1.0, 1.4)]))
					x_cur += ch_w + seg_step * lerpf(0.65, 1.2, _hash01(s, idx_seq))
					idx_seq += 1
					last_was_chip = true
					continue
			var wy: float = lerpf(0.0, max_wear * 0.65, _hash01(s, idx_seq))
			idx_seq += 1
			var wp := Vector2(x_cur, wy)
			pts.append(wp)
			_top_profile.append(wp)
			x_cur += seg_step * lerpf(0.6, 1.15, _hash01(s, idx_seq))
			idx_seq += 1
			last_was_chip = false
		var top_end := Vector2(w - c_tr_x, lerpf(0.0, 1.4, _hash01(s, idx_seq)))
		pts.append(top_end)
		_top_profile.append(top_end)
		idx_seq += 1

		# Tepi kanan (atas -> bawah)
		pts.append(Vector2(w - lerpf(0.0, 1.2, _hash01(s, idx_seq)), c_tr_y))
		idx_seq += 1
		var y_cur: float = c_tr_y + v_step * lerpf(0.7, 1.1, _hash01(s, idx_seq))
		idx_seq += 1
		var r_nicked: bool = false
		while y_cur < body_h - c_br_y - 6.0:
			var roll_r: float = _hash01(s, idx_seq)
			idx_seq += 1
			if (not r_nicked) and body_h >= 38.0 and roll_r > 0.58:
				var nd: float = lerpf(2.2 if is_compact else 2.8, 3.6 if is_compact else 4.8, _hash01(s, idx_seq))
				var nw: float = lerpf(4.5, 8.0, _hash01(s, idx_seq + 1))
				idx_seq += 2
				if y_cur + nw < body_h - c_br_y - 3.0:
					pts.append(Vector2(w - lerpf(0.0, 0.8, _hash01(s, idx_seq)), y_cur))
					pts.append(Vector2(w - nd, y_cur + nw * 0.5))
					pts.append(Vector2(w - lerpf(0.0, 0.9, _hash01(s, idx_seq + 1)), y_cur + nw))
					idx_seq += 2
					r_nicked = true
					y_cur += nw + v_step
					continue
			pts.append(Vector2(w - lerpf(0.0, max_wear * 0.55, _hash01(s, idx_seq)), y_cur))
			idx_seq += 1
			y_cur += v_step * lerpf(0.75, 1.2, _hash01(s, idx_seq))
			idx_seq += 1
		pts.append(Vector2(w - lerpf(0.0, 1.2, _hash01(s, idx_seq)), body_h - c_br_y))
		idx_seq += 1

		# Tepi bawah (kanan -> kiri)
		var bot_r := Vector2(w - c_br_x, body_h - lerpf(0.0, 1.4, _hash01(s, idx_seq)))
		pts.append(bot_r)
		_bot_profile.append(bot_r)
		idx_seq += 1
		var bx_cur: float = w - c_br_x - seg_step * lerpf(0.55, 1.0, _hash01(s, idx_seq))
		idx_seq += 1
		last_was_chip = false
		while bx_cur > c_bl_x + 8.0:
			var roll_b: float = _hash01(s, idx_seq)
			idx_seq += 1
			if (not last_was_chip) and roll_b > 0.56:
				var ch_w: float = lerpf(5.0 if is_compact else 7.0, 9.0 if is_compact else 15.0, _hash01(s, idx_seq))
				var ch_d: float = lerpf(chip_min, chip_max, _hash01(s, idx_seq + 1))
				var slope_in: float = lerpf(1.8, 3.8, _hash01(s, idx_seq + 2))
				idx_seq += 3
				if bx_cur - ch_w > c_bl_x + 4.0:
					var bp0 := Vector2(bx_cur, body_h - lerpf(0.0, 1.2, _hash01(s, idx_seq)))
					var bp1 := Vector2(bx_cur - slope_in, body_h - ch_d)
					var bp2 := Vector2(bx_cur - ch_w + slope_in * 0.7, body_h - ch_d * lerpf(0.82, 1.0, _hash01(s, idx_seq + 1)))
					var bp3 := Vector2(bx_cur - ch_w, body_h - lerpf(0.0, 1.4, _hash01(s, idx_seq + 2)))
					idx_seq += 3
					for bp: Vector2 in [bp0, bp1, bp2, bp3]:
						pts.append(bp)
						_bot_profile.append(bp)
					_scuff_segs.append(PackedVector2Array([bp1 + Vector2(1.0, -1.6), bp2 + Vector2(-1.0, -1.4)]))
					bx_cur -= ch_w + seg_step * lerpf(0.65, 1.2, _hash01(s, idx_seq))
					idx_seq += 1
					last_was_chip = true
					continue
			var by: float = body_h - lerpf(0.0, max_wear * 0.65, _hash01(s, idx_seq))
			idx_seq += 1
			var bwp := Vector2(bx_cur, by)
			pts.append(bwp)
			_bot_profile.append(bwp)
			bx_cur -= seg_step * lerpf(0.6, 1.15, _hash01(s, idx_seq))
			idx_seq += 1
			last_was_chip = false
		var bot_l := Vector2(c_bl_x, body_h - lerpf(0.0, 1.4, _hash01(s, idx_seq)))
		pts.append(bot_l)
		_bot_profile.append(bot_l)
		idx_seq += 1
		_bot_profile.reverse()

		# Tepi kiri (bawah -> atas)
		pts.append(Vector2(lerpf(0.0, 1.2, _hash01(s, idx_seq)), body_h - c_bl_y))
		idx_seq += 1
		var ly_cur: float = body_h - c_bl_y - v_step * lerpf(0.7, 1.1, _hash01(s, idx_seq))
		idx_seq += 1
		var l_nicked: bool = false
		while ly_cur > c_tl_y + 6.0:
			var roll_l: float = _hash01(s, idx_seq)
			idx_seq += 1
			if (not l_nicked) and body_h >= 38.0 and roll_l > 0.56:
				var nd: float = lerpf(2.2 if is_compact else 2.8, 3.6 if is_compact else 4.8, _hash01(s, idx_seq))
				var nw: float = lerpf(4.5, 8.0, _hash01(s, idx_seq + 1))
				idx_seq += 2
				if ly_cur - nw > c_tl_y + 3.0:
					pts.append(Vector2(lerpf(0.0, 0.8, _hash01(s, idx_seq)), ly_cur))
					pts.append(Vector2(nd, ly_cur - nw * 0.5))
					pts.append(Vector2(lerpf(0.0, 0.9, _hash01(s, idx_seq + 1)), ly_cur - nw))
					idx_seq += 2
					l_nicked = true
					ly_cur -= nw + v_step
					continue
			pts.append(Vector2(lerpf(0.0, max_wear * 0.55, _hash01(s, idx_seq)), ly_cur))
			idx_seq += 1
			ly_cur -= v_step * lerpf(0.75, 1.2, _hash01(s, idx_seq))
			idx_seq += 1
		pts.append(Vector2(lerpf(0.0, 1.2, _hash01(s, idx_seq)), c_tl_y))
		_outer_pts = pts

		# Poligon dalam (sedikit menyusut dari luar agar bingkai karet gelap selalu memeluk takikan)
		var cx: float = w * 0.5
		var cy: float = body_h * 0.5
		var rim_in: float = 1.8 if is_compact else 2.5
		_inner_pts = PackedVector2Array()
		for p: Vector2 in _outer_pts:
			var dx: float = p.x - cx
			var dy: float = p.y - cy
			var sx_in: float = rim_in if dx > 0.0 else -rim_in
			var sy_in: float = rim_in if dy > 0.0 else -rim_in
			var ix: float = clampf(p.x - sx_in, 2.0, maxf(2.0, w - 2.0))
			var iy: float = clampf(p.y - sy_in, 2.0, maxf(2.0, body_h - 2.0))
			_inner_pts.append(Vector2(ix, iy))

	static func _sample_profile_y(profile: PackedVector2Array, x: float, fallback: float) -> float:
		var count: int = profile.size()
		if count < 2:
			return fallback
		if x <= profile[0].x:
			return profile[0].y
		if x >= profile[count - 1].x:
			return profile[count - 1].y
		for i: int in count - 1:
			var a: Vector2 = profile[i]
			var b: Vector2 = profile[i + 1]
			if x >= a.x and x <= b.x:
				var span: float = b.x - a.x
				if span <= 0.001:
					return maxf(a.y, b.y)
				return lerpf(a.y, b.y, (x - a.x) / span)
		return fallback

	static func _shift_poly(pts: PackedVector2Array, offset: Vector2) -> PackedVector2Array:
		var out := PackedVector2Array()
		out.resize(pts.size())
		for i: int in pts.size():
			out[i] = pts[i] + offset
		return out

	func _draw() -> void:
		var w: float = size.x
		var h: float = size.y
		if w < 24.0 or h < 20.0:
			return

		var press_y: float = (1.5 if is_compact else 2.0) if (is_pressed and not is_disabled) else 0.0
		var body_h: float = h - (2.0 if is_compact else 3.0)
		if (not is_equal_approx(_cached_w, w)) or (not is_equal_approx(_cached_h, body_h)) or _cached_compact != is_compact or _outer_pts.is_empty():
			_rebuild_worn_shape(w, body_h)

		var outer_draw: PackedVector2Array = _shift_poly(_outer_pts, Vector2(0.0, press_y))
		var inner_draw: PackedVector2Array = _shift_poly(_inner_pts, Vector2(0.0, press_y))

		var col_base: Color = Color("54585E") if is_disabled else Color("202226")
		var col_rim: Color = Color("3E4247") if is_disabled else Color("141618")
		var col_shadow: Color = Color(0.08, 0.10, 0.12, 0.30)

		# Bayangan mengikuti siluet pinggiran ban yang terkikis
		if not is_pressed and not is_disabled:
			draw_colored_polygon(_shift_poly(_outer_pts, Vector2(1.0, 2.8 if is_compact else 4.0)), col_shadow)

		# Dasar karet gelap penuh & bagian dalam tapak ban
		draw_colored_polygon(outer_draw, col_base)

		var lift: float = (0.06 if is_hovered else (-0.05 if is_pressed else 0.0)) if not is_disabled else 0.0
		var base_hi: Color = Color("6B7077") if is_disabled else Color("50545A")
		var base_mid: Color = Color("60656B") if is_disabled else Color("45494F")
		var base_lo: Color = Color("575C62") if is_disabled else Color("3C4046")
		var col_blk_hi: Color = base_hi.lightened(maxf(0.0, lift)).darkened(maxf(0.0, -lift))
		var col_blk_mid: Color = base_mid.lightened(maxf(0.0, lift)).darkened(maxf(0.0, -lift))
		var col_blk_lo: Color = base_lo.lightened(maxf(0.0, lift)).darkened(maxf(0.0, -lift))
		var col_groove: Color = Color("43474C") if is_disabled else Color("17191C")
		var col_sipe: Color = Color("4D5157") if is_disabled else Color("272A2F")

		# Isi seluruh bidang dalam yang mengikuti takikan terkikis
		draw_colored_polygon(inner_draw, col_blk_mid)

		var rim_pad: float = 2.0 if is_compact else 2.6
		var ix0: float = 3.5 if is_compact else 5.5
		var ix1: float = w - (3.5 if is_compact else 5.5)
		var iy0: float = press_y + rim_pad
		var ih: float = maxf(8.0, body_h - rim_pad * 2.0)
		var sh_h: float = maxf(5.0, roundf(ih * (0.20 if is_compact else 0.23)))
		var gr_h: float = 2.0 if is_compact else 3.0
		var c_y0: float = iy0 + sh_h + gr_h
		var c_y1: float = iy0 + ih - sh_h - gr_h
		var c_h: float = maxf(6.0, c_y1 - c_y0)

		# Alur horizontal utama
		draw_rect(Rect2(ix0 + 1.0, iy0 + sh_h, maxf(2.0, (ix1 - ix0) - 2.0), gr_h), col_groove)
		draw_rect(Rect2(ix0 + 1.0, c_y1, maxf(2.0, (ix1 - ix0) - 2.0), gr_h), col_groove)
		if c_h >= 12.0:
			draw_rect(Rect2(ix0 + 1.0, c_y0 + c_h * 0.5 - 1.0, maxf(2.0, (ix1 - ix0) - 2.0), 2.0), col_groove)

		# Blok bahu & chevron mengikuti kontur atas/bawah terkikis agar tak keluar dari garis ban
		var step: float = 20.0 if (is_compact or w < 105.0) else 28.0
		var slant: float = 3.0 if is_compact else 4.0
		var sx: float = ix0 + 2.0
		while sx < ix1 - 4.0:
			var bx1: float = minf(sx + step - 3.0, ix1 - 2.0)
			if bx1 <= sx + 3.0:
				break
			var ty_l: float = maxf(iy0, press_y + _sample_profile_y(_top_profile, sx, 0.0) + rim_pad)
			var ty_r: float = maxf(iy0, press_y + _sample_profile_y(_top_profile, bx1, 0.0) + rim_pad)
			if ty_l < iy0 + sh_h - 1.0 and ty_r < iy0 + sh_h - 1.0:
				var top_poly := PackedVector2Array([
					Vector2(sx, ty_l), Vector2(bx1, ty_r),
					Vector2(bx1 - slant, iy0 + sh_h), Vector2(sx - slant, iy0 + sh_h),
				])
				draw_colored_polygon(top_poly, col_blk_hi)
				if not is_compact and (bx1 - sx) >= 14.0 and maxf(ty_l, ty_r) < iy0 + sh_h * 0.42:
					draw_line(Vector2(sx + 2.0, iy0 + sh_h * 0.54), Vector2(sx + 8.0, iy0 + sh_h * 0.36), col_sipe, 1.1)
					draw_line(Vector2(sx + 8.0, iy0 + sh_h * 0.36), Vector2(sx + 13.0, iy0 + sh_h * 0.64), col_sipe, 1.1)
				draw_line(Vector2(bx1, ty_r), Vector2(bx1 - slant, iy0 + sh_h), col_groove, 2.0 if is_compact else 2.5)

			var bot_y: float = c_y1 + gr_h
			var by_l: float = minf(iy0 + ih, press_y + _sample_profile_y(_bot_profile, sx, body_h) - rim_pad)
			var by_r: float = minf(iy0 + ih, press_y + _sample_profile_y(_bot_profile, bx1, body_h) - rim_pad)
			if by_l > bot_y + 1.0 and by_r > bot_y + 1.0:
				var bot_poly := PackedVector2Array([
					Vector2(sx - slant, bot_y), Vector2(bx1 - slant, bot_y),
					Vector2(bx1, by_r), Vector2(sx, by_l),
				])
				draw_colored_polygon(bot_poly, col_blk_lo)
				if not is_compact and (bx1 - sx) >= 14.0 and minf(by_l, by_r) > bot_y + sh_h * 0.58:
					draw_line(Vector2(sx + 1.0, bot_y + sh_h * 0.48), Vector2(sx + 7.0, bot_y + sh_h * 0.68), col_sipe, 1.1)
					draw_line(Vector2(sx + 7.0, bot_y + sh_h * 0.68), Vector2(sx + 12.0, bot_y + sh_h * 0.38), col_sipe, 1.1)
				draw_line(Vector2(bx1 - slant, bot_y), Vector2(bx1, by_r), col_groove, 2.0 if is_compact else 2.5)

			var mid_y: float = c_y0 + c_h * 0.5
			draw_line(Vector2(sx + 3.0, c_y0), Vector2(sx + 9.0, mid_y), col_groove, 1.8 if is_compact else 2.2)
			draw_line(Vector2(sx + 3.0, c_y1), Vector2(sx + 9.0, mid_y), col_groove, 1.8 if is_compact else 2.2)
			sx += step

		# Scrim gelap merata penuh di jalur teks tengah agar seluruh label tajam terbaca!
		draw_rect(Rect2(ix0 + 1.0, c_y0 - 2.0, maxf(2.0, (ix1 - ix0) - 2.0), c_h + 4.0), Color(0.08, 0.09, 0.11, 0.34 if is_disabled else 0.44))

		# Strip aksen samping sedikit menjorok ke dalam agar aman di balik takikan pinggir ban
		var acc_w: float = 3.0 if (is_compact or w < 85.0) else 5.0
		var acc_in: float = 4.5 if is_compact else 6.0
		var acc_pad: float = 5.5 if is_compact else 7.5
		var acc_h: float = maxf(6.0, body_h - acc_pad * 2.0)
		var eff_acc: Color = accent_col.lerp(Color("6B7076"), 0.72) if is_disabled else accent_col
		draw_rect(Rect2(acc_in, press_y + acc_pad, acc_w, acc_h), eff_acc)
		draw_rect(Rect2(w - acc_in - acc_w, press_y + acc_pad, acc_w, acc_h), eff_acc)

		# Bekas gesekan lembut tepat di sekitar bagian yang terkikis
		var scuff_col: Color = Color(0.95, 0.97, 1.0, 0.10 if is_disabled else 0.16)
		for seg: PackedVector2Array in _scuff_segs:
			if seg.size() >= 2:
				draw_line(seg[0] + Vector2(0.0, press_y), seg[1] + Vector2(0.0, press_y), scuff_col, 1.2)

		# Bingkai luar terkikis (tertutup rapi) dengan ketebalan ekstra di bawah untuk kesan 3D ban
		var loop_pts: PackedVector2Array = outer_draw.duplicate()
		loop_pts.append(outer_draw[0])
		draw_polyline(loop_pts, col_rim, 1.8 if is_compact else 2.6, true)
		var rim_bot_pts := PackedVector2Array()
		for bp: Vector2 in _bot_profile:
			rim_bot_pts.append(bp + Vector2(0.0, press_y + 1.0))
		if rim_bot_pts.size() >= 2:
			draw_polyline(rim_bot_pts, col_rim, 2.0 if is_compact else 3.2, true)

const LAYER_HUD: int = 10
const LAYER_MENU: int = 15
const LAYER_MODAL: int = 20
const LAYER_SYSTEM: int = 30

const HEART_FULL: String = "♥"
const HEART_EMPTY: String = "♡"

var hud_layer: CanvasLayer = null
var menu_layer: CanvasLayer = null
var modal_layer: CanvasLayer = null
var system_layer: CanvasLayer = null

# Gameplay HUD references
var hud_root: Control = null
var safe_margin_top: MarginContainer = null
var stars_label: Label = null
var timer_label: Label = null
var money_label: Label = null
var day_hud_label: Label = null
var turbo_btn: Button = null
var pause_btn: Button = null
var stage_indicator_panels: Array[PanelContainer] = []
var stage_indicator_labels: Array[Label] = []
var _style_stage_active: StyleBoxFlat = null
var _style_stage_done: StyleBoxFlat = null
var _style_stage_idle: StyleBoxFlat = null

var stage_panel: PanelContainer = null
var stage_idle_label: Label = null
var workbench_frame: PanelContainer = null
var workbench_subviewport: SubViewport = null
var workbench_3d: Workbench3D = null
var special_workbench_3d: SpecialWorkbench3D = null
var stage_1: Stage1Bolts = null
var stage_2: Stage2Patch = null
var stage_3: Stage3Pump = null
var special_overlay: SpecialMinigameOverlay = null
var _special_minigame_active: bool = false

# Pooled HUD feedback (floating automotive comedy bubbles & floating texts)
var _patience_cards: Array[PatienceBubble] = []
var _floating_pool: Array[Label] = []
var _floating_cursor: int = 0

# Menu & Modal screens
var main_menu_panel: Control = null
var menu_day_label: Label = null
var menu_money_label: Label = null
var menu_status_label: Label = null
var menu_sultan_badge: Label = null
var menu_play_btn: Button = null
var menu_shop_btn: Button = null
var menu_settings_btn: Button = null
var menu_credits_btn: Button = null
var menu_lang_btn: Button = null
var credits_modal: Control = null
var credits_close_btn: Button = null

var recap_modal: Control = null
var recap_title_label: Label = null
var recap_earned_label: Label = null
var recap_served_label: Label = null
var recap_double_btn: Button = null
var recap_continue_btn: Button = null
var _recap_day_num: int = 1
var _recap_earned: int = 0
var _recap_served: int = 0
var _recap_bankrupt: bool = false
var _recap_doubled: bool = false

var shop_modal: Control = null
var shop_money_label: Label = null
var shop_tabs: TabContainer = null
var shop_close_btn: Button = null
var shop_next_day_btn: Button = null
var _shop_is_post_day: bool = false
var _upgrade_rows: Dictionary[String, Dictionary] = {}
var _cosmetic_rows: Dictionary[String, Dictionary] = {}
var _cosmetic_cat_buttons: Dictionary[String, Button] = {}
var _cosmetic_cat_containers: Dictionary[String, Control] = {}
var _cosmetic_sec_labels: Dictionary[String, Label] = {}
var _cosmetic_cat_built: Dictionary[String, bool] = {}
var _cosmetic_scroll: ScrollContainer = null
var _cosmetic_progress_label: Label = null
var _cosmetic_progress_bar: ProgressBar = null
var _active_cosmetic_cat: String = "tent"
var _iap_rows: Dictionary[String, Dictionary] = {}

var settings_modal: Control = null
var _lang_toggle: Button = null
var _music_toggle: Button = null
var _sfx_toggle: Button = null
var _vib_toggle: Button = null
var _motion_toggle: Button = null
var _quality_opt: OptionButton = null
var _loc_entries: Array[Dictionary] = []

var pause_modal: Control = null
var revive_modal: Control = null
var overtime_modal: Control = null
var confirm_exit_modal: Control = null
var loading_overlay: Control = null
var loading_label: Label = null
var ad_overlay: Control = null
var ad_overlay_label: Label = null
var error_screen: Control = null
var error_msg_label: Label = null

# Debug Mode Overlay (F1)
var debug_panel: PanelContainer = null
var _debug_inf_btn: Button = null
var _debug_status_lbl: Label = null
var _debug_infinite_active: bool = false
var _last_debug_vehicle_id: String = "V04"

var _modal_stack: Array[String] = []
var _last_safe_rect: Rect2i = Rect2i()
var _last_win_size: Vector2i = Vector2i()
var _last_timer_sec: int = -1
var _last_turbo_cd: int = -1
var _last_turbo_ready: bool = false
var _last_stage_idx: int = -1
var _shop_built: bool = false
var _shop_dirty: bool = true
var _style_cache: Dictionary[String, StyleBoxFlat] = {}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_layers()
	_build_hud()
	_build_menus()
	_build_modals()
	_build_system_overlays()
	_build_debug_panel()
	_connect_signals()
	_apply_safe_area_if_changed()
	_sync_initial_state()


func _input(event: InputEvent) -> void:
	if event is InputEventKey:
		var ke: InputEventKey = event as InputEventKey
		if ke.pressed and not ke.echo and ke.keycode == KEY_F1:
			toggle_debug_panel()
			if get_viewport() != null:
				get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_GO_BACK_REQUEST:
		handle_back_request()


func _build_layers() -> void:
	hud_layer = CanvasLayer.new()
	hud_layer.name = "HudLayer"
	hud_layer.layer = LAYER_HUD
	hud_layer.process_mode = Node.PROCESS_MODE_PAUSABLE
	add_child(hud_layer)

	menu_layer = CanvasLayer.new()
	menu_layer.name = "MenuLayer"
	menu_layer.layer = LAYER_MENU
	menu_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(menu_layer)

	modal_layer = CanvasLayer.new()
	modal_layer.name = "ModalLayer"
	modal_layer.layer = LAYER_MODAL
	modal_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(modal_layer)

	system_layer = CanvasLayer.new()
	system_layer.name = "SystemLayer"
	system_layer.layer = LAYER_SYSTEM
	system_layer.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(system_layer)


func _make_card_style(
	bg: Color,
	border: Color = Palette.UI_WALNUT_BORDER,
	radius: int = 4,
	border_w: int = 2,
	bottom_w: int = 5,
	margin: int = 12,
	shadow_sz: int = 8
) -> StyleBoxFlat:
	var key: String = "c_%s_%s_%d_%d_%d_%d_%d" % [bg.to_html(true), border.to_html(true), radius, border_w, bottom_w, margin, shadow_sz]
	if _style_cache.has(key):
		return _style_cache[key]
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.border_width_bottom = bottom_w if bottom_w >= 0 else border_w
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	if shadow_sz > 0:
		sb.shadow_color = Color(0.08, 0.10, 0.13, 0.16)
		sb.shadow_size = shadow_sz
		sb.shadow_offset = Vector2(0, 3)
	_style_cache[key] = sb
	return sb


func _make_inset_style(bg: Color = Palette.UI_CREAM_INSET, radius: int = 3, margin: int = 10, border_col: Color = Palette.UI_INSET_BORDER) -> StyleBoxFlat:
	var key: String = "i_%s_%s_%d_%d" % [bg.to_html(true), border_col.to_html(true), radius, margin]
	if _style_cache.has(key):
		return _style_cache[key]
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	_style_cache[key] = sb
	return sb


func _bind_loc(ctrl: Control, key: String) -> void:
	if ctrl == null:
		return
	_loc_entries.append({"node": ctrl, "key": key})
	if ctrl is Label:
		(ctrl as Label).text = Loc.t(key)
	elif ctrl is Button:
		(ctrl as Button).text = Loc.t(key)


func _on_lang_switch_pressed() -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	if GameManager != null:
		GameManager.set_language("en" if not Loc.is_en() else "id")
	else:
		Loc.set_lang("en" if not Loc.is_en() else "id")
		apply_language()


func _style_label(
	lbl: Label,
	font_sz: int,
	col: Color = Palette.UI_ESPRESSO,
	weight: String = "bold"
) -> void:
	match weight:
		"display":
			lbl.add_theme_font_override("font", Palette.font_display())
		"medium":
			lbl.add_theme_font_override("font", Palette.font_medium())
		_:
			lbl.add_theme_font_override("font", Palette.font_bold())
	lbl.add_theme_font_size_override("font_size", font_sz)
	lbl.add_theme_color_override("font_color", col)
	lbl.add_theme_constant_override("outline_size", 0)


func _tread_palette(bg: Color) -> Dictionary:
	if bg == Palette.UI_AMBER or bg == Palette.ACCENT_GOLD or bg == Palette.UI_HONEY_TINT:
		return {"accent": Palette.UI_AMBER, "text": Color("FFD25A"), "outline": Color("2A180B")}
	elif bg == Palette.UI_EMERALD or bg == Palette.MINT:
		return {"accent": Palette.UI_EMERALD, "text": Color("8BF0B5"), "outline": Color("142E20")}
	elif bg == Palette.UI_CORAL:
		return {"accent": Palette.UI_CORAL, "text": Color("FFA596"), "outline": Color("381611")}
	elif bg == Palette.TENT_BLUE:
		return {"accent": Color("65B0E0"), "text": Color("B5E6FF"), "outline": Color("122938")}
	return {"accent": Color("D8C5A8"), "text": Palette.FLOUR_WHITE, "outline": Color("201814")}


func _make_empty_pad_sb(pad_x: float, pad_y: float) -> StyleBoxEmpty:
	var sb := StyleBoxEmpty.new()
	sb.content_margin_left = pad_x
	sb.content_margin_right = pad_x
	sb.content_margin_top = pad_y
	sb.content_margin_bottom = pad_y + 2.0
	return sb


func _attach_tire_tread(btn: BaseButton, bg: Color, compact: bool = false, font_sz: int = 16, pad_x: float = 12.0, pad_y: float = 6.0) -> TireTreadBackdrop:
	var pal: Dictionary = _tread_palette(bg)
	var tread_bg := TireTreadBackdrop.new()
	tread_bg.name = "TireTreadBg"
	tread_bg.accent_col = pal["accent"] as Color
	tread_bg.is_compact = compact
	tread_bg.show_behind_parent = true
	tread_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.add_child(tread_bg)
	btn.set_meta("tread_bg", tread_bg)

	var text_col: Color = pal["text"] as Color
	var outline_col: Color = pal["outline"] as Color
	var outline_sz: int = 3 if compact else (5 if font_sz >= 20 else 4)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col.lightened(0.10))
	btn.add_theme_color_override("font_pressed_color", text_col.darkened(0.08))
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_disabled_color", Color("C5BDB4"))
	btn.add_theme_color_override("font_outline_color", outline_col)
	btn.add_theme_constant_override("outline_size", outline_sz)

	var sb_pad: StyleBoxEmpty = _make_empty_pad_sb(pad_x, pad_y)
	btn.add_theme_stylebox_override("normal", sb_pad)
	btn.add_theme_stylebox_override("hover", sb_pad)
	btn.add_theme_stylebox_override("focus", sb_pad)
	btn.add_theme_stylebox_override("pressed", sb_pad)
	btn.add_theme_stylebox_override("disabled", sb_pad)

	btn.mouse_entered.connect(func() -> void:
		tread_bg.is_hovered = true
		tread_bg.queue_redraw()
	)
	btn.mouse_exited.connect(func() -> void:
		tread_bg.is_hovered = false
		tread_bg.is_pressed = false
		tread_bg.queue_redraw()
	)
	btn.button_down.connect(func() -> void:
		tread_bg.is_pressed = true
		tread_bg.queue_redraw()
	)
	btn.button_up.connect(func() -> void:
		tread_bg.is_pressed = false
		tread_bg.queue_redraw()
	)
	return tread_bg


func _make_license_plate(content: Control, bg: Color, border: Color, rim: Color, bolt: Color, pad_x: float = 16.0, pad_y: float = 8.0) -> PanelContainer:
	var plate := PanelContainer.new()
	plate.add_theme_stylebox_override("panel", _make_empty_pad_sb(0.0, 0.0))
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var lp_bg := LicensePlateBackdrop.new()
	lp_bg.name = "LicensePlateBg"
	lp_bg.plate_bg = bg
	lp_bg.border_col = border
	lp_bg.rim_col = rim
	lp_bg.bolt_col = bolt
	lp_bg.show_behind_parent = true
	lp_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	plate.add_child(lp_bg)
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.add_theme_constant_override("margin_left", int(pad_x))
	pad.add_theme_constant_override("margin_right", int(pad_x))
	pad.add_theme_constant_override("margin_top", int(pad_y))
	pad.add_theme_constant_override("margin_bottom", int(pad_y) + 2)
	pad.add_child(content)
	plate.add_child(pad)
	return plate


func sync_tread_button_state(btn: BaseButton) -> void:
	if btn == null or not btn.has_meta("tread_bg"):
		return
	var tread_bg: TireTreadBackdrop = btn.get_meta("tread_bg") as TireTreadBackdrop
	if tread_bg != null and tread_bg.is_disabled != btn.disabled:
		tread_bg.is_disabled = btn.disabled
		tread_bg.queue_redraw()


func _make_button(
	label_text: String,
	bg: Color,
	_text_col: Color = Palette.UI_ESPRESSO,
	min_size: Vector2 = Vector2(48, 48),
	font_sz: int = 16
) -> Button:
	var btn := Button.new()
	btn.theme = Palette.ui_theme()
	btn.text = label_text
	btn.flat = true
	btn.custom_minimum_size = min_size
	btn.focus_mode = Control.FOCUS_ALL
	btn.add_theme_font_override("font", Palette.font_display())
	btn.add_theme_font_size_override("font_size", font_sz)

	var pad_x: float = 6.0 if (min_size.x > 0.0 and min_size.x <= 64.0) else 12.0
	_attach_tire_tread(btn, bg, false, font_sz, pad_x, 6.0)

	btn.button_down.connect(func() -> void:
		if GameManager != null and GameManager.is_reduced_motion():
			return
		btn.pivot_offset = btn.size * 0.5
		btn.scale = Vector2(0.96, 0.96)
	)
	btn.button_up.connect(func() -> void:
		if GameManager != null and GameManager.is_reduced_motion():
			btn.scale = Vector2.ONE
			return
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	return btn


func _make_tier_badge(top_tag: String, main_val: String, bg_col: Color, border_col: Color) -> Dictionary:
	var box := PanelContainer.new()
	box.custom_minimum_size = Vector2(54, 54)
	box.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var is_dark_stamp: bool = bg_col.get_luminance() < 0.35
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg_col
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(4)
	box.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", -2)
	box.add_child(vb)

	var cap := Label.new()
	cap.text = top_tag
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(cap, 11, Color("DEC3A4") if is_dark_stamp else Palette.UI_MUTED_INK, "bold")
	vb.add_child(cap)

	var val := Label.new()
	val.text = main_val
	val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(val, 22, Color("F8C668") if is_dark_stamp else Palette.UI_ESPRESSO, "display")
	vb.add_child(val)

	return {"box": box, "val_label": val, "top_label": cap}


func _make_swatch_badge(col_a: Color, col_b: Color, tag_text: String) -> Control:
	var frame := PanelContainer.new()
	frame.custom_minimum_size = Vector2(54, 54)
	frame.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color("F2F6F8")
	sb.border_color = Color("4E606B")
	sb.set_border_width_all(1)
	sb.border_width_bottom = 3
	sb.set_corner_radius_all(3)
	sb.set_content_margin_all(4)
	frame.add_theme_stylebox_override("panel", sb)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 2)
	frame.add_child(vb)

	var swatch_hb := HBoxContainer.new()
	swatch_hb.size_flags_vertical = Control.SIZE_EXPAND_FILL
	swatch_hb.add_theme_constant_override("separation", 2)
	vb.add_child(swatch_hb)

	for sw_col: Color in [col_a, col_b]:
		var sw := Panel.new()
		sw.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		sw.size_flags_vertical = Control.SIZE_EXPAND_FILL
		var sw_sb := StyleBoxFlat.new()
		sw_sb.bg_color = sw_col
		sw_sb.border_color = sw_col.darkened(0.22)
		sw_sb.set_border_width_all(1)
		sw_sb.set_corner_radius_all(2)
		sw.add_theme_stylebox_override("panel", sw_sb)
		swatch_hb.add_child(sw)

	var cap := Label.new()
	cap.text = tag_text
	cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(cap, 10, Palette.UI_MUTED_INK, "display")
	vb.add_child(cap)
	frame.set_meta("tag_label", cap)
	return frame


func _on_cosmetic_category_selected(cat: String) -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	_active_cosmetic_cat = cat
	_ensure_cosmetic_cat_built(cat)
	_update_cosmetic_category_tabs()
	_refresh_shop_ui()
	if _cosmetic_scroll != null:
		_cosmetic_scroll.scroll_vertical = 0


func _update_cosmetic_category_tabs() -> void:
	for cat: String in _cosmetic_cat_containers.keys():
		(_cosmetic_cat_containers[cat] as Control).visible = (cat == _active_cosmetic_cat)
	for cat: String in _cosmetic_cat_buttons.keys():
		var btn: Button = _cosmetic_cat_buttons[cat] as Button
		var active: bool = (cat == _active_cosmetic_cat)
		_apply_button_palette(
			btn,
			Palette.UI_AMBER if active else Palette.UI_SAND_BTN,
			Palette.UI_AMBER_DARK if active else Palette.UI_SAND_LIP,
			Color("FFD25A") if active else Color("C8BEB2")
		)


func _make_divider() -> ColorRect:
	var div := ColorRect.new()
	div.color = Color(0.24, 0.32, 0.38, 0.30)
	div.custom_minimum_size = Vector2(0, 2)
	return div


func _make_door_plate_style(
	bg: Color = Color(0.95, 0.97, 0.98, 0.90),
	border_col: Color = Color("627682"),
	radius: int = 3,
	margin: int = 10,
	bottom_w: int = 2
) -> StyleBoxFlat:
	var key: String = "dp_%s_%s_%d_%d_%d" % [bg.to_html(true), border_col.to_html(true), radius, margin, bottom_w]
	if _style_cache.has(key):
		return _style_cache[key]
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border_col
	sb.set_border_width_all(1)
	sb.border_width_bottom = bottom_w
	sb.set_corner_radius_all(radius)
	sb.set_content_margin_all(margin)
	_style_cache[key] = sb
	return sb


func _style_slat_label(
	lbl: Label,
	font_sz: int,
	text_col: Color = Color("26343D"),
	outline_col: Color = Color("F6FAFC"),
	outline_sz: int = 4,
	weight: String = "bold"
) -> void:
	_style_label(lbl, font_sz, text_col, weight)
	lbl.add_theme_color_override("font_outline_color", outline_col)
	lbl.add_theme_constant_override("outline_size", outline_sz)


func _style_hood_title(
	lbl: Label,
	font_sz: int,
	text_col: Color = Color("FFD25A"),
	align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_CENTER
) -> void:
	lbl.horizontal_alignment = align
	_style_label(lbl, font_sz, text_col, "display")
	lbl.add_theme_color_override("font_outline_color", Color("202B31"))
	lbl.add_theme_constant_override("outline_size", 4)


func _make_rolling_door_modal(
	parent: Node,
	node_name: String,
	anchor_l: float,
	anchor_t: float,
	anchor_r: float,
	anchor_b: float,
	title_text: String = "",
	title_col: Color = Color("FFD25A"),
	title_sz: int = 21,
	hood_h: float = 54.0,
	bar_h: float = 26.0,
	body_pad_x: int = 24,
	body_pad_top: int = 62,
	body_pad_bottom: int = 34,
	body_sep: int = 10,
	accent_stripe: Color = Color(0.0, 0.0, 0.0, 0.0)
) -> Dictionary:
	var root: Control = _make_blocking_backdrop(parent, node_name)
	var frame := Control.new()
	frame.name = node_name + "_RollingDoor"
	frame.anchor_left = anchor_l
	frame.anchor_top = anchor_t
	frame.anchor_right = anchor_r
	frame.anchor_bottom = anchor_b
	root.add_child(frame)

	var door_bg := RollingDoorBackdrop.new()
	door_bg.name = "RollingDoorBackdrop"
	door_bg.hood_h = hood_h
	door_bg.bar_h = bar_h
	door_bg.accent_stripe = accent_stripe
	door_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.add_child(door_bg)

	var hood_margin := MarginContainer.new()
	hood_margin.anchor_left = 0.0
	hood_margin.anchor_top = 0.0
	hood_margin.anchor_right = 1.0
	hood_margin.anchor_bottom = 0.0
	hood_margin.offset_top = 2.0
	hood_margin.offset_bottom = hood_h - (6.0 if accent_stripe.a > 0.0 else 4.0)
	hood_margin.add_theme_constant_override("margin_left", 22)
	hood_margin.add_theme_constant_override("margin_right", 22)
	hood_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(hood_margin)

	var title_lbl: Label = null
	if not title_text.is_empty():
		title_lbl = Label.new()
		title_lbl.text = title_text
		title_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		title_lbl.size_flags_vertical = Control.SIZE_EXPAND_FILL
		_style_hood_title(title_lbl, title_sz, title_col, HORIZONTAL_ALIGNMENT_CENTER)
		hood_margin.add_child(title_lbl)

	var body_margin := MarginContainer.new()
	body_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body_margin.add_theme_constant_override("margin_left", body_pad_x)
	body_margin.add_theme_constant_override("margin_right", body_pad_x)
	body_margin.add_theme_constant_override("margin_top", body_pad_top)
	body_margin.add_theme_constant_override("margin_bottom", body_pad_bottom)
	body_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(body_margin)

	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", body_sep)
	vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_margin.add_child(vb)

	return {
		"root": root,
		"frame": frame,
		"hood": hood_margin,
		"title": title_lbl,
		"body": vb,
		"backdrop": door_bg,
	}


func _build_hud() -> void:
	hud_root = Control.new()
	hud_root.name = "HudRoot"
	hud_root.theme = Palette.ui_theme()
	hud_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.visible = false
	hud_layer.add_child(hud_root)

	# Pooled 3D-projected automotive comedy patience bubbles
	var bar_holder := Control.new()
	bar_holder.name = "PatienceBarHolder"
	bar_holder.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	bar_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(bar_holder)

	for i: int in 3:
		var p_card := PatienceBubble.new()
		p_card.name = "PatienceCard_%d" % i
		p_card.visible = false
		bar_holder.add_child(p_card)
		_patience_cards.append(p_card)

	# Pooled floating text labels
	for f_i: int in 10:
		var fl := Label.new()
		fl.name = "FloatText_%d" % f_i
		fl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_label(fl, 21, Palette.UI_ESPRESSO, "display")
		fl.add_theme_color_override("font_outline_color", Palette.UI_ESPRESSO)
		fl.add_theme_constant_override("outline_size", 5)
		fl.size = Vector2(260.0, 36.0)
		fl.mouse_filter = Control.MOUSE_FILTER_IGNORE
		fl.visible = false
		hud_root.add_child(fl)
		_floating_pool.append(fl)

	# Safe-Area Top Margin Container untuk HUD Atas
	safe_margin_top = MarginContainer.new()
	safe_margin_top.name = "SafeTopMargin"
	safe_margin_top.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	safe_margin_top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hud_root.add_child(safe_margin_top)

	var top_vbox := VBoxContainer.new()
	top_vbox.add_theme_constant_override("separation", 6)
	top_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	safe_margin_top.add_child(top_vbox)

	# Baris HUD atas bergaya plat nomor kendaraan Indonesia (TNKB Putih, Kuning, & Hitam)
	var top_row := Control.new()
	top_row.name = "TopHudRow"
	top_row.custom_minimum_size = Vector2(0, 62)
	top_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_child(top_row)

	# Kolom 1: Reputasi (Kiri — Plat Putih TNKB modern; hati di atas, label di bawah)
	var rep_vb := VBoxContainer.new()
	rep_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	rep_vb.add_theme_constant_override("separation", -3)
	rep_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE

	stars_label = Label.new()
	stars_label.name = "StarsLabel"
	stars_label.text = "♥ ♥ ♥"
	stars_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(stars_label, 24, Color("DF473A"), "display")
	rep_vb.add_child(stars_label)

	var rep_cap := Label.new()
	_bind_loc(rep_cap, "hud_reputation")
	rep_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style_label(rep_cap, 11, Color("1D2126"), "bold")
	rep_vb.add_child(rep_cap)

	var rep_plate := _make_license_plate(rep_vb, Color("F6F8FA"), Color("1D2126"), Color("CFD5DD"), Color("8C96A3"), 16.0, 6.0)
	rep_plate.name = "ReputationPlate"
	rep_plate.anchor_left = 0.0
	rep_plate.anchor_right = 0.0
	rep_plate.anchor_top = 0.0
	rep_plate.anchor_bottom = 0.0
	rep_plate.offset_left = 0.0
	rep_plate.offset_top = 2.0
	rep_plate.grow_horizontal = Control.GROW_DIRECTION_END
	top_row.add_child(rep_plate)

	# Kolom 2: Hari & Timer Shift (Tengah — Plat Kuning kendaraan umum; angka di atas, hari di bawah)
	var time_vb := VBoxContainer.new()
	time_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	time_vb.add_theme_constant_override("separation", -1)
	time_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE

	timer_label = Label.new()
	timer_label.name = "ShiftTimerLabel"
	timer_label.text = "01:00"
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(timer_label, 22, Color("1D2126"), "display")
	time_vb.add_child(timer_label)

	day_hud_label = Label.new()
	day_hud_label.text = "Hari 1"
	day_hud_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style_label(day_hud_label, 11, Color("1D2126"), "bold")
	time_vb.add_child(day_hud_label)

	var time_plate := _make_license_plate(time_vb, Color("F2C222"), Color("1D2126"), Color("B89012"), Color("6E580A"), 18.0, 6.0)
	time_plate.name = "DayTimerPlate"
	time_plate.custom_minimum_size = Vector2(106, 0)
	time_plate.anchor_left = 0.5
	time_plate.anchor_right = 0.5
	time_plate.anchor_top = 0.0
	time_plate.anchor_bottom = 0.0
	time_plate.offset_left = -53.0
	time_plate.offset_right = 53.0
	time_plate.offset_top = 2.0
	time_plate.grow_horizontal = Control.GROW_DIRECTION_BOTH
	top_row.add_child(time_plate)

	# Tombol Pause (Kanan Atas)
	var right_hb := HBoxContainer.new()
	right_hb.anchor_left = 1.0
	right_hb.anchor_right = 1.0
	right_hb.anchor_top = 0.0
	right_hb.anchor_bottom = 1.0
	right_hb.offset_left = -56.0
	right_hb.offset_top = 0.0
	right_hb.offset_right = 0.0
	right_hb.offset_bottom = 0.0
	right_hb.alignment = BoxContainer.ALIGNMENT_END
	right_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_row.add_child(right_hb)

	pause_btn = _make_button("II", Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(48, 48), 20)
	pause_btn.name = "PauseButton"
	pause_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pause_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		pause_requested.emit()
	)
	right_hb.add_child(pause_btn)

	# Baris sub-HUD: Kas Bengkel di kiri (tepat di bawah Reputasi) & Tombol Boost Turbo di kanan
	var sub_row := HBoxContainer.new()
	sub_row.name = "SubHudRow"
	sub_row.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top_vbox.add_child(sub_row)

	var cash_wrap := MarginContainer.new()
	cash_wrap.add_theme_constant_override("margin_left", 0)
	cash_wrap.add_theme_constant_override("margin_top", 4)
	cash_wrap.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	cash_wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_child(cash_wrap)

	var cash_vb := VBoxContainer.new()
	cash_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	cash_vb.add_theme_constant_override("separation", 0)
	cash_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE

	money_label = Label.new()
	money_label.name = "MoneyLabel"
	money_label.text = "Rp 0"
	money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(money_label, 20, Color("72F09E"), "display")
	cash_vb.add_child(money_label)

	var cash_cap := Label.new()
	_bind_loc(cash_cap, "hud_cash")
	cash_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_LEFT
	_style_label(cash_cap, 11, Color("CFD9E3"), "bold")
	cash_vb.add_child(cash_cap)

	var cash_plate := _make_license_plate(cash_vb, Color("1D2126"), Color("E8EDF2"), Color("434B54"), Color("9AA4B0"), 16.0, 6.0)
	cash_plate.name = "CashPlate"
	cash_wrap.add_child(cash_plate)

	var sub_spacer := Control.new()
	sub_spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sub_spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	sub_row.add_child(sub_spacer)

	turbo_btn = _make_button(Loc.t("hud_turbo_ready"), Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(178, 48), 16)
	turbo_btn.name = "TurboButton"
	turbo_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	turbo_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		turbo_requested.emit()
	)
	sub_row.add_child(turbo_btn)

	# Area bawah penuh setengah layar (~48.5% layar): Langsung Meja Kerja 3D Close-Up tanpa tab 1-2-3 & tanpa teks tutor!
	var bottom_dock := PanelContainer.new()
	bottom_dock.name = "BottomThumbDock"
	bottom_dock.anchor_left = 0.0
	bottom_dock.anchor_top = 0.515
	bottom_dock.anchor_right = 1.0
	bottom_dock.anchor_bottom = 1.0
	bottom_dock.offset_left = 0.0
	bottom_dock.offset_right = 0.0
	bottom_dock.offset_top = 0.0
	bottom_dock.offset_bottom = 0.0
	var dock_sb := StyleBoxFlat.new()
	dock_sb.bg_color = Color("CFD5DB")
	dock_sb.border_color = Palette.UI_WALNUT_BORDER
	dock_sb.border_width_top = 4
	dock_sb.border_width_left = 0
	dock_sb.border_width_right = 0
	dock_sb.border_width_bottom = 0
	dock_sb.set_content_margin_all(0)
	dock_sb.content_margin_top = 4
	bottom_dock.add_theme_stylebox_override("panel", dock_sb)
	hud_root.add_child(bottom_dock)
	stage_panel = bottom_dock

	var stage_stack := Control.new()
	stage_stack.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_panel.add_child(stage_stack)

	stage_idle_label = Label.new()
	stage_idle_label.text = ""
	stage_idle_label.visible = false
	stage_stack.add_child(stage_idle_label)

	# SubViewport tunggal Meja Kerja 3D Close-Up penuh setengah layar (msaa_3d = MSAA_DISABLED sesuai Android Guide §A.1.2)
	workbench_frame = PanelContainer.new()
	workbench_frame.name = "Workbench3DFrame"
	workbench_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	workbench_frame.offset_left = 0.0
	workbench_frame.offset_right = 0.0
	workbench_frame.offset_top = 0.0
	workbench_frame.offset_bottom = 0.0
	workbench_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	workbench_frame.visible = true
	var wb_sb := StyleBoxEmpty.new()
	workbench_frame.add_theme_stylebox_override("panel", wb_sb)
	stage_stack.add_child(workbench_frame)

	var sv_container := SubViewportContainer.new()
	sv_container.name = "WorkbenchViewportContainer"
	sv_container.stretch = true
	sv_container.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sv_container.size_flags_vertical = Control.SIZE_EXPAND_FILL
	sv_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	workbench_frame.add_child(sv_container)

	var sv := SubViewport.new()
	sv.name = "WorkbenchSubViewport"
	sv.size = Vector2i(540, 466)
	sv.msaa_3d = Viewport.MSAA_DISABLED
	sv.own_world_3d = true
	sv.handle_input_locally = false
	sv.render_target_update_mode = SubViewport.UPDATE_DISABLED
	if GameManager != null:
		sv.scaling_3d_scale = GameManager.get_last_applied_3d_scale()
	sv_container.add_child(sv)
	workbench_subviewport = sv

	workbench_3d = Workbench3D.new()
	workbench_3d.name = "Workbench3D"
	sv.add_child(workbench_3d)

	special_workbench_3d = SpecialWorkbench3D.new()
	special_workbench_3d.name = "SpecialWorkbench3D"
	special_workbench_3d.camera = workbench_3d.camera
	sv.add_child(special_workbench_3d)

	stage_1 = Stage1Bolts.new()
	stage_1.name = "Stage1Bolts"
	stage_1.workbench_3d = workbench_3d
	stage_1.workbench_rect_control = workbench_frame
	stage_1.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_stack.add_child(stage_1)

	stage_2 = Stage2Patch.new()
	stage_2.name = "Stage2Patch"
	stage_2.workbench_3d = workbench_3d
	stage_2.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_stack.add_child(stage_2)

	stage_3 = Stage3Pump.new()
	stage_3.name = "Stage3Pump"
	stage_3.workbench_3d = workbench_3d
	stage_3.workbench_rect_control = workbench_frame
	stage_3.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_stack.add_child(stage_3)

	special_overlay = SpecialMinigameOverlay.new()
	special_overlay.name = "SpecialMinigameOverlay"
	special_overlay.special_workbench_3d = special_workbench_3d
	special_overlay.workbench_rect_control = workbench_frame
	special_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stage_stack.add_child(special_overlay)


func _build_menus() -> void:
	main_menu_panel = Control.new()
	main_menu_panel.name = "MainMenu"
	main_menu_panel.theme = Palette.ui_theme()
	main_menu_panel.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	main_menu_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	menu_layer.add_child(main_menu_panel)

	# Area atas Main Menu dibiarkan terbuka tanpa banner judul agar pemandangan sungai & bengkel terlihat penuh.
	# Panel Menu Bawah bergaya Rolling Door Besi Bengkel + 4 Menu Teks Vertikal Anti Salah Tap
	var door_frame := Control.new()
	door_frame.name = "RollingDoorMenuCard"
	door_frame.anchor_left = 0.055
	door_frame.anchor_top = 0.582
	door_frame.anchor_right = 0.945
	door_frame.anchor_bottom = 0.976
	main_menu_panel.add_child(door_frame)

	var door_bg := RollingDoorBackdrop.new()
	door_bg.name = "RollingDoorBackdrop"
	door_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	door_frame.add_child(door_bg)

	# Baris Header di dalam Kotak Gulungan Atas Rolling Door (Hari & Kas Bengkel)
	var hood_margin := MarginContainer.new()
	hood_margin.anchor_left = 0.0
	hood_margin.anchor_top = 0.0
	hood_margin.anchor_right = 1.0
	hood_margin.anchor_bottom = 0.0
	hood_margin.offset_top = 4.0
	hood_margin.offset_bottom = 44.0
	hood_margin.add_theme_constant_override("margin_left", 22)
	hood_margin.add_theme_constant_override("margin_right", 22)
	hood_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	door_frame.add_child(hood_margin)

	var stat_row := HBoxContainer.new()
	stat_row.alignment = BoxContainer.ALIGNMENT_CENTER
	stat_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hood_margin.add_child(stat_row)

	var day_pill := PanelContainer.new()
	day_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	day_pill.add_theme_stylebox_override("panel", _make_inset_style(Color("2C3238"), 3, 3, Color("1F2429")))
	stat_row.add_child(day_pill)

	menu_day_label = Label.new()
	menu_day_label.text = "  Hari 1  "
	_style_label(menu_day_label, 16, Color("F8C668"), "display")
	day_pill.add_child(menu_day_label)

	var spacer := Control.new()
	spacer.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat_row.add_child(spacer)

	# Tombol ringkas pemilih bahasa ID / EN di tengah hood menu utama agar mudah ditemukan pemain global
	menu_lang_btn = _make_debug_btn("ID / EN", Palette.UI_AMBER, Palette.UI_ESPRESSO, 30.0, 12)
	menu_lang_btn.name = "MenuLangButton"
	menu_lang_btn.custom_minimum_size = Vector2(78.0, 30.0)
	menu_lang_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	menu_lang_btn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	menu_lang_btn.pressed.connect(_on_lang_switch_pressed)
	stat_row.add_child(menu_lang_btn)

	var spacer_r := Control.new()
	spacer_r.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	spacer_r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stat_row.add_child(spacer_r)

	var money_pill := PanelContainer.new()
	money_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	money_pill.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_EMERALD_DARK, 3, 3, Color("274D35")))
	stat_row.add_child(money_pill)

	menu_money_label = Label.new()
	menu_money_label.text = "  Rp 15.000  "
	menu_money_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_style_label(menu_money_label, 16, Palette.FLOUR_WHITE, "display")
	money_pill.add_child(menu_money_label)

	# Isi di atas bilah rolling door: teks status bersih + 4 item menu teks vertikal dengan jarak aman anti salah tap
	var body_margin := MarginContainer.new()
	body_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body_margin.add_theme_constant_override("margin_left", 24)
	body_margin.add_theme_constant_override("margin_right", 24)
	body_margin.add_theme_constant_override("margin_top", 52)
	body_margin.add_theme_constant_override("margin_bottom", 30)
	body_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	door_frame.add_child(body_margin)

	var m_vbox := VBoxContainer.new()
	m_vbox.alignment = BoxContainer.ALIGNMENT_CENTER
	m_vbox.add_theme_constant_override("separation", 0)
	m_vbox.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body_margin.add_child(m_vbox)

	var sum_vb := VBoxContainer.new()
	sum_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	sum_vb.add_theme_constant_override("separation", 1)
	sum_vb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m_vbox.add_child(sum_vb)

	menu_status_label = Label.new()
	menu_status_label.text = "Atap: Terpal Biru Standar  •  Koleksi: 0/30"
	menu_status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(menu_status_label, 14, Color("2F3D45"), "bold")
	menu_status_label.add_theme_color_override("font_outline_color", Color("F8FBFC"))
	menu_status_label.add_theme_constant_override("outline_size", 5)
	sum_vb.add_child(menu_status_label)

	menu_sultan_badge = Label.new()
	_bind_loc(menu_sultan_badge, "menu_sultan_badge")
	menu_sultan_badge.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(menu_sultan_badge, 12, Palette.UI_AMBER_DARK, "bold")
	menu_sultan_badge.add_theme_color_override("font_outline_color", Color("FFFBF5"))
	menu_sultan_badge.add_theme_constant_override("outline_size", 3)
	menu_sultan_badge.visible = false
	sum_vb.add_child(menu_sultan_badge)

	var top_gap := Control.new()
	top_gap.custom_minimum_size = Vector2(0, 6)
	top_gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m_vbox.add_child(top_gap)

	# 4 Item Menu Vertikal berlatar tapak ban (tire tread) karet dengan kontras teks tinggi + zona mati 14 px
	menu_play_btn = _make_rolling_text_item(Loc.t("menu_play"), Color("FFD25A"), Color("2A180B"), 33, 6, 54.0, Palette.UI_AMBER)
	menu_play_btn.name = "MenuPlayButton"
	_bind_loc(menu_play_btn, "menu_play")
	menu_play_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		start_shift_requested.emit()
	)
	m_vbox.add_child(menu_play_btn)
	m_vbox.add_child(_make_rolling_menu_gap(14.0))

	menu_shop_btn = _make_rolling_text_item(Loc.t("menu_shop"), Color("8BF0B5"), Color("142E20"), 26, 5, 48.0, Palette.UI_EMERALD)
	menu_shop_btn.name = "MenuShopButton"
	_bind_loc(menu_shop_btn, "menu_shop")
	menu_shop_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		open_shop(false)
	)
	m_vbox.add_child(menu_shop_btn)
	m_vbox.add_child(_make_rolling_menu_gap(14.0))

	menu_settings_btn = _make_rolling_text_item(Loc.t("menu_settings"), Palette.FLOUR_WHITE, Color("201814"), 24, 5, 48.0, Color("D8C5A8"))
	menu_settings_btn.name = "MenuSettingsButton"
	_bind_loc(menu_settings_btn, "menu_settings")
	menu_settings_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		open_settings()
	)
	m_vbox.add_child(menu_settings_btn)
	m_vbox.add_child(_make_rolling_menu_gap(14.0))

	menu_credits_btn = _make_rolling_text_item(Loc.t("menu_credits"), Color("F3DFC1"), Color("201814"), 23, 5, 46.0, Color("B59E82"))
	menu_credits_btn.name = "MenuCreditsButton"
	_bind_loc(menu_credits_btn, "menu_credits")
	menu_credits_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		open_credits()
	)
	m_vbox.add_child(menu_credits_btn)

	_build_recap_modal()
	_build_settings_modal()
	_build_credits_modal()


func _make_rolling_menu_gap(gap_h: float) -> Control:
	# Zona mati non-interaktif antar baris teks agar jempol tidak pernah salah ketuk ke menu sebelah
	var wrap := CenterContainer.new()
	wrap.custom_minimum_size = Vector2(0.0, gap_h)
	wrap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var line := ColorRect.new()
	line.color = Color(0.25, 0.33, 0.38, 0.28)
	line.custom_minimum_size = Vector2(168.0, 2.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wrap.add_child(line)
	return wrap


func _make_rolling_text_item(
	label_text: String,
	text_col: Color,
	outline_col: Color,
	font_sz: int,
	outline_sz: int,
	min_h: float,
	accent_col: Color = Palette.UI_AMBER
) -> Button:
	var btn := Button.new()
	btn.theme = Palette.ui_theme()
	btn.text = label_text
	btn.flat = true
	btn.action_mode = BaseButton.ACTION_MODE_BUTTON_RELEASE
	btn.custom_minimum_size = Vector2(332.0, min_h)
	btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	btn.focus_mode = Control.FOCUS_ALL

	var tread_bg := TireTreadBackdrop.new()
	tread_bg.name = "TireTreadBg"
	tread_bg.accent_col = accent_col
	tread_bg.show_behind_parent = true
	tread_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	btn.add_child(tread_bg)

	btn.mouse_entered.connect(func() -> void:
		tread_bg.is_hovered = true
		tread_bg.queue_redraw()
	)
	btn.mouse_exited.connect(func() -> void:
		tread_bg.is_hovered = false
		tread_bg.is_pressed = false
		tread_bg.queue_redraw()
	)

	btn.add_theme_font_override("font", Palette.font_display())
	btn.add_theme_font_size_override("font_size", font_sz)
	btn.add_theme_color_override("font_color", text_col)
	btn.add_theme_color_override("font_hover_color", text_col.lightened(0.08))
	btn.add_theme_color_override("font_pressed_color", text_col.darkened(0.08))
	btn.add_theme_color_override("font_focus_color", text_col)
	btn.add_theme_color_override("font_outline_color", outline_col)
	btn.add_theme_constant_override("outline_size", outline_sz)

	var sb_empty := StyleBoxEmpty.new()
	btn.add_theme_stylebox_override("normal", sb_empty)
	btn.add_theme_stylebox_override("focus", sb_empty)
	btn.add_theme_stylebox_override("hover", sb_empty)
	btn.add_theme_stylebox_override("pressed", sb_empty)

	btn.button_down.connect(func() -> void:
		tread_bg.is_pressed = true
		tread_bg.queue_redraw()
		if GameManager != null and GameManager.is_reduced_motion():
			return
		btn.pivot_offset = btn.size * 0.5
		btn.scale = Vector2(0.94, 0.94)
	)
	btn.button_up.connect(func() -> void:
		tread_bg.is_pressed = false
		tread_bg.queue_redraw()
		if GameManager != null and GameManager.is_reduced_motion():
			btn.scale = Vector2.ONE
			return
		btn.pivot_offset = btn.size * 0.5
		var tw: Tween = btn.create_tween()
		tw.tween_property(btn, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	)
	return btn


func _make_blocking_backdrop(parent: Node, node_name: String) -> Control:
	var root := Control.new()
	root.name = node_name
	root.theme = Palette.ui_theme()
	root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_STOP
	root.visible = false
	parent.add_child(root)

	var dim := ColorRect.new()
	dim.color = Color(0.09, 0.12, 0.15, 0.66)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(dim)
	return root


func _build_recap_modal() -> void:
	var rd: Dictionary = _make_rolling_door_modal(
		menu_layer, "DailyRecapModal",
		0.055, 0.255, 0.945, 0.745,
		"Laporan Harian Bengkel", Color("FFD25A"), 25,
		54.0, 26.0, 24, 66, 36, 10
	)
	recap_modal = rd["root"] as Control
	recap_title_label = rd["title"] as Label
	var vb: VBoxContainer = rd["body"] as VBoxContainer

	var served_card := PanelContainer.new()
	served_card.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.95, 0.97, 0.98, 0.90), Color("627682"), 3, 9, 2))
	vb.add_child(served_card)

	recap_served_label = Label.new()
	recap_served_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(recap_served_label, 17, Color("26343D"), "bold")
	served_card.add_child(recap_served_label)

	var sp_top := Control.new()
	sp_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp_top)

	var earn_box := PanelContainer.new()
	earn_box.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.90, 0.96, 0.92, 0.93), Color("5B8F6C"), 3, 18, 3))
	vb.add_child(earn_box)

	var earn_vb := VBoxContainer.new()
	earn_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	earn_vb.add_theme_constant_override("separation", 4)
	earn_box.add_child(earn_vb)

	var earn_cap := Label.new()
	_bind_loc(earn_cap, "recap_earn_cap")
	earn_cap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(earn_cap, 15, Color("3A5A45"), "medium")
	earn_vb.add_child(earn_cap)

	recap_earned_label = Label.new()
	recap_earned_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_label(recap_earned_label, 36, Palette.UI_EMERALD_DARK, "display")
	earn_vb.add_child(recap_earned_label)

	var sp_bot := Control.new()
	sp_bot.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp_bot)

	recap_double_btn = _make_button(Loc.t("recap_double_btn"), Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 54), 18)
	_bind_loc(recap_double_btn, "recap_double_btn")
	recap_double_btn.pressed.connect(_on_recap_double_pressed)
	vb.add_child(recap_double_btn)

	recap_continue_btn = _make_button(Loc.t("recap_continue_btn"), Palette.UI_EMERALD, Palette.FLOUR_WHITE, Vector2(0, 52), 18)
	_bind_loc(recap_continue_btn, "recap_continue_btn")
	recap_continue_btn.pressed.connect(_on_recap_continue_pressed)
	vb.add_child(recap_continue_btn)


func _build_shop_modal() -> void:
	var rd: Dictionary = _make_rolling_door_modal(
		menu_layer, "ShopModal",
		0.035, 0.038, 0.965, 0.962,
		"", Color("FFD25A"), 22,
		56.0, 26.0, 20, 62, 34, 8
	)
	shop_modal = rd["root"] as Control
	var hood_margin: MarginContainer = rd["hood"] as MarginContainer
	var vb: VBoxContainer = rd["body"] as VBoxContainer

	# Baris Header di dalam Kotak Gulungan Atas Rolling Door: Judul Kiri + Kapsul Saldo Kanan
	var hdr_hb := HBoxContainer.new()
	hdr_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_hb.mouse_filter = Control.MOUSE_FILTER_IGNORE
	hood_margin.add_child(hdr_hb)

	var hdr_lbl := Label.new()
	_bind_loc(hdr_lbl, "shop_title")
	hdr_lbl.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	hdr_lbl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_hood_title(hdr_lbl, 25, Color("FFD25A"), HORIZONTAL_ALIGNMENT_LEFT)
	hdr_hb.add_child(hdr_lbl)

	var wallet_pill := PanelContainer.new()
	wallet_pill.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	wallet_pill.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_EMERALD_DARK, 3, 6, Color("274D35")))
	hdr_hb.add_child(wallet_pill)

	shop_money_label = Label.new()
	shop_money_label.text = "Rp 0"
	_style_label(shop_money_label, 17, Palette.FLOUR_WHITE, "display")
	wallet_pill.add_child(shop_money_label)

	shop_tabs = TabContainer.new()
	shop_tabs.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shop_tabs.add_theme_font_override("font", Palette.font_bold())
	shop_tabs.add_theme_font_size_override("font_size", 17)
	shop_tabs.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.20, 0.27, 0.32, 0.14), Color("6B7F8A"), 3, 7, 2))
	shop_tabs.add_theme_stylebox_override("tab_selected", _make_card_style(Color("282C30"), Palette.UI_AMBER, 3, 2, 4, 12, 0))
	shop_tabs.add_theme_stylebox_override("tab_hovered", _make_card_style(Color("42474D"), Color("707780"), 3, 1, 3, 12, 0))
	shop_tabs.add_theme_stylebox_override("tab_unselected", _make_card_style(Color("373C42"), Color("1A1D21"), 3, 1, 2, 10, 0))
	shop_tabs.add_theme_color_override("font_selected_color", Color("FFD25A"))
	shop_tabs.add_theme_color_override("font_hovered_color", Palette.FLOUR_WHITE)
	shop_tabs.add_theme_color_override("font_unselected_color", Color("CEC5BA"))
	shop_tabs.tab_changed.connect(_on_shop_tab_changed)
	vb.add_child(shop_tabs)

	# TAB 1: Peralatan (5 Upgrades dengan Badge Level Besi & Pelat Enamel di atas Bilah Rolling Door)
	var upg_scroll := ScrollContainer.new()
	upg_scroll.name = "Peralatan"
	upg_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_tabs.add_child(upg_scroll)
	var upg_list := VBoxContainer.new()
	upg_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	upg_list.size_flags_vertical = Control.SIZE_EXPAND_FILL
	upg_list.add_theme_constant_override("separation", 8)
	upg_scroll.add_child(upg_list)

	for upg_id: String in SaveManager.VALID_UPGRADE_IDS:
		var cfg: Dictionary = GameManager.UPGRADES_CONFIG[upg_id] as Dictionary
		var row_card := PanelContainer.new()
		row_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
		row_card.custom_minimum_size = Vector2(0, 88)
		row_card.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.95, 0.97, 0.98, 0.92), Color("5C707B"), 3, 10, 2))
		upg_list.add_child(row_card)

		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 10)
		row_card.add_child(row_hb)

		var badge_dict: Dictionary = _make_tier_badge(Loc.t("shop_badge_level"), "1", Color("3B4952"), Color("263138"))
		row_hb.add_child(badge_dict["box"] as Control)
		var badge_val_lbl: Label = badge_dict["val_label"] as Label
		var badge_top_lbl: Label = badge_dict["top_label"] as Label
		_bind_loc(badge_top_lbl, "shop_badge_level")

		var info_vb := VBoxContainer.new()
		info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 4)
		row_hb.add_child(info_vb)

		var top_line := HBoxContainer.new()
		top_line.add_theme_constant_override("separation", 6)
		info_vb.add_child(top_line)

		var name_l := Label.new()
		name_l.text = str(cfg["name"])
		name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(name_l, 14, Color("232E35"), "display")
		top_line.add_child(name_l)

		var lvl_l := Label.new()
		lvl_l.text = "Lv. 1 / 10"
		_style_label(lvl_l, 13, Color("4D606B"), "bold")
		top_line.add_child(lvl_l)

		var lvl_bar := ProgressBar.new()
		lvl_bar.min_value = 0.0
		lvl_bar.max_value = float(GameManager.MAX_UPGRADE_LEVEL)
		lvl_bar.value = 1.0
		lvl_bar.show_percentage = false
		lvl_bar.custom_minimum_size = Vector2(0, 6)
		var lb_bg := StyleBoxFlat.new()
		lb_bg.bg_color = Color("C3D1D8")
		lb_bg.set_corner_radius_all(1)
		var lb_fg := StyleBoxFlat.new()
		lb_fg.bg_color = Palette.UI_AMBER
		lb_fg.set_corner_radius_all(1)
		lvl_bar.add_theme_stylebox_override("background", lb_bg)
		lvl_bar.add_theme_stylebox_override("fill", lb_fg)
		info_vb.add_child(lvl_bar)

		var desc_l := Label.new()
		desc_l.text = str(cfg["desc"])
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(desc_l, 14, Color("465863"), "medium")
		info_vb.add_child(desc_l)

		var buy_b := _make_button("Beli", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(116, 50), 15)
		buy_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		buy_b.pressed.connect(_on_buy_upgrade_pressed.bind(upg_id))
		row_hb.add_child(buy_b)

		_upgrade_rows[upg_id] = {
			"name": name_l,
			"desc": desc_l,
			"lvl_label": lvl_l,
			"badge_val": badge_val_lbl,
			"lvl_bar": lvl_bar,
			"btn": buy_b,
		}

	# TAB 2: Dekorasi (6 Kategori Kosmetik dengan Filter Pill, Swatch Warna, & Progres Koleksi)
	var cos_tab := VBoxContainer.new()
	cos_tab.name = "Dekorasi"
	cos_tab.add_theme_constant_override("separation", 8)
	shop_tabs.add_child(cos_tab)

	# Strip Progres Koleksi Kosmetik
	var prog_card := PanelContainer.new()
	prog_card.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.98, 0.95, 0.87, 0.93), Color("C6A25E"), 3, 8, 2))
	cos_tab.add_child(prog_card)

	var prog_vb := VBoxContainer.new()
	prog_vb.add_theme_constant_override("separation", 4)
	prog_card.add_child(prog_vb)

	var prog_hb := HBoxContainer.new()
	prog_vb.add_child(prog_hb)

	var prog_title := Label.new()
	_bind_loc(prog_title, "shop_collection_title")
	prog_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_style_label(prog_title, 15, Color("2B363C"), "display")
	prog_hb.add_child(prog_title)

	_cosmetic_progress_label = Label.new()
	_cosmetic_progress_label.text = "6 / 30 Terbuka"
	_style_label(_cosmetic_progress_label, 14, Palette.UI_AMBER_DARK, "display")
	prog_hb.add_child(_cosmetic_progress_label)

	_cosmetic_progress_bar = ProgressBar.new()
	_cosmetic_progress_bar.min_value = 0.0
	_cosmetic_progress_bar.max_value = float(GameManager.get_total_cosmetic_count())
	_cosmetic_progress_bar.value = 6.0
	_cosmetic_progress_bar.show_percentage = false
	_cosmetic_progress_bar.custom_minimum_size = Vector2(0, 7)
	var cpb_bg := StyleBoxFlat.new()
	cpb_bg.bg_color = Color("D4C8B0")
	cpb_bg.set_corner_radius_all(1)
	var cpb_fg := StyleBoxFlat.new()
	cpb_fg.bg_color = Palette.UI_EMERALD
	cpb_fg.set_corner_radius_all(1)
	_cosmetic_progress_bar.add_theme_stylebox_override("background", cpb_bg)
	_cosmetic_progress_bar.add_theme_stylebox_override("fill", cpb_fg)
	prog_vb.add_child(_cosmetic_progress_bar)

	# Bar Filter 6 Kategori (Grid 3x2, seluruh tombol >= 48px tinggi agar nyaman disentuh di HP)
	var cat_grid := GridContainer.new()
	cat_grid.columns = 3
	cat_grid.add_theme_constant_override("h_separation", 6)
	cat_grid.add_theme_constant_override("v_separation", 6)
	cos_tab.add_child(cat_grid)

	for cat: String in GameManager.COSMETIC_CATEGORY_ORDER:
		var meta: Dictionary = GameManager.COSMETIC_CATEGORY_META[cat] as Dictionary
		var cat_btn := _make_button(Loc.cosmetic_cat_meta(cat, "short", str(meta["short"])), Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(0, 48), 16)
		cat_btn.name = "CosmeticCatBtn_" + cat
		cat_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cat_btn.pressed.connect(_on_cosmetic_category_selected.bind(cat))
		cat_grid.add_child(cat_btn)
		_cosmetic_cat_buttons[cat] = cat_btn

	_cosmetic_scroll = ScrollContainer.new()
	_cosmetic_scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_cosmetic_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	cos_tab.add_child(_cosmetic_scroll)

	var cos_holder := VBoxContainer.new()
	cos_holder.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cos_holder.add_theme_constant_override("separation", 8)
	_cosmetic_scroll.add_child(cos_holder)

	for cat: String in GameManager.COSMETIC_CATEGORY_ORDER:
		var cat_box := VBoxContainer.new()
		cat_box.name = "CosmeticCatList_" + cat
		cat_box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cat_box.add_theme_constant_override("separation", 8)
		cat_box.visible = (cat == _active_cosmetic_cat)
		cos_holder.add_child(cat_box)
		_cosmetic_cat_containers[cat] = cat_box
		_cosmetic_cat_built[cat] = false

	_update_cosmetic_category_tabs()

	# TAB 3: Paket IAP (Sultan & Remove Ads)
	var iap_scroll := ScrollContainer.new()
	iap_scroll.name = "Paket IAP"
	iap_scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	shop_tabs.add_child(iap_scroll)
	var iap_list := VBoxContainer.new()
	iap_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	iap_list.add_theme_constant_override("separation", 10)
	iap_scroll.add_child(iap_list)

	for prod_id: String in ["remove_ads", "sultan_pack"]:
		var prod: Dictionary = GameManager.IAP_PRODUCTS[prod_id] as Dictionary
		var row_card := PanelContainer.new()
		row_card.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.98, 0.95, 0.87, 0.94), Color("C6A25E"), 3, 12, 2))
		iap_list.add_child(row_card)

		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 10)
		row_card.add_child(row_hb)

		var b_dict: Dictionary = _make_tier_badge(Loc.t("shop_badge_pack"), "VIP" if prod_id == "sultan_pack" else "PRO", Color("3B4952"), Color("263138"))
		row_hb.add_child(b_dict["box"] as Control)
		_bind_loc(b_dict["top_label"] as Label, "shop_badge_pack")

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.add_theme_constant_override("separation", 2)
		row_hb.add_child(info_vb)

		var name_l := Label.new()
		name_l.text = "%s (%s)" % [Loc.iap_name(prod_id, str(prod["name"])), Loc.price_label(str(prod["price_label"]))]
		_style_label(name_l, 17, Color("232E35"), "display")
		info_vb.add_child(name_l)

		var desc_l := Label.new()
		desc_l.text = Loc.iap_desc(prod_id, str(prod["desc"]))
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(desc_l, 14, Color("4D606B"), "medium")
		info_vb.add_child(desc_l)

		var iap_b := _make_button(Loc.t("buy"), Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(124, 50), 16)
		iap_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		iap_b.pressed.connect(_on_buy_iap_pressed.bind(prod_id))
		row_hb.add_child(iap_b)

		_iap_rows[prod_id] = {"btn": iap_b, "name": name_l, "desc": desc_l}

	var foot_hb := HBoxContainer.new()
	foot_hb.add_theme_constant_override("separation", 8)
	vb.add_child(foot_hb)

	shop_close_btn = _make_button(Loc.t("back"), Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(138, 50), 17)
	shop_close_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		close_top_modal()
	)
	foot_hb.add_child(shop_close_btn)

	shop_next_day_btn = _make_button(Loc.t("start_next_day"), Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 50), 18)
	shop_next_day_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	shop_next_day_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		_shop_is_post_day = false
		close_all_modals()
		next_day_requested.emit()
	)
	foot_hb.add_child(shop_next_day_btn)


func _make_setting_toggle_row(parent_vb: VBoxContainer, title_key: String, sub_key: String, setting_key: String) -> Button:
	var row_card := PanelContainer.new()
	row_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	row_card.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.95, 0.97, 0.98, 0.92), Color("5C707B"), 3, 10, 2))
	parent_vb.add_child(row_card)

	var hb := HBoxContainer.new()
	hb.alignment = BoxContainer.ALIGNMENT_CENTER
	hb.add_theme_constant_override("separation", 10)
	row_card.add_child(hb)

	var text_vb := VBoxContainer.new()
	text_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	text_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	text_vb.add_theme_constant_override("separation", 0)
	hb.add_child(text_vb)

	var lbl := Label.new()
	_bind_loc(lbl, title_key)
	_style_label(lbl, 17, Color("232E35"), "display")
	text_vb.add_child(lbl)

	var sub_l := Label.new()
	_bind_loc(sub_l, sub_key)
	_style_label(sub_l, 14, Color("4D606B"), "medium")
	text_vb.add_child(sub_l)

	var toggle_b := _make_button(Loc.t("on"), Palette.UI_EMERALD, Palette.FLOUR_WHITE, Vector2(114, 48), 16)
	toggle_b.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		var cur: bool = false
		match setting_key:
			"music_enabled": cur = GameManager.is_music_enabled()
			"sfx_enabled": cur = GameManager.is_sfx_enabled()
			"vibration_enabled": cur = GameManager.is_vibration_enabled()
			"reduced_motion": cur = GameManager.is_reduced_motion()
		GameManager.set_setting(setting_key, not cur)
	)
	hb.add_child(toggle_b)
	return toggle_b


func _update_toggle_button_visual(btn: Button, is_on: bool) -> void:
	if btn == null:
		return
	btn.text = Loc.t("on") if is_on else Loc.t("off")
	_apply_button_palette(
		btn,
		Palette.UI_EMERALD if is_on else Palette.UI_SAND_BTN,
		Palette.UI_EMERALD_DARK if is_on else Palette.UI_SAND_LIP,
		Color("8BF0B5") if is_on else Color("CEC5BA")
	)


func _build_settings_modal() -> void:
	var rd: Dictionary = _make_rolling_door_modal(
		modal_layer, "SettingsModal",
		0.055, 0.095, 0.945, 0.905,
		Loc.t("settings_title"), Color("FFD25A"), 25,
		54.0, 26.0, 22, 64, 36, 8
	)
	settings_modal = rd["root"] as Control
	_bind_loc(rd["title"] as Label, "settings_title")
	var vb: VBoxContainer = rd["body"] as VBoxContainer

	# Baris Pemilih Bahasa (ID <-> EN)
	var lang_card := PanelContainer.new()
	lang_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	lang_card.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.95, 0.97, 0.98, 0.92), Color("5C707B"), 3, 10, 2))
	vb.add_child(lang_card)

	var lang_hb := HBoxContainer.new()
	lang_hb.alignment = BoxContainer.ALIGNMENT_CENTER
	lang_hb.add_theme_constant_override("separation", 10)
	lang_card.add_child(lang_hb)

	var lang_vb := VBoxContainer.new()
	lang_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	lang_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lang_vb.add_theme_constant_override("separation", 0)
	lang_hb.add_child(lang_vb)

	var lang_lbl := Label.new()
	_bind_loc(lang_lbl, "set_lang_title")
	_style_label(lang_lbl, 17, Color("232E35"), "display")
	lang_vb.add_child(lang_lbl)

	var lang_sub := Label.new()
	_bind_loc(lang_sub, "set_lang_sub")
	_style_label(lang_sub, 14, Color("4D606B"), "medium")
	lang_vb.add_child(lang_sub)

	_lang_toggle = _make_button("Indonesia", Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(138, 48), 16)
	_lang_toggle.name = "SettingsLangButton"
	_lang_toggle.pressed.connect(_on_lang_switch_pressed)
	lang_hb.add_child(_lang_toggle)

	_music_toggle = _make_setting_toggle_row(vb, "set_music_title", "set_music_sub", "music_enabled")
	_sfx_toggle = _make_setting_toggle_row(vb, "set_sfx_title", "set_sfx_sub", "sfx_enabled")
	_vib_toggle = _make_setting_toggle_row(vb, "set_vib_title", "set_vib_sub", "vibration_enabled")
	_motion_toggle = _make_setting_toggle_row(vb, "set_motion_title", "set_motion_sub", "reduced_motion")

	var q_card := PanelContainer.new()
	q_card.size_flags_vertical = Control.SIZE_EXPAND_FILL
	q_card.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.95, 0.97, 0.98, 0.92), Color("5C707B"), 3, 10, 2))
	vb.add_child(q_card)

	var q_row := HBoxContainer.new()
	q_row.alignment = BoxContainer.ALIGNMENT_CENTER
	q_row.add_theme_constant_override("separation", 10)
	q_card.add_child(q_row)

	var q_vb := VBoxContainer.new()
	q_vb.alignment = BoxContainer.ALIGNMENT_CENTER
	q_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	q_vb.add_theme_constant_override("separation", 0)
	q_row.add_child(q_vb)

	var q_lbl := Label.new()
	_bind_loc(q_lbl, "set_quality_title")
	_style_label(q_lbl, 17, Color("232E35"), "display")
	q_vb.add_child(q_lbl)

	var q_sub := Label.new()
	_bind_loc(q_sub, "set_quality_sub")
	_style_label(q_sub, 14, Color("4D606B"), "medium")
	q_vb.add_child(q_sub)

	_quality_opt = OptionButton.new()
	_quality_opt.flat = true
	_quality_opt.custom_minimum_size = Vector2(162, 48)
	_quality_opt.add_theme_font_override("font", Palette.font_display())
	_quality_opt.add_theme_font_size_override("font_size", 16)
	_attach_tire_tread(_quality_opt, Palette.UI_AMBER, false, 16, 16.0, 6.0)
	var opt_pad: StyleBoxEmpty = _make_empty_pad_sb(16.0, 6.0)
	opt_pad.content_margin_right = 26.0
	_quality_opt.add_theme_stylebox_override("normal", opt_pad)
	_quality_opt.add_theme_stylebox_override("hover", opt_pad)
	_quality_opt.add_theme_stylebox_override("pressed", opt_pad)
	_quality_opt.add_theme_stylebox_override("focus", opt_pad)
	_quality_opt.add_theme_constant_override("arrow_margin", 10)
	_quality_opt.add_item(Loc.t("quality_auto"), 0)
	_quality_opt.add_item(Loc.t("quality_low"), 1)
	_quality_opt.add_item(Loc.t("quality_medium"), 2)
	_quality_opt.add_item(Loc.t("quality_high"), 3)
	_quality_opt.item_selected.connect(func(idx: int) -> void:
		var presets: Array[String] = ["auto", "low", "medium", "high"]
		GameManager.set_setting("quality_preset", presets[clampi(idx, 0, 3)])
	)
	q_row.add_child(_quality_opt)

	var close_b := _make_button(Loc.t("settings_save_close"), Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 54), 18)
	_bind_loc(close_b, "settings_save_close")
	close_b.pressed.connect(close_top_modal)
	vb.add_child(close_b)


func _build_modals() -> void:
	# 1. Pause Modal
	var p_rd: Dictionary = _make_rolling_door_modal(
		modal_layer, "PauseModal",
		0.075, 0.335, 0.925, 0.665,
		Loc.t("pause_title"), Color("FFD25A"), 25,
		54.0, 26.0, 26, 56, 28, 14
	)
	pause_modal = p_rd["root"] as Control
	_bind_loc(p_rd["title"] as Label, "pause_title")
	var p_vb: VBoxContainer = p_rd["body"] as VBoxContainer
	p_vb.alignment = BoxContainer.ALIGNMENT_CENTER

	var res_b := _make_button(Loc.t("pause_resume"), Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 54), 19)
	_bind_loc(res_b, "pause_resume")
	res_b.pressed.connect(func() -> void: resume_requested.emit())
	p_vb.add_child(res_b)

	var set_b := _make_button(Loc.t("menu_settings"), Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(0, 50), 17)
	_bind_loc(set_b, "menu_settings")
	set_b.pressed.connect(open_settings)
	p_vb.add_child(set_b)

	var menu_b := _make_button(Loc.t("pause_to_menu"), Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(0, 50), 17)
	_bind_loc(menu_b, "pause_to_menu")
	menu_b.pressed.connect(func() -> void:
		close_all_modals()
		return_to_menu_requested.emit()
	)
	p_vb.add_child(menu_b)

	# 2. Revive Modal
	var r_rd: Dictionary = _make_rolling_door_modal(
		modal_layer, "ReviveModal",
		0.065, 0.255, 0.935, 0.745,
		Loc.t("revive_title"), Color("FFA294"), 24,
		54.0, 26.0, 24, 66, 36, 12,
		Palette.UI_CORAL
	)
	revive_modal = r_rd["root"] as Control
	_bind_loc(r_rd["title"] as Label, "revive_title")
	var r_vb: VBoxContainer = r_rd["body"] as VBoxContainer

	var r_sp1 := Control.new()
	r_sp1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_sp1)

	var r_box := PanelContainer.new()
	r_box.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.95, 0.97, 0.98, 0.92), Color("8F6A64"), 3, 16, 2))
	r_vb.add_child(r_box)

	var r_desc := Label.new()
	_bind_loc(r_desc, "revive_desc")
	r_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	r_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(r_desc, 16, Color("232E35"), "medium")
	r_box.add_child(r_desc)

	var r_sp2 := Control.new()
	r_sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	r_vb.add_child(r_sp2)

	var r_yes := _make_button(Loc.t("revive_yes"), Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 54), 18)
	_bind_loc(r_yes, "revive_yes")
	r_yes.pressed.connect(func() -> void:
		_pop_modal_entry("revive")
		revive_accepted.emit()
	)
	r_vb.add_child(r_yes)

	var r_no := _make_button(Loc.t("revive_no"), Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(0, 48), 17)
	_bind_loc(r_no, "revive_no")
	r_no.pressed.connect(func() -> void:
		_pop_modal_entry("revive")
		revive_declined.emit()
	)
	r_vb.add_child(r_no)

	# 3. Overtime Modal
	var o_rd: Dictionary = _make_rolling_door_modal(
		modal_layer, "OvertimeModal",
		0.065, 0.255, 0.935, 0.745,
		Loc.t("overtime_title"), Color("FFD25A"), 25,
		54.0, 26.0, 24, 66, 36, 12,
		Palette.UI_AMBER
	)
	overtime_modal = o_rd["root"] as Control
	_bind_loc(o_rd["title"] as Label, "overtime_title")
	var o_vb: VBoxContainer = o_rd["body"] as VBoxContainer

	var o_sp1 := Control.new()
	o_sp1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	o_vb.add_child(o_sp1)

	var o_box := PanelContainer.new()
	o_box.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.95, 0.97, 0.98, 0.92), Color("627682"), 3, 16, 2))
	o_vb.add_child(o_box)

	var o_desc := Label.new()
	_bind_loc(o_desc, "overtime_desc")
	o_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	o_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	o_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(o_desc, 16, Color("232E35"), "medium")
	o_box.add_child(o_desc)

	var o_sp2 := Control.new()
	o_sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	o_vb.add_child(o_sp2)

	var o_yes := _make_button(Loc.t("overtime_yes"), Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 54), 18)
	_bind_loc(o_yes, "overtime_yes")
	o_yes.pressed.connect(func() -> void:
		_pop_modal_entry("overtime")
		overtime_accepted.emit()
	)
	o_vb.add_child(o_yes)

	var o_no := _make_button(Loc.t("overtime_no"), Palette.UI_EMERALD, Palette.FLOUR_WHITE, Vector2(0, 50), 17)
	_bind_loc(o_no, "overtime_no")
	o_no.pressed.connect(func() -> void:
		_pop_modal_entry("overtime")
		overtime_declined.emit()
	)
	o_vb.add_child(o_no)

	# 4. Confirm Exit Modal
	var c_rd: Dictionary = _make_rolling_door_modal(
		modal_layer, "ConfirmExitDialog",
		0.075, 0.305, 0.925, 0.695,
		Loc.t("exit_title"), Palette.FLOUR_WHITE, 24,
		54.0, 26.0, 24, 66, 36, 12
	)
	confirm_exit_modal = c_rd["root"] as Control
	_bind_loc(c_rd["title"] as Label, "exit_title")
	var c_vb: VBoxContainer = c_rd["body"] as VBoxContainer

	var c_sp1 := Control.new()
	c_sp1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_vb.add_child(c_sp1)

	var c_box := PanelContainer.new()
	c_box.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.95, 0.97, 0.98, 0.92), Color("627682"), 3, 16, 2))
	c_vb.add_child(c_box)

	var c_desc := Label.new()
	_bind_loc(c_desc, "exit_desc")
	c_desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c_desc.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	c_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(c_desc, 16, Color("26343D"), "medium")
	c_box.add_child(c_desc)

	var c_sp2 := Control.new()
	c_sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	c_vb.add_child(c_sp2)

	var c_hb := HBoxContainer.new()
	c_hb.add_theme_constant_override("separation", 10)
	c_vb.add_child(c_hb)

	var c_no := _make_button(Loc.t("cancel"), Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, Vector2(0, 52), 18)
	_bind_loc(c_no, "cancel")
	c_no.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_no.pressed.connect(close_top_modal)
	c_hb.add_child(c_no)

	var c_yes := _make_button(Loc.t("exit_yes"), Palette.UI_CORAL, Palette.FLOUR_WHITE, Vector2(0, 52), 18)
	_bind_loc(c_yes, "exit_yes")
	c_yes.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	c_yes.pressed.connect(_confirm_quit_app)
	c_hb.add_child(c_yes)


func _build_credits_modal() -> void:
	var cr_rd: Dictionary = _make_rolling_door_modal(
		modal_layer, "CreditsModal",
		0.065, 0.215, 0.935, 0.785,
		Loc.t("credits_title"), Color("FFD25A"), 27,
		54.0, 26.0, 24, 62, 36, 8
	)
	credits_modal = cr_rd["root"] as Control
	_bind_loc(cr_rd["title"] as Label, "credits_title")
	var vb: VBoxContainer = cr_rd["body"] as VBoxContainer

	var sub := Label.new()
	_bind_loc(sub, "credits_sub")
	sub.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_slat_label(sub, 17, Color("A83A2D"), Color("F8FBFC"), 4, "display")
	vb.add_child(sub)

	vb.add_child(_make_divider())

	var info_entries: Array[Array] = [
		["credits_k1", "credits_v1"],
		["credits_k2", "credits_v2"],
		["credits_k3", "credits_v3"],
		["credits_k4", "credits_v4"],
	]
	var sp_top := Control.new()
	sp_top.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp_top)

	for entry: Array in info_entries:
		var box := PanelContainer.new()
		box.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.95, 0.97, 0.98, 0.91), Color("5C707B"), 3, 8, 2))
		vb.add_child(box)

		var evb := VBoxContainer.new()
		evb.add_theme_constant_override("separation", 2)
		box.add_child(evb)

		var k_lbl := Label.new()
		_bind_loc(k_lbl, str(entry[0]))
		k_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_style_label(k_lbl, 13, Color("4D606B"), "bold")
		evb.add_child(k_lbl)

		var v_lbl := Label.new()
		_bind_loc(v_lbl, str(entry[1]))
		v_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v_lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(v_lbl, 15, Color("232E35"), "medium")
		evb.add_child(v_lbl)

	var sp := Control.new()
	sp.size_flags_vertical = Control.SIZE_EXPAND_FILL
	vb.add_child(sp)

	credits_close_btn = _make_button(Loc.t("close"), Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 48), 18)
	_bind_loc(credits_close_btn, "close")
	credits_close_btn.pressed.connect(func() -> void:
		if AudioManager != null: AudioManager.play_sfx("ui_click")
		close_top_modal()
	)
	vb.add_child(credits_close_btn)


func _build_system_overlays() -> void:
	loading_overlay = Control.new()
	loading_overlay.name = "LoadingCurtain"
	loading_overlay.theme = Palette.ui_theme()
	loading_overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.mouse_filter = Control.MOUSE_FILTER_STOP
	loading_overlay.visible = false
	system_layer.add_child(loading_overlay)

	var load_fill := ColorRect.new()
	load_fill.color = Color("344047")
	load_fill.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.add_child(load_fill)

	var load_door := RollingDoorBackdrop.new()
	load_door.name = "LoadingRollingDoor"
	load_door.hood_h = 54.0
	load_door.bar_h = 30.0
	load_door.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.add_child(load_door)

	loading_label = Label.new()
	_bind_loc(loading_label, "loading")
	loading_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	loading_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_slat_label(loading_label, 26, Color("24323A"), Color("F6FAFC"), 5, "display")
	loading_label.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	loading_overlay.add_child(loading_label)

	var ad_rd: Dictionary = _make_rolling_door_modal(
		system_layer, "AdOverlay",
		0.10, 0.385, 0.90, 0.615,
		Loc.t("ad_title"), Color("FFD25A"), 20,
		40.0, 20.0, 22, 48, 28, 6
	)
	ad_overlay = ad_rd["root"] as Control
	_bind_loc(ad_rd["title"] as Label, "ad_title")
	var ad_vb: VBoxContainer = ad_rd["body"] as VBoxContainer

	ad_overlay_label = Label.new()
	_bind_loc(ad_overlay_label, "ad_loading")
	ad_overlay_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ad_overlay_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	ad_overlay_label.size_flags_vertical = Control.SIZE_EXPAND_FILL
	ad_overlay_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_slat_label(ad_overlay_label, 20, Color("24323A"), Color("F6FAFC"), 4, "display")
	ad_vb.add_child(ad_overlay_label)

	var e_rd: Dictionary = _make_rolling_door_modal(
		system_layer, "ErrorScreen",
		0.065, 0.26, 0.935, 0.74,
		Loc.t("error_title"), Color("FFA294"), 23,
		54.0, 26.0, 24, 66, 36, 12,
		Palette.UI_CORAL
	)
	error_screen = e_rd["root"] as Control
	_bind_loc(e_rd["title"] as Label, "error_title")
	var e_vb: VBoxContainer = e_rd["body"] as VBoxContainer

	var e_sp1 := Control.new()
	e_sp1.size_flags_vertical = Control.SIZE_EXPAND_FILL
	e_vb.add_child(e_sp1)

	var e_box := PanelContainer.new()
	e_box.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.95, 0.97, 0.98, 0.92), Color("8F6A64"), 3, 16, 2))
	e_vb.add_child(e_box)

	error_msg_label = Label.new()
	error_msg_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	error_msg_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	error_msg_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_style_label(error_msg_label, 16, Color("232E35"), "medium")
	e_box.add_child(error_msg_label)

	var e_sp2 := Control.new()
	e_sp2.size_flags_vertical = Control.SIZE_EXPAND_FILL
	e_vb.add_child(e_sp2)

	var e_retry := _make_button(Loc.t("error_retry"), Palette.UI_AMBER, Palette.UI_ESPRESSO, Vector2(0, 52), 18)
	_bind_loc(e_retry, "error_retry")
	e_retry.pressed.connect(func() -> void:
		if SaveManager.retry_load():
			error_screen.visible = false
			_sync_initial_state()
	)
	e_vb.add_child(e_retry)

	var e_new := _make_button(Loc.t("error_new"), Palette.UI_CORAL, Palette.FLOUR_WHITE, Vector2(0, 52), 18)
	_bind_loc(e_new, "error_new")
	e_new.pressed.connect(func() -> void:
		SaveManager.reset_to_new_game()
		error_screen.visible = false
		_sync_initial_state()
	)
	e_vb.add_child(e_new)


func _make_debug_btn(txt: String, bg: Color, _ink: Color, min_h: float = 34.0, fsz: int = 12) -> Button:
	var b := Button.new()
	b.text = txt
	b.flat = true
	b.custom_minimum_size = Vector2(0.0, min_h)
	b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", Palette.font_display())
	b.add_theme_font_size_override("font_size", fsz)
	_attach_tire_tread(b, bg, true, fsz, 8.0, 4.0)
	return b


func _build_debug_panel() -> void:
	debug_panel = PanelContainer.new()
	debug_panel.name = "DebugPanel"
	debug_panel.anchor_left = 0.025
	debug_panel.anchor_right = 0.975
	debug_panel.anchor_top = 0.068
	debug_panel.anchor_bottom = 0.506
	debug_panel.mouse_filter = Control.MOUSE_FILTER_STOP
	debug_panel.visible = false
	var sb := StyleBoxEmpty.new()
	debug_panel.add_theme_stylebox_override("panel", sb)
	system_layer.add_child(debug_panel)

	var door_bg := RollingDoorBackdrop.new()
	door_bg.name = "DebugRollingDoorBackdrop"
	door_bg.hood_h = 46.0
	door_bg.bar_h = 18.0
	door_bg.accent_stripe = Palette.UI_AMBER
	door_bg.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	debug_panel.add_child(door_bg)

	var inner_root := Control.new()
	inner_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	inner_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	debug_panel.add_child(inner_root)

	# Header di dalam Kotak Gulungan Atas Rolling Door
	var hdr_margin := MarginContainer.new()
	hdr_margin.anchor_left = 0.0
	hdr_margin.anchor_top = 0.0
	hdr_margin.anchor_right = 1.0
	hdr_margin.anchor_bottom = 0.0
	hdr_margin.offset_top = 2.0
	hdr_margin.offset_bottom = 39.0
	hdr_margin.add_theme_constant_override("margin_left", 16)
	hdr_margin.add_theme_constant_override("margin_right", 16)
	hdr_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_root.add_child(hdr_margin)

	var hdr := HBoxContainer.new()
	hdr.add_theme_constant_override("separation", 6)
	hdr.alignment = BoxContainer.ALIGNMENT_CENTER
	hdr_margin.add_child(hdr)

	var title_l := Label.new()
	title_l.text = "DEBUG [F1]"
	title_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_style_hood_title(title_l, 18, Color("FFD25A"), HORIZONTAL_ALIGNMENT_LEFT)
	hdr.add_child(title_l)

	_debug_inf_btn = _make_debug_btn("∞ Waktu: ON", Palette.UI_EMERALD, Palette.FLOUR_WHITE, 30.0, 13)
	_debug_inf_btn.custom_minimum_size = Vector2(124.0, 30.0)
	_debug_inf_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	_debug_inf_btn.pressed.connect(func() -> void:
		set_debug_infinite_time(not _debug_infinite_active)
		debug_infinite_time_changed.emit(_debug_infinite_active)
	)
	hdr.add_child(_debug_inf_btn)

	var norm_btn := _make_debug_btn(Loc.t("dbg_normal"), Palette.UI_CORAL, Palette.FLOUR_WHITE, 30.0, 13)
	_bind_loc(norm_btn, "dbg_normal")
	norm_btn.custom_minimum_size = Vector2(78.0, 30.0)
	norm_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	norm_btn.pressed.connect(func() -> void:
		set_debug_infinite_time(false)
		debug_panel.visible = false
		debug_reset_normal_requested.emit()
	)
	hdr.add_child(norm_btn)

	var close_btn := _make_debug_btn(Loc.t("close"), Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, 30.0, 13)
	_bind_loc(close_btn, "close")
	close_btn.custom_minimum_size = Vector2(70.0, 30.0)
	close_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	close_btn.pressed.connect(func() -> void: debug_panel.visible = false)
	hdr.add_child(close_btn)

	var body_margin := MarginContainer.new()
	body_margin.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	body_margin.add_theme_constant_override("margin_left", 18)
	body_margin.add_theme_constant_override("margin_right", 18)
	body_margin.add_theme_constant_override("margin_top", 53)
	body_margin.add_theme_constant_override("margin_bottom", 22)
	body_margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	inner_root.add_child(body_margin)

	var root_vb := VBoxContainer.new()
	root_vb.add_theme_constant_override("separation", 5)
	body_margin.add_child(root_vb)

	var scroll := ScrollContainer.new()
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root_vb.add_child(scroll)

	var list_vb := VBoxContainer.new()
	list_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list_vb.add_theme_constant_override("separation", 6)
	scroll.add_child(list_vb)

	# Quick stage jump for current regular vehicle
	var st_lbl := Label.new()
	_bind_loc(st_lbl, "dbg_stage_hdr")
	_style_slat_label(st_lbl, 13, Color("26343D"), Color("F6FAFC"), 3, "bold")
	list_vb.add_child(st_lbl)

	var st_hb := HBoxContainer.new()
	st_hb.add_theme_constant_override("separation", 6)
	list_vb.add_child(st_hb)
	for pair: Array in [[1, "dbg_st1"], [2, "dbg_st2"], [3, "dbg_st3"]]:
		var s_idx: int = int(pair[0])
		var s_key: String = str(pair[1])
		var sb_btn := _make_debug_btn(Loc.t(s_key), Palette.UI_AMBER, Palette.UI_ESPRESSO, 33.0, 14)
		_bind_loc(sb_btn, s_key)
		sb_btn.pressed.connect(func() -> void:
			_debug_set_status("%s → %d" % [_last_debug_vehicle_id, s_idx])
			debug_spawn_requested.emit(_last_debug_vehicle_id, s_idx)
		)
		st_hb.add_child(sb_btn)

	# Special absurd vehicles (2 minigames each!)
	var sp_lbl := Label.new()
	_bind_loc(sp_lbl, "dbg_spec_hdr")
	_style_slat_label(sp_lbl, 13, Color("8C560B"), Color("FFFDF6"), 3, "bold")
	list_vb.add_child(sp_lbl)

	var specials: Array[Array] = [
		["V08", "dbg_v08", "dbg_v08_1", "dbg_v08_2"],
		["V09", "dbg_v09", "dbg_v09_1", "dbg_v09_2"],
		["V10", "dbg_v10", "dbg_v10_1", "dbg_v10_2"],
		["V11", "dbg_v11", "dbg_v11_1", "dbg_v11_2"],
		["V12", "dbg_v12", "dbg_v12_1", "dbg_v12_2"],
		["V13", "dbg_v13", "dbg_v13_1", "dbg_v13_2"],
		["V14", "dbg_v14", "dbg_v14_1", "dbg_v14_2"],
		["V15", "dbg_v15", "dbg_v15_1", "dbg_v15_2"],
		["V16", "dbg_v16", "dbg_v16_1", "dbg_v16_2"],
		["V17", "dbg_v17", "dbg_v17_1", "dbg_v17_2"],
	]
	for sp: Array in specials:
		var vid: String = str(sp[0])
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 6)
		list_vb.add_child(row)

		var nm := Label.new()
		_bind_loc(nm, str(sp[1]))
		nm.custom_minimum_size = Vector2(118.0, 0.0)
		_style_slat_label(nm, 14, Color("202B33"), Color("F6FAFC"), 3, "bold")
		row.add_child(nm)

		var b1_key: String = str(sp[2])
		var b1 := _make_debug_btn(Loc.t(b1_key), Palette.UI_EMERALD, Palette.FLOUR_WHITE, 33.0, 14)
		_bind_loc(b1, b1_key)
		b1.pressed.connect(func() -> void:
			_debug_set_status("%s → %s" % [vid, Loc.t(b1_key)])
			debug_spawn_requested.emit(vid, 1)
		)
		row.add_child(b1)

		var b2_key: String = str(sp[3])
		var b2 := _make_debug_btn(Loc.t(b2_key), Palette.TENT_BLUE, Palette.FLOUR_WHITE, 33.0, 14)
		_bind_loc(b2, b2_key)
		b2.pressed.connect(func() -> void:
			_debug_set_status("%s → %s" % [vid, Loc.t(b2_key)])
			debug_spawn_requested.emit(vid, 2)
		)
		row.add_child(b2)

	# Regular vehicles
	var reg_lbl := Label.new()
	_bind_loc(reg_lbl, "dbg_reg_hdr")
	_style_slat_label(reg_lbl, 13, Color("26343D"), Color("F6FAFC"), 3, "bold")
	list_vb.add_child(reg_lbl)

	var reg_grid := GridContainer.new()
	reg_grid.columns = 2
	reg_grid.add_theme_constant_override("h_separation", 6)
	reg_grid.add_theme_constant_override("v_separation", 5)
	list_vb.add_child(reg_grid)

	var regulars: Array[Array] = [
		["V01", "dbg_v01"],
		["V02", "dbg_v02"],
		["V03", "dbg_v03"],
		["V04", "dbg_v04"],
		["V05", "dbg_v05"],
		["V06", "dbg_v06"],
		["V07", "dbg_v07"],
	]
	for rg: Array in regulars:
		var vid: String = str(rg[0])
		var rg_key: String = str(rg[1])
		var rb := _make_debug_btn(Loc.t(rg_key), Palette.UI_SAND_BTN, Palette.UI_ESPRESSO, 33.0, 14)
		_bind_loc(rb, rg_key)
		rb.pressed.connect(func() -> void:
			_last_debug_vehicle_id = vid
			_debug_set_status("Spawn %s" % Loc.t(rg_key))
			debug_spawn_requested.emit(vid, 0)
		)
		reg_grid.add_child(rb)

	_debug_status_lbl = Label.new()
	_bind_loc(_debug_status_lbl, "dbg_hint")
	_debug_status_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_style_slat_label(_debug_status_lbl, 12, Color("2B3A43"), Color("F6FAFC"), 3, "bold")
	root_vb.add_child(_debug_status_lbl)


func toggle_debug_panel() -> void:
	if debug_panel == null:
		return
	var opening: bool = not debug_panel.visible
	debug_panel.visible = opening
	if opening:
		debug_panel.move_to_front()
		if not _debug_infinite_active:
			set_debug_infinite_time(true)
			debug_infinite_time_changed.emit(true)


func set_debug_infinite_time(enabled: bool) -> void:
	_debug_infinite_active = enabled
	if _debug_inf_btn != null:
		_debug_inf_btn.text = Loc.t("dbg_inf_on") if enabled else Loc.t("dbg_inf_off")
		_apply_button_palette(
			_debug_inf_btn,
			Palette.UI_EMERALD if enabled else Palette.UI_SAND_BTN,
			Palette.UI_EMERALD_DARK if enabled else Palette.UI_SAND_LIP,
			Color("8BF0B5") if enabled else Palette.FLOUR_WHITE
		)
	_last_timer_sec = -1
	if timer_label != null and enabled:
		timer_label.text = "∞"
		timer_label.add_theme_color_override("font_color", Color("136F3A"))


func _debug_set_status(msg: String) -> void:
	if _debug_status_lbl != null:
		_debug_status_lbl.text = msg


func _connect_signals() -> void:
	if get_viewport() != null and not get_viewport().size_changed.is_connected(_apply_safe_area_if_changed):
		get_viewport().size_changed.connect(_apply_safe_area_if_changed)

	if GameManager != null:
		GameManager.money_changed.connect(_on_money_changed)
		GameManager.reputation_changed.connect(_on_reputation_changed)
		GameManager.day_started.connect(_on_day_started)
		GameManager.upgrade_purchased.connect(func(_id: String, _lvl: int) -> void: _refresh_shop_ui())
		GameManager.cosmetic_changed.connect(func(_c: String, _i: String) -> void:
			_refresh_shop_ui()
			_refresh_menu_status()
		)
		GameManager.iap_state_changed.connect(func() -> void:
			_refresh_shop_ui()
			_refresh_menu_status()
		)
		GameManager.settings_changed.connect(_refresh_settings_ui)
		GameManager.language_changed.connect(func(_c: String) -> void: apply_language())
		GameManager.quality_settings_applied.connect(_on_quality_settings_applied)

	if SaveManager != null:
		SaveManager.save_load_failed.connect(show_fatal_error)
		if SaveManager.has_corrupt_load_error:
			show_fatal_error(SaveManager.last_error_message)

	if AdsManager != null:
		AdsManager.ad_simulation_started.connect(func(_k: String, label: String) -> void:
			ad_overlay_label.text = label
			ad_overlay.visible = true
			if AudioManager != null:
				AudioManager.set_music_mode("ad")
		)
		AdsManager.ad_simulation_finished.connect(func() -> void:
			ad_overlay.visible = false
		)


func _sync_initial_state() -> void:
	if GameManager == null:
		return
	_on_money_changed(GameManager.get_money())
	_on_reputation_changed(GameManager.current_reputation)
	_on_day_started(GameManager.get_current_day())
	_refresh_menu_status()
	_shop_dirty = true
	_refresh_settings_ui()
	apply_language()
	_sync_workbench_viewport_state()


func apply_language() -> void:
	for entry: Dictionary in _loc_entries:
		var ctrl: Control = entry["node"] as Control
		var key: String = str(entry["key"])
		if ctrl == null:
			continue
		if ctrl is Label:
			(ctrl as Label).text = Loc.t(key)
		elif ctrl is Button:
			(ctrl as Button).text = Loc.t(key)
	if menu_lang_btn != null:
		menu_lang_btn.text = "EN / ID" if Loc.is_en() else "ID / EN"
	if _lang_toggle != null:
		_lang_toggle.text = Loc.t("lang_btn_id")
	if _quality_opt != null and _quality_opt.item_count >= 4:
		_quality_opt.set_item_text(0, Loc.t("quality_auto"))
		_quality_opt.set_item_text(1, Loc.t("quality_low"))
		_quality_opt.set_item_text(2, Loc.t("quality_medium"))
		_quality_opt.set_item_text(3, Loc.t("quality_high"))
	if shop_tabs != null and shop_tabs.get_tab_count() >= 3:
		shop_tabs.set_tab_title(0, Loc.t("shop_tab_tools"))
		shop_tabs.set_tab_title(1, Loc.t("shop_tab_decor"))
		shop_tabs.set_tab_title(2, Loc.t("shop_tab_iap"))
	if GameManager != null:
		_on_day_started(GameManager.get_current_day())
		_on_money_changed(GameManager.get_money())
		for cat: String in _cosmetic_cat_buttons.keys():
			var meta: Dictionary = GameManager.COSMETIC_CATEGORY_META[cat] as Dictionary
			(_cosmetic_cat_buttons[cat] as Button).text = Loc.cosmetic_cat_meta(cat, "short", str(meta["short"]))
		for cat: String in _cosmetic_sec_labels.keys():
			var meta: Dictionary = GameManager.COSMETIC_CATEGORY_META[cat] as Dictionary
			(_cosmetic_sec_labels[cat] as Label).text = Loc.cosmetic_cat_meta(cat, "title", str(meta["title"]))
	if shop_close_btn != null:
		shop_close_btn.text = Loc.t("main_menu") if _shop_is_post_day else Loc.t("back")
	if shop_next_day_btn != null and GameManager != null:
		shop_next_day_btn.text = Loc.tf("start_day_fmt", [GameManager.get_current_day()]) if _shop_is_post_day else Loc.t("start_next_day")
	if recap_modal != null and recap_modal.visible:
		_refresh_recap_text()
	_refresh_menu_status()
	_refresh_settings_ui()
	_shop_dirty = true
	_refresh_shop_ui()
	set_debug_infinite_time(_debug_infinite_active)
	if turbo_btn != null:
		var prev_cd: int = maxi(0, _last_turbo_cd)
		var prev_ready: bool = _last_turbo_ready
		_last_turbo_cd = -1
		update_turbo_button(float(prev_cd), (not prev_ready and prev_cd <= 0))


func _on_quality_settings_applied(scale_3d: float, _msaa_mode: Viewport.MSAA) -> void:
	if workbench_subviewport != null:
		workbench_subviewport.msaa_3d = Viewport.MSAA_DISABLED
		workbench_subviewport.scaling_3d_scale = scale_3d


func _sync_workbench_viewport_state() -> void:
	if workbench_subviewport == null or workbench_3d == null:
		return
	var hud_visible: bool = hud_root != null and hud_root.visible
	var blocked_by_modal: bool = not _modal_stack.is_empty()
	if not hud_visible or blocked_by_modal:
		workbench_subviewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		workbench_3d.set_process(false)
		if special_workbench_3d != null:
			special_workbench_3d.set_process(false)
	elif _special_minigame_active:
		workbench_subviewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		workbench_3d.set_process(false)
		if special_workbench_3d != null:
			special_workbench_3d.set_process(true)
	elif _last_stage_idx >= 1 and _last_stage_idx <= 3:
		workbench_subviewport.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
		workbench_3d.set_process(true)
		if special_workbench_3d != null:
			special_workbench_3d.set_process(false)
	else:
		workbench_3d.set_process(false)
		if special_workbench_3d != null:
			special_workbench_3d.set_process(false)
		workbench_subviewport.render_target_update_mode = SubViewport.UPDATE_ONCE


func _ensure_shop_modal_built() -> void:
	if _shop_built:
		return
	_shop_built = true
	_build_shop_modal()
	_shop_dirty = true


func _on_shop_tab_changed(tab_idx: int) -> void:
	if tab_idx == 1:
		_ensure_cosmetic_cat_built(_active_cosmetic_cat)
		_refresh_shop_ui()


func _ensure_cosmetic_cat_built(cat: String) -> void:
	if not _shop_built or bool(_cosmetic_cat_built.get(cat, false)):
		return
	if not _cosmetic_cat_containers.has(cat):
		return
	_cosmetic_cat_built[cat] = true
	var cat_box: Control = _cosmetic_cat_containers[cat]
	var meta: Dictionary = GameManager.COSMETIC_CATEGORY_META[cat] as Dictionary

	var sec_pad := Control.new()
	sec_pad.custom_minimum_size = Vector2(0, 2)
	cat_box.add_child(sec_pad)

	var sec_lbl := Label.new()
	sec_lbl.text = Loc.cosmetic_cat_meta(cat, "title", str(meta["title"]))
	_style_slat_label(sec_lbl, 17, Color("24323A"), Color("F6FAFC"), 4, "display")
	cat_box.add_child(sec_lbl)
	_cosmetic_sec_labels[cat] = sec_lbl

	var entries: Array = GameManager.COSMETICS_CONFIG[cat] as Array
	for entry_v: Variant in entries:
		var entry: Dictionary = entry_v as Dictionary
		var item_id: String = str(entry["id"])
		var row_card := PanelContainer.new()
		row_card.add_theme_stylebox_override("panel", _make_door_plate_style(Color(0.95, 0.97, 0.98, 0.92), Color("5C707B"), 3, 10, 2))
		cat_box.add_child(row_card)

		var row_hb := HBoxContainer.new()
		row_hb.add_theme_constant_override("separation", 10)
		row_card.add_child(row_hb)

		var swatch_a := Color(str(entry.get("swatch_a", "C99A62")))
		var swatch_b := Color(str(entry.get("swatch_b", "8C4A1E")))
		var swatch_badge := _make_swatch_badge(swatch_a, swatch_b, Loc.cosmetic_cat_meta(cat, "badge", str(meta["badge"])))
		row_hb.add_child(swatch_badge)

		var info_vb := VBoxContainer.new()
		info_vb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		info_vb.alignment = BoxContainer.ALIGNMENT_CENTER
		info_vb.add_theme_constant_override("separation", 3)
		row_hb.add_child(info_vb)

		var name_l := Label.new()
		name_l.text = Loc.cosmetic_name(item_id, str(entry["name"]))
		name_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(name_l, 16, Color("232E35"), "display")
		info_vb.add_child(name_l)

		var bonus_tag: String = str(entry.get("bonus_tag", ""))
		var perk_lbl: Label = null
		if not bonus_tag.is_empty():
			var perk_pill := PanelContainer.new()
			perk_pill.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
			perk_pill.add_theme_stylebox_override("panel", _make_inset_style(Palette.UI_SAGE_TINT, 2, 3, Color("8EB89B")))
			info_vb.add_child(perk_pill)
			perk_lbl = Label.new()
			perk_lbl.text = Loc.tf("shop_bonus_fmt", [Loc.cosmetic_bonus(item_id, bonus_tag)])
			_style_label(perk_lbl, 13, Palette.UI_EMERALD_DARK, "display")
			perk_pill.add_child(perk_lbl)

		var desc_l := Label.new()
		desc_l.text = Loc.cosmetic_desc(item_id, str(entry["desc"]))
		desc_l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		_style_label(desc_l, 14, Color("4D606B"), "medium")
		info_vb.add_child(desc_l)

		var act_b := _make_button(Loc.t("equip"), Palette.UI_EMERALD, Palette.FLOUR_WHITE, Vector2(124, 48), 15)
		act_b.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		act_b.pressed.connect(_on_cosmetic_pressed.bind(cat, item_id))
		row_hb.add_child(act_b)

		_cosmetic_rows[item_id] = {
			"cat": cat,
			"btn": act_b,
			"name": name_l,
			"desc": desc_l,
			"perk": perk_lbl,
			"bonus_raw": bonus_tag,
			"swatch_tag": swatch_badge.get_meta("tag_label", null),
			"price": int(entry["price"]),
			"palette": "emerald",
		}


func _refresh_menu_status() -> void:
	if GameManager == null or menu_status_label == null:
		return
	var tent_id: String = GameManager.get_equipped_cosmetic("tent")
	var tent_entry: Dictionary = GameManager.get_cosmetic_entry("tent", tent_id)
	var tent_name: String = Loc.cosmetic_name(tent_id, str(tent_entry.get("name", "Terpal Biru")))
	var owned_cnt: int = GameManager.get_unlocked_cosmetic_count()
	var total_cnt: int = GameManager.get_total_cosmetic_count()
	menu_status_label.text = Loc.tf("menu_status_fmt", [tent_name, owned_cnt, total_cnt])
	menu_sultan_badge.visible = GameManager.is_ads_removed()


func _apply_safe_area_if_changed() -> void:
	if safe_margin_top == null or get_viewport() == null:
		return
	var safe: Rect2i = DisplayServer.get_display_safe_area()
	var win: Vector2i = DisplayServer.window_get_size()
	if safe == _last_safe_rect and win == _last_win_size:
		return
	_last_safe_rect = safe
	_last_win_size = win

	var m_top: int = 10
	var m_left: int = 14
	var m_right: int = 14
	if win.x > 0 and win.y > 0 and safe.size.x > 0 and safe.size.y > 0:
		var vp_rect: Vector2 = get_viewport().get_visible_rect().size
		var scale_x: float = vp_rect.x / float(win.x)
		var scale_y: float = vp_rect.y / float(win.y)
		m_left = maxi(14, int(round(float(safe.position.x) * scale_x)) + 8)
		m_top = maxi(10, int(round(float(safe.position.y) * scale_y)) + 8)
		m_right = maxi(14, int(round(float(win.x - safe.end.x) * scale_x)) + 8)

	safe_margin_top.add_theme_constant_override("margin_left", m_left)
	safe_margin_top.add_theme_constant_override("margin_top", m_top)
	safe_margin_top.add_theme_constant_override("margin_right", m_right)


# --- Public View & Modal Controls ---

func show_loading_curtain(show: bool) -> void:
	loading_overlay.visible = show


func hide_all_patience_bars() -> void:
	for card: PatienceBubble in _patience_cards:
		if card != null:
			card.visible = false


func set_special_minigame_active(active: bool, cfg: Dictionary = {}) -> void:
	_special_minigame_active = active
	if active:
		stage_1.deactivate()
		stage_2.deactivate()
		stage_3.deactivate()
		if workbench_frame != null:
			workbench_frame.visible = true
		if workbench_3d != null:
			workbench_3d.set_active_stage_3d(0)
			if special_workbench_3d != null:
				special_workbench_3d.camera = workbench_3d.camera
		if special_overlay != null:
			special_overlay.setup(cfg)
	else:
		if special_overlay != null:
			special_overlay.deactivate()
		if special_workbench_3d != null:
			special_workbench_3d.hide_all()
		if workbench_frame != null:
			workbench_frame.visible = true
	_sync_workbench_viewport_state()


func show_main_menu() -> void:
	_shop_is_post_day = false
	if _special_minigame_active:
		set_special_minigame_active(false)
	close_all_modals()
	hud_root.visible = false
	main_menu_panel.visible = true
	hide_all_patience_bars()
	_sync_workbench_viewport_state()
	if GameManager != null:
		_on_day_started(GameManager.get_current_day())
		menu_money_label.text = "  " + GameManager.format_rp(GameManager.get_money()) + "  "
		_refresh_menu_status()
	if menu_play_btn != null and menu_play_btn.is_inside_tree():
		menu_play_btn.grab_focus()


func show_gameplay_hud() -> void:
	_shop_is_post_day = false
	if _special_minigame_active:
		set_special_minigame_active(false)
	close_all_modals()
	main_menu_panel.visible = false
	hud_root.visible = true
	_last_timer_sec = -1
	_last_turbo_cd = -1
	_last_stage_idx = -1
	hide_all_patience_bars()
	set_active_stage(0)


func show_fatal_error(reason: String) -> void:
	error_msg_label.text = reason
	error_screen.visible = true


func open_shop(is_post_day: bool) -> void:
	_ensure_shop_modal_built()
	_shop_is_post_day = is_post_day
	_shop_dirty = true
	_push_modal("shop", shop_modal)
	_refresh_shop_ui()
	if shop_close_btn != null:
		shop_close_btn.text = Loc.t("main_menu") if is_post_day else Loc.t("back")
	shop_next_day_btn.visible = is_post_day
	if is_post_day and GameManager != null:
		shop_next_day_btn.text = Loc.tf("start_day_fmt", [GameManager.get_current_day()])
	if shop_tabs != null and shop_tabs.get_tab_count() >= 3:
		shop_tabs.set_tab_title(0, Loc.t("shop_tab_tools"))
		shop_tabs.set_tab_title(1, Loc.t("shop_tab_decor"))
		shop_tabs.set_tab_title(2, Loc.t("shop_tab_iap"))
	shop_visibility_changed.emit(true)


func open_settings() -> void:
	_refresh_settings_ui()
	_push_modal("settings", settings_modal)


func open_credits() -> void:
	_push_modal("credits", credits_modal)
	if credits_close_btn != null and credits_close_btn.is_inside_tree():
		credits_close_btn.grab_focus()


func open_pause() -> void:
	_push_modal("pause", pause_modal)


func open_revive_prompt() -> void:
	_push_modal("revive", revive_modal)


func open_overtime_prompt() -> void:
	_push_modal("overtime", overtime_modal)


func open_daily_recap(day_num: int, earned: int, served: int, is_bankrupt: bool) -> void:
	_recap_day_num = day_num
	_recap_earned = earned
	_recap_served = served
	_recap_bankrupt = is_bankrupt
	_recap_doubled = false
	_refresh_recap_text()
	recap_double_btn.disabled = (earned <= 0)
	recap_double_btn.visible = true
	recap_continue_btn.disabled = false
	sync_tread_button_state(recap_double_btn)
	sync_tread_button_state(recap_continue_btn)
	_push_modal("recap", recap_modal)


func mark_recap_doubled() -> void:
	_recap_doubled = true
	if GameManager != null:
		_recap_earned = GameManager.shift_earned_money
	_refresh_recap_text()


func _refresh_recap_text() -> void:
	if recap_title_label != null:
		recap_title_label.text = Loc.tf("recap_title_bankrupt_fmt" if _recap_bankrupt else "recap_title_fmt", [_recap_day_num])
	if recap_served_label != null:
		recap_served_label.text = Loc.tf("recap_served_fmt", [_recap_served])
	if recap_earned_label != null and GameManager != null:
		var money_str: String = GameManager.format_rp(_recap_earned)
		recap_earned_label.text = Loc.tf("recap_double_bonus_fmt", [money_str]) if _recap_doubled else money_str


func open_confirm_exit() -> void:
	_push_modal("confirm_exit", confirm_exit_modal)


func hide_pause_modal() -> void:
	_pop_modal_entry("pause")


func close_top_modal() -> bool:
	if _modal_stack.is_empty():
		return false
	var top_id: String = _modal_stack.pop_back()
	var ctrl: Control = _modal_by_id(top_id)
	if ctrl != null:
		ctrl.visible = false
	if top_id == "pause":
		resume_requested.emit()
	elif top_id == "revive":
		revive_declined.emit()
	elif top_id == "overtime":
		overtime_declined.emit()
	elif top_id == "shop":
		shop_visibility_changed.emit(false)
		if _shop_is_post_day:
			_shop_is_post_day = false
			return_to_menu_requested.emit()
	if _modal_stack.is_empty() and main_menu_panel != null and main_menu_panel.visible and menu_play_btn != null and menu_play_btn.is_inside_tree():
		menu_play_btn.grab_focus()
	_sync_workbench_viewport_state()
	return true


func close_all_modals() -> void:
	var closed_shop: bool = false
	while not _modal_stack.is_empty():
		var top_id: String = _modal_stack.pop_back()
		if top_id == "shop":
			closed_shop = true
		var ctrl: Control = _modal_by_id(top_id)
		if ctrl != null:
			ctrl.visible = false
	if closed_shop:
		shop_visibility_changed.emit(false)
	_sync_workbench_viewport_state()


func has_open_modal() -> bool:
	return not _modal_stack.is_empty()


func get_top_modal_id() -> String:
	return _modal_stack.back() if not _modal_stack.is_empty() else ""


func handle_back_request() -> void:
	if loading_overlay.visible or ad_overlay.visible:
		return
	if error_screen.visible:
		return
	if not _modal_stack.is_empty():
		var top_id: String = get_top_modal_id()
		if top_id == "recap":
			return
		close_top_modal()
		return
	if hud_root.visible:
		if GameManager != null and not GameManager.is_shift_active:
			return_to_menu_requested.emit()
		else:
			pause_requested.emit()
		return
	if OS.has_feature("web"):
		open_settings()
	else:
		open_confirm_exit()


func _push_modal(id: String, ctrl: Control) -> void:
	if id in _modal_stack:
		ctrl.visible = true
		ctrl.move_to_front()
		_sync_workbench_viewport_state()
		return
	_modal_stack.append(id)
	ctrl.visible = true
	ctrl.move_to_front()
	_sync_workbench_viewport_state()


func _pop_modal_entry(id: String) -> void:
	_modal_stack.erase(id)
	var ctrl: Control = _modal_by_id(id)
	if ctrl != null:
		ctrl.visible = false
	_sync_workbench_viewport_state()


func _modal_by_id(id: String) -> Control:
	match id:
		"shop": return shop_modal
		"settings": return settings_modal
		"credits": return credits_modal
		"pause": return pause_modal
		"revive": return revive_modal
		"overtime": return overtime_modal
		"recap": return recap_modal
		"confirm_exit": return confirm_exit_modal
	return null


func _confirm_quit_app() -> void:
	if SaveManager != null:
		SaveManager.save_now()
	get_tree().quit()


# --- HUD State Updates ---

func update_shift_timer(seconds_left: float) -> void:
	if _debug_infinite_active:
		if timer_label != null and timer_label.text != "∞":
			timer_label.text = "∞"
			timer_label.add_theme_color_override("font_color", Color("136F3A"))
		return
	var sec_int: int = maxi(0, int(ceil(seconds_left)))
	if sec_int == _last_timer_sec:
		return
	_last_timer_sec = sec_int
	var mins: int = sec_int / 60
	var secs: int = sec_int % 60
	timer_label.text = "%02d:%02d" % [mins, secs]
	timer_label.add_theme_color_override("font_color", Color("B8251E") if sec_int <= 10 else Color("1D2126"))


func update_turbo_button(cooldown_left: float, is_busy: bool) -> void:
	var cd_int: int = maxi(0, int(ceil(cooldown_left)))
	var ready_now: bool = cd_int <= 0 and not is_busy
	if cd_int == _last_turbo_cd and ready_now == _last_turbo_ready:
		return
	_last_turbo_cd = cd_int
	_last_turbo_ready = ready_now
	if ready_now:
		turbo_btn.disabled = false
		turbo_btn.text = Loc.t("hud_turbo_ready")
	elif cd_int > 0:
		turbo_btn.disabled = true
		turbo_btn.text = Loc.tf("hud_turbo_cd_fmt", [cd_int])
	else:
		turbo_btn.disabled = true
		turbo_btn.text = Loc.t("hud_turbo_busy")
	sync_tread_button_state(turbo_btn)


func set_active_stage(stage_idx: int) -> void:
	_last_stage_idx = stage_idx
	if workbench_frame != null and workbench_3d != null:
		workbench_frame.visible = true
		workbench_3d.set_active_stage_3d(stage_idx)
	if stage_idx != 1:
		stage_1.deactivate()
	if stage_idx != 2:
		stage_2.deactivate()
	if stage_idx != 3:
		stage_3.deactivate()
	_sync_workbench_viewport_state()


func update_patience_bars(vehicles: Array[Vehicle3D], camera: Camera3D, time_sec: float) -> void:
	if not hud_root.visible or camera == null:
		return
	var vp_w: float = get_viewport().get_visible_rect().size.x if get_viewport() != null else 540.0
	for i: int in 3:
		var card: PatienceBubble = _patience_cards[i]
		var v: Vehicle3D = vehicles[i] if i < vehicles.size() else null
		if v == null or not v.is_active_in_queue or v.is_departing:
			if card.visible:
				card.visible = false
			continue

		var screen_pos: Vector2 = camera.unproject_position(v.get_label_world_pos())
		var qx: float = roundf(screen_pos.x * 2.0) * 0.5
		var qy: float = roundf(screen_pos.y * 2.0) * 0.5
		var clamped_x: float = clampf(qx - card.size.x * 0.5, 4.0, maxf(4.0, vp_w - card.size.x - 4.0))
		var clamped_y: float = clampf(qy - 16.0, 68.0, 470.0)
		var target_pos := Vector2(clamped_x, clamped_y)
		if not card.visible:
			card.visible = true
		if not card.position.is_equal_approx(target_pos):
			card.position = target_pos

		var ratio: float = v.get_patience_ratio()
		card.update_state(v.vehicle_id, "", ratio, i == 0, time_sec)

		if v.vehicle_id == "V05" and ratio < 0.30:
			var blink_alpha: float = 0.45 if int(floor(time_sec * 8.0)) % 2 == 0 else 1.0
			if not is_equal_approx(card.modulate.a, blink_alpha):
				card.modulate.a = blink_alpha
		elif card.modulate.a != 1.0:
			card.modulate.a = 1.0


func spawn_floating_text(text: String, world_pos: Vector3, camera: Camera3D, color: Color = Palette.UI_ESPRESSO) -> void:
	if camera == null or _floating_pool.is_empty():
		return
	var lbl: Label = _floating_pool[_floating_cursor % _floating_pool.size()]
	_floating_cursor = (_floating_cursor + 1) % _floating_pool.size()
	var sp: Vector2 = camera.unproject_position(world_pos)
	lbl.text = text
	lbl.add_theme_color_override("font_color", color)
	lbl.position = Vector2(roundf(sp.x) - lbl.size.x * 0.5, roundf(sp.y) - 28.0)
	lbl.modulate.a = 1.0
	lbl.visible = true

	var tw: Tween = lbl.create_tween().set_parallel(true)
	tw.tween_property(lbl, "position:y", lbl.position.y - 46.0, 0.7).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_property(lbl, "modulate:a", 0.0, 0.7)
	tw.chain().tween_callback(func() -> void: lbl.visible = false)


# --- Signal Callbacks & Refresh ---

func _on_money_changed(new_amount: int) -> void:
	var txt: String = GameManager.format_rp(new_amount)
	money_label.text = txt
	menu_money_label.text = "  " + txt + "  "
	if shop_money_label != null:
		shop_money_label.text = "  " + txt + "  "
	_shop_dirty = true


func _on_reputation_changed(new_rep: int) -> void:
	var parts: Array[String] = []
	for i: int in GameManager.MAX_REPUTATION:
		parts.append(HEART_FULL if i < new_rep else HEART_EMPTY)
	stars_label.text = " ".join(parts)


func _on_day_started(day_num: int) -> void:
	day_hud_label.text = Loc.tf("day_fmt", [day_num])
	menu_day_label.text = "  " + Loc.tf("day_fmt", [day_num]) + "  "


func _refresh_shop_ui() -> void:
	if GameManager == null:
		return
	_refresh_menu_status()
	if not _shop_built or shop_modal == null or not shop_modal.visible:
		_shop_dirty = true
		return
	_shop_dirty = false

	var cur_money: int = GameManager.get_money()
	var money_txt: String = "  " + GameManager.format_rp(cur_money) + "  "
	if shop_money_label.text != money_txt:
		shop_money_label.text = money_txt

	for upg_id: String in _upgrade_rows.keys():
		var row: Dictionary = _upgrade_rows[upg_id] as Dictionary
		var cfg: Dictionary = GameManager.UPGRADES_CONFIG[upg_id] as Dictionary
		var lvl: int = GameManager.get_upgrade_level(upg_id)
		var cost: int = GameManager.get_upgrade_cost(upg_id)
		var name_l: Label = row["name"] as Label
		var desc_l: Label = row["desc"] as Label
		var lvl_l: Label = row["lvl_label"] as Label
		var badge_val: Label = row["badge_val"] as Label
		var lvl_bar: ProgressBar = row["lvl_bar"] as ProgressBar
		var btn: Button = row["btn"] as Button
		var nm: String = Loc.upgrade_name(upg_id, str(cfg["name"]))
		if name_l.text != nm:
			name_l.text = nm
		var ds: String = Loc.upgrade_desc(upg_id, str(cfg["desc"]))
		if desc_l.text != ds:
			desc_l.text = ds
		var lv_str: String = "Lv. %d / %d" % [lvl, GameManager.MAX_UPGRADE_LEVEL]
		if lvl_l.text != lv_str:
			lvl_l.text = lv_str
		var bv_str: String = str(lvl)
		if badge_val.text != bv_str:
			badge_val.text = bv_str
		if lvl_bar.value != float(lvl):
			lvl_bar.value = float(lvl)
		var want_txt: String = Loc.t("maxed") if lvl >= GameManager.MAX_UPGRADE_LEVEL else GameManager.format_rp(cost)
		var want_dis: bool = (lvl >= GameManager.MAX_UPGRADE_LEVEL) or (cur_money < cost)
		if btn.text != want_txt:
			btn.text = want_txt
		if btn.disabled != want_dis:
			btn.disabled = want_dis
		sync_tread_button_state(btn)

	if _cosmetic_progress_label != null and _cosmetic_progress_bar != null:
		var owned_c: int = GameManager.get_unlocked_cosmetic_count()
		var total_c: int = GameManager.get_total_cosmetic_count()
		var prog_str: String = Loc.tf("shop_collection_fmt", [owned_c, total_c])
		if _cosmetic_progress_label.text != prog_str:
			_cosmetic_progress_label.text = prog_str
		_cosmetic_progress_bar.max_value = float(total_c)
		if _cosmetic_progress_bar.value != float(owned_c):
			_cosmetic_progress_bar.value = float(owned_c)

	for item_id: String in _cosmetic_rows.keys():
		var row: Dictionary = _cosmetic_rows[item_id] as Dictionary
		var cat: String = str(row["cat"])
		var btn: Button = row["btn"] as Button
		var c_entry: Dictionary = GameManager.get_cosmetic_entry(cat, item_id)
		var c_meta: Dictionary = GameManager.COSMETIC_CATEGORY_META[cat] as Dictionary
		var c_name_l: Label = row.get("name", null) as Label
		var c_desc_l: Label = row.get("desc", null) as Label
		var c_perk_l: Label = row.get("perk", null) as Label
		var c_tag_l: Label = row.get("swatch_tag", null) as Label
		if c_name_l != null:
			c_name_l.text = Loc.cosmetic_name(item_id, str(c_entry.get("name", item_id)))
		if c_desc_l != null:
			c_desc_l.text = Loc.cosmetic_desc(item_id, str(c_entry.get("desc", "")))
		if c_perk_l != null:
			var raw_bonus: String = str(row.get("bonus_raw", ""))
			c_perk_l.text = Loc.tf("shop_bonus_fmt", [Loc.cosmetic_bonus(item_id, raw_bonus)])
		if c_tag_l != null:
			c_tag_l.text = Loc.cosmetic_cat_meta(cat, "badge", str(c_meta["badge"]))
		var unlocked: bool = GameManager.is_cosmetic_unlocked(item_id)
		var equipped: bool = GameManager.get_equipped_cosmetic(cat) == item_id
		var want_txt: String
		var want_dis: bool
		var want_pal: String
		if equipped:
			want_txt = Loc.t("equipped")
			want_dis = true
			want_pal = "emerald"
		elif unlocked:
			want_txt = Loc.t("equip")
			want_dis = false
			want_pal = "emerald"
		else:
			var price: int = int(row.get("price", _cosmetic_price(cat, item_id)))
			want_txt = GameManager.format_rp(price)
			want_dis = cur_money < price
			want_pal = "amber"

		if btn.text != want_txt:
			btn.text = want_txt
		if btn.disabled != want_dis:
			btn.disabled = want_dis
		sync_tread_button_state(btn)
		if str(row.get("palette", "")) != want_pal:
			row["palette"] = want_pal
			if want_pal == "emerald":
				_apply_button_palette(btn, Palette.UI_EMERALD, Palette.UI_EMERALD_DARK, Palette.FLOUR_WHITE)
			else:
				_apply_button_palette(btn, Palette.UI_AMBER, Palette.UI_AMBER_DARK, Palette.UI_ESPRESSO)

	for prod_id: String in _iap_rows.keys():
		var row: Dictionary = _iap_rows[prod_id] as Dictionary
		var btn: Button = row["btn"] as Button
		var owned: bool = (prod_id == "remove_ads" and GameManager.is_ads_removed()) or (prod_id == "sultan_pack" and GameManager.has_sultan_pack())
		var prod: Dictionary = GameManager.IAP_PRODUCTS[prod_id] as Dictionary
		var p_name_l: Label = row.get("name", null) as Label
		var p_desc_l: Label = row.get("desc", null) as Label
		if p_name_l != null:
			p_name_l.text = "%s (%s)" % [Loc.iap_name(prod_id, str(prod["name"])), Loc.price_label(str(prod["price_label"]))]
		if p_desc_l != null:
			p_desc_l.text = Loc.iap_desc(prod_id, str(prod["desc"]))
		var want_txt: String = Loc.t("owned") if owned else Loc.price_label(str(prod["price_label"]))
		if btn.text != want_txt:
			btn.text = want_txt
		if btn.disabled != owned:
			btn.disabled = owned
		sync_tread_button_state(btn)


func _apply_button_palette(btn: Button, bg_col: Color, _lip_col: Color, txt_col: Color) -> void:
	var pal: Dictionary = _tread_palette(bg_col)
	var use_txt: Color = txt_col if (txt_col != Palette.UI_ESPRESSO and txt_col != Palette.UI_MUTED_INK) else (pal["text"] as Color)
	btn.add_theme_color_override("font_color", use_txt)
	btn.add_theme_color_override("font_hover_color", use_txt.lightened(0.08))
	btn.add_theme_color_override("font_pressed_color", use_txt.darkened(0.08))
	btn.add_theme_color_override("font_focus_color", use_txt)
	btn.add_theme_color_override("font_outline_color", pal["outline"] as Color)
	if btn.has_meta("tread_bg"):
		var tread_bg: TireTreadBackdrop = btn.get_meta("tread_bg") as TireTreadBackdrop
		if tread_bg != null:
			tread_bg.accent_col = pal["accent"] as Color
			tread_bg.is_disabled = btn.disabled
			tread_bg.queue_redraw()
			return
	_attach_tire_tread(btn, bg_col, false, 14, 10.0, 6.0)


func _cosmetic_price(cat: String, item_id: String) -> int:
	for entry: Dictionary in (GameManager.COSMETICS_CONFIG[cat] as Array):
		if str(entry["id"]) == item_id:
			return int(entry["price"])
	return 0


func _refresh_settings_ui() -> void:
	if GameManager == null:
		return
	if _music_toggle != null:
		_update_toggle_button_visual(_music_toggle, GameManager.is_music_enabled())
	_update_toggle_button_visual(_sfx_toggle, GameManager.is_sfx_enabled())
	_update_toggle_button_visual(_vib_toggle, GameManager.is_vibration_enabled())
	_update_toggle_button_visual(_motion_toggle, GameManager.is_reduced_motion())
	var preset: String = GameManager.get_quality_preset()
	var presets: Array[String] = ["auto", "low", "medium", "high"]
	var idx: int = presets.find(preset)
	_quality_opt.select(maxi(0, idx))


func _on_buy_upgrade_pressed(upgrade_id: String) -> void:
	if GameManager.buy_upgrade(upgrade_id):
		if AudioManager != null:
			AudioManager.play_sfx("cash_register")
	else:
		if AudioManager != null:
			AudioManager.play_sfx("ui_click", 0.7)


func _on_cosmetic_pressed(cat: String, item_id: String) -> void:
	if GameManager.buy_or_equip_cosmetic(cat, item_id):
		if AudioManager != null:
			AudioManager.play_sfx("cash_register")


func _on_buy_iap_pressed(prod_id: String) -> void:
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	AdsManager.purchase_iap(prod_id)


func _on_recap_double_pressed() -> void:
	if recap_double_btn.disabled or (AdsManager != null and AdsManager.is_busy()):
		return
	recap_double_btn.disabled = true
	sync_tread_button_state(recap_double_btn)
	AdsManager.show_rewarded("double_salary")


func _on_recap_continue_pressed() -> void:
	if recap_continue_btn.disabled or (AdsManager != null and AdsManager.is_busy()):
		return
	recap_continue_btn.disabled = true
	sync_tread_button_state(recap_continue_btn)
	if AudioManager != null:
		AudioManager.play_sfx("ui_click")
	_pop_modal_entry("recap")
	continue_to_shop_requested.emit()
