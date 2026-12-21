class_name CosmeticIcon
extends Control

## CosmeticIcon: Ikon vektor prosedural untuk seluruh 30 item kosmetik bengkel
## agar bentuk dan warna ikon sesuai dengan model 3D aslinya di WorkshopScene3D.

const INK: Color = Color("262B30")
const INK_SOFT: Color = Color("424A52")
const NIGHT_BG: Color = Color("25303D")

var item_id: String = "":
	set(v):
		item_id = v
		queue_redraw()

var cat: String = "":
	set(v):
		cat = v
		queue_redraw()

var col_a: Color = Color("487EA8")
var col_b: Color = Color("3B6A8F")


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(48, 40)


func is_night_backdrop() -> bool:
	return cat == "lamp" or item_id == "sign_neon"


func _draw() -> void:
	var w: float = size.x
	var h: float = size.y
	if w <= 4.0 or h <= 4.0:
		return

	if is_night_backdrop():
		var bg_sb := StyleBoxFlat.new()
		bg_sb.bg_color = NIGHT_BG
		bg_sb.set_corner_radius_all(2)
		draw_style_box(bg_sb, Rect2(0.0, 0.0, w, h))

	# Ruang gambar virtual 48 x 40 agar proporsi seragam di semua ukuran layar
	var sc: float = minf(w / 48.0, h / 40.0)
	var ox: float = (w - 48.0 * sc) * 0.5
	var oy: float = (h - 40.0 * sc) * 0.5
	draw_set_transform(Vector2(ox, oy), 0.0, Vector2(sc, sc))

	match cat:
		"tent":
			_draw_tent()
		"sign":
			_draw_sign()
		"outfit":
			_draw_outfit()
		"pet":
			_draw_pet()
		"decor":
			_draw_decor()
		"lamp":
			_draw_lamp()
		_:
			_draw_fallback()

	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- Helper Geometri ---

func _poly_fill_outline(pts: PackedVector2Array, fill_col: Color, outline_col: Color = INK, outline_w: float = 1.2) -> void:
	draw_colored_polygon(pts, fill_col)
	var closed := PackedVector2Array(pts)
	closed.append(pts[0])
	draw_polyline(closed, outline_col, outline_w, true)


func _rect_fill_outline(r: Rect2, fill_col: Color, outline_col: Color = INK, outline_w: float = 1.1) -> void:
	draw_rect(r, fill_col)
	draw_rect(r, outline_col, false, outline_w)


func _draw_crown(cx: float, base_y: float, cw: float, ch: float, fill_col: Color = Palette.ACCENT_GOLD) -> void:
	var hw: float = cw * 0.5
	var pts := PackedVector2Array([
		Vector2(cx - hw, base_y),
		Vector2(cx - hw, base_y - ch * 0.72),
		Vector2(cx - hw * 0.42, base_y - ch * 0.35),
		Vector2(cx, base_y - ch),
		Vector2(cx + hw * 0.42, base_y - ch * 0.35),
		Vector2(cx + hw, base_y - ch * 0.72),
		Vector2(cx + hw, base_y),
	])
	_poly_fill_outline(pts, fill_col, INK, 1.0)


func _draw_trophy_cup(cx: float, base_y: float, sc: float = 1.0) -> void:
	# Alas kayu gelap
	_rect_fill_outline(Rect2(cx - 5.5 * sc, base_y - 3.0 * sc, 11.0 * sc, 3.0 * sc), Palette.DARK_BROWN, INK, 0.9)
	# Tangkai
	draw_rect(Rect2(cx - 1.6 * sc, base_y - 6.5 * sc, 3.2 * sc, 3.8 * sc), Palette.ACCENT_GOLD)
	# Pegangan samping
	draw_arc(Vector2(cx - 4.8 * sc, base_y - 10.2 * sc), 2.5 * sc, PI * 0.55, PI * 1.45, 8, Palette.ACCENT_GOLD, 1.4 * sc, true)
	draw_arc(Vector2(cx + 4.8 * sc, base_y - 10.2 * sc), 2.5 * sc, -PI * 0.45, PI * 0.45, 8, Palette.ACCENT_GOLD, 1.4 * sc, true)
	# Mangkuk piala emas
	var cup := PackedVector2Array([
		Vector2(cx - 5.2 * sc, base_y - 13.8 * sc),
		Vector2(cx + 5.2 * sc, base_y - 13.8 * sc),
		Vector2(cx + 3.4 * sc, base_y - 6.5 * sc),
		Vector2(cx - 3.4 * sc, base_y - 6.5 * sc),
	])
	_poly_fill_outline(cup, Palette.ACCENT_GOLD, INK, 1.0)
	# Kilap putih tipis
	draw_line(Vector2(cx - 2.6 * sc, base_y - 12.2 * sc), Vector2(cx - 1.8 * sc, base_y - 8.2 * sc), Color(1, 1, 1, 0.65), 1.0 * sc, true)


func _draw_none_badge() -> void:
	draw_circle(Vector2(24.0, 20.0), 12.5, Color("EFE8DB"))
	draw_arc(Vector2(24.0, 20.0), 12.5, 0.0, TAU, 24, Color("A8967B"), 2.0, true)
	draw_line(Vector2(15.2, 28.8), Vector2(32.8, 11.2), Color("B06D5E"), 2.6, true)


func _draw_fallback() -> void:
	_rect_fill_outline(Rect2(6.0, 6.0, 17.0, 28.0), col_a)
	_rect_fill_outline(Rect2(25.0, 6.0, 17.0, 28.0), col_b)


# --- 1. ATAP & KANOPI (7 item) ---

func _draw_tent() -> void:
	var main_c: Color = Palette.TENT_BLUE
	var rib_c: Color = Color("3B6A8F")
	var trim_c: Color = Palette.CARAMEL
	var val_c: Color = Color("3B6A8F")
	var is_retro: bool = false
	var is_racing: bool = false
	var has_crown: bool = false
	var has_trophy: bool = false

	match item_id:
		"tent_emerald":
			main_c = Palette.TENT_EMERALD
			rib_c = Palette.TENT_EMERALD_ALT
			trim_c = Palette.PINE
			val_c = Color("3E7350")
		"tent_pecel":
			main_c = Palette.TENT_PECEL_ORANGE
			rib_c = Palette.TENT_PECEL_YELLOW
			trim_c = Palette.GOLD_CRUST
			val_c = Palette.TENT_PECEL_YELLOW
		"tent_baja":
			main_c = Palette.TENT_BAJA_RED
			rib_c = Color("A3352B")
			trim_c = Palette.STEEL_GRAY
			val_c = Palette.STEEL_GRAY
		"tent_retro":
			main_c = Palette.TENT_RETRO_MINT
			rib_c = Palette.TENT_RETRO_CORAL
			trim_c = Palette.FLOUR_WHITE
			val_c = Palette.TENT_RETRO_CORAL
			is_retro = true
		"tent_sultan":
			main_c = Palette.TENT_SULTAN_DARK
			rib_c = Palette.TENT_SULTAN_GOLD
			trim_c = Palette.ACCENT_GOLD
			val_c = Palette.ACCENT_GOLD
			has_crown = true
		"tent_balap":
			main_c = Palette.TENT_BALAP_RED
			rib_c = Color("9A2620")
			trim_c = Palette.TENT_BALAP_CREAM
			val_c = Palette.ACCENT_GOLD
			is_racing = true
			has_trophy = true

	var y_top: float = 13.0 if (has_crown or has_trophy) else 10.0
	var y_mid: float = y_top + 15.0

	# Bayangan tiang tipis di bawah atap supaya jelas ini atap/kanopi bengkel
	draw_rect(Rect2(7.0, y_mid + 6.0, 3.0, 8.0), Color("8E7A65"))
	draw_rect(Rect2(38.0, y_mid + 6.0, 3.0, 8.0), Color("8E7A65"))

	# Badan trapesium atap miring
	var roof_pts := PackedVector2Array([
		Vector2(9.0, y_top),
		Vector2(39.0, y_top),
		Vector2(44.5, y_mid),
		Vector2(3.5, y_mid),
	])
	draw_colored_polygon(roof_pts, main_c)

	# 7 garis belang/rusuk mengikuti perspektif miring atap
	for i: int in 7:
		var t: float = (float(i) + 0.5) / 7.0
		var r_col: Color = rib_c
		if is_retro:
			var m3: int = i % 3
			r_col = Palette.TENT_RETRO_CORAL if m3 == 0 else (Palette.FLOUR_WHITE if m3 == 1 else Palette.CUSTARD)
		elif is_racing:
			if i == 2 or i == 4:
				r_col = Palette.TENT_BALAP_CREAM
			elif i == 3:
				r_col = Palette.ACCENT_GOLD
		var half_w_top: float = 1.05 if item_id == "tent_sultan" else 1.55
		var half_w_bot: float = 1.40 if item_id == "tent_sultan" else 2.00
		var x_top: float = lerpf(9.0, 39.0, t)
		var x_bot: float = lerpf(3.5, 44.5, t)
		var stripe := PackedVector2Array([
			Vector2(x_top - half_w_top, y_top + 0.6),
			Vector2(x_top + half_w_top, y_top + 0.6),
			Vector2(x_bot + half_w_bot, y_mid - 0.5),
			Vector2(x_bot - half_w_bot, y_mid - 0.5),
		])
		draw_colored_polygon(stripe, r_col)

	var closed_roof := PackedVector2Array(roof_pts)
	closed_roof.append(roof_pts[0])
	draw_polyline(closed_roof, INK, 1.3, true)

	# Lis depan & valance bawah
	_rect_fill_outline(Rect2(3.0, y_mid, 42.0, 4.2), trim_c, INK, 1.1)
	_rect_fill_outline(Rect2(3.5, y_mid + 4.2, 41.0, 3.0), val_c, INK, 1.0)

	# Ornamen mahkota / piala mini
	if has_crown:
		_draw_crown(24.0, y_top + 1.0, 15.0, 10.5, Palette.ACCENT_GOLD)
	elif has_trophy:
		_draw_trophy_cup(24.0, y_top + 1.5, 0.85)


# --- 2. PLANG BAN BEKAS (4 item) ---

func _draw_sign() -> void:
	var c := Vector2(24.0, 22.0 if item_id == "sign_sultan" else 20.5)
	var r_out: float = 14.0 if item_id == "sign_sultan" else 15.2
	var r_hole: float = 6.2 if item_id == "sign_sultan" else 6.6

	var rubber_c: Color = Color("2A2523")
	var face_c: Color = Color("38312E")
	match item_id:
		"sign_retro":
			rubber_c = Color("2B2624")
			face_c = Color("354A61")
		"sign_neon":
			rubber_c = Color("221E1C")
			face_c = Color("322824")
		"sign_sultan":
			rubber_c = Color("1D1A18")
			face_c = Color("2A2421")

	# Aura neon untuk Ban Neon
	if item_id == "sign_neon":
		draw_circle(c, r_out + 2.8, Color(1.0, 0.67, 0.27, 0.28))

	# Gerigi alur ban di tepi luar
	for i: int in 12:
		var ang: float = float(i) * TAU / 12.0
		var p := c + Vector2(cos(ang), sin(ang)) * (r_out + 0.2)
		draw_circle(p, 2.1, rubber_c)

	# Badan ban luar
	draw_circle(c, r_out, rubber_c)
	draw_arc(c, r_out, 0.0, TAU, 28, INK, 1.2, true)
	draw_circle(c, r_out - 2.6, face_c)

	# Cincin dekorasi khas tiap varian
	match item_id:
		"sign_wood":
			# Garis cat putih tangan khas TAMBAL BAN pinggir jalan
			for deg: float in [-132.0, -90.0, -48.0, 48.0, 90.0, 132.0]:
				var a: float = deg_to_rad(deg)
				draw_arc(c, r_out - 4.7, a - 0.20, a + 0.20, 6, Color("F7F4EC"), 2.0, true)
		"sign_retro":
			# Garis whitewall + 4 paku krom
			draw_arc(c, r_out - 4.2, 0.0, TAU, 24, Palette.FLOUR_WHITE, 2.5, true)
			for k: int in 4:
				var a: float = PI * 0.25 + float(k) * PI * 0.5
				draw_circle(c + Vector2(cos(a), sin(a)) * (r_out - 4.2), 1.4, Palette.CHROME_WARM)
		"sign_neon":
			# Cincin neon amber menyala + 2 bohlam samping
			draw_arc(c, r_out - 4.6, 0.0, TAU, 24, Color(1.0, 0.67, 0.27, 0.45), 4.6, true)
			draw_arc(c, r_out - 4.6, 0.0, TAU, 24, Palette.LAMP, 2.3, true)
			for sx: float in [-1.0, 1.0]:
				var lp := Vector2(c.x + sx * (r_out + 2.4), c.y)
				draw_circle(lp, 3.6, Color(1.0, 0.67, 0.27, 0.35))
				draw_circle(lp, 2.0, Palette.LAMP)
		"sign_sultan":
			# Velg emas + bintang/bulatan emas + mahkota mini di atas ban
			draw_arc(c, r_out - 4.3, 0.0, TAU, 24, Palette.ACCENT_GOLD, 2.5, true)
			for sx: float in [-1.0, 1.0]:
				var sp := Vector2(c.x + sx * (r_out + 1.8), c.y)
				draw_circle(sp, 2.1, Palette.ACCENT_GOLD)
				draw_arc(sp, 2.1, 0.0, TAU, 10, INK, 0.8, true)
			_draw_crown(c.x, c.y - r_out + 1.8, 13.0, 8.2, Palette.ACCENT_GOLD)

	# Lubang tengah ban
	draw_circle(c, r_hole, NIGHT_BG if item_id == "sign_neon" else Color("EEF3F6"))
	draw_arc(c, r_hole, 0.0, TAU, 20, INK, 1.2, true)


# --- 3. SERAGAM & TOPI MEKANIK (5 item) ---

func _draw_outfit() -> void:
	var shirt_c: Color = Palette.TENT_PECEL_ORANGE
	var apron_c: Color = Palette.CARAMEL
	var pocket_c: Color = Palette.GOLD_CRUST
	var cap_c: Color = Palette.TENT_BLUE
	var visor_c: Color = Palette.ACCENT_GOLD
	var has_headset: bool = false
	var has_crown: bool = false
	var gold_wrench: bool = false

	match item_id:
		"outfit_denim":
			shirt_c = Palette.DENIM_BLUE
			apron_c = Palette.DARK_BROWN
			pocket_c = Palette.PINE
			cap_c = Palette.TENT_BAJA_RED
			visor_c = Palette.FLOUR_WHITE
		"outfit_ojol":
			shirt_c = Palette.OJOL_GREEN
			apron_c = Palette.RUBBER_DARK
			pocket_c = Palette.BUTTER
			cap_c = Palette.OJOL_GREEN
			visor_c = Palette.BUTTER
		"outfit_racing":
			shirt_c = Palette.TENT_BALAP_RED
			apron_c = Palette.TENT_BALAP_CREAM
			pocket_c = Palette.ACCENT_GOLD
			cap_c = Palette.TENT_BALAP_RED
			visor_c = Palette.TENT_BALAP_CREAM
			has_headset = true
			gold_wrench = true
		"outfit_sultan":
			shirt_c = Palette.TENT_SULTAN_DARK
			apron_c = Palette.FLOUR_WHITE
			pocket_c = Palette.ACCENT_GOLD
			cap_c = Palette.TENT_SULTAN_DARK
			visor_c = Palette.ACCENT_GOLD
			has_crown = true
			gold_wrench = true

	var cx: float = 21.5

	# Baju / Bahu chibi
	var torso := PackedVector2Array([
		Vector2(cx - 12.0, 38.0),
		Vector2(cx - 10.5, 25.0),
		Vector2(cx + 10.5, 25.0),
		Vector2(cx + 12.0, 38.0),
	])
	_poly_fill_outline(torso, shirt_c, INK, 1.2)

	# Apron / rompi bagian depan
	_rect_fill_outline(Rect2(cx - 6.0, 26.2, 12.0, 11.8), apron_c, INK, 1.0)
	# Saku / aksen dada
	_rect_fill_outline(Rect2(cx - 3.6, 29.8, 7.2, 4.6), pocket_c, INK, 0.9)

	# Kepala chibi
	draw_circle(Vector2(cx, 17.5), 7.8, Color("F6D3B3"))
	draw_arc(Vector2(cx, 17.5), 7.8, 0.0, TAU, 20, INK, 1.1, true)
	# Mata dot kecil
	draw_circle(Vector2(cx - 2.6, 18.8), 1.1, INK)
	draw_circle(Vector2(cx + 2.6, 18.8), 1.1, INK)

	# Topi mekanik + visor
	draw_arc(Vector2(cx, 14.5), 8.2, PI, TAU, 18, cap_c, 6.2, false)
	var cap_pts := PackedVector2Array([
		Vector2(cx - 8.2, 14.8),
		Vector2(cx - 6.8, 8.8),
		Vector2(cx, 7.2),
		Vector2(cx + 6.8, 8.8),
		Vector2(cx + 8.2, 14.8),
	])
	_poly_fill_outline(cap_pts, cap_c, INK, 1.1)
	_rect_fill_outline(Rect2(cx - 4.0, 13.4, 12.5, 2.8), visor_c, INK, 1.0)

	# Headset kru pitstop / Mahkota juragan
	if has_headset:
		draw_circle(Vector2(cx - 8.0, 18.0), 2.3, Color("2B3238"))
		draw_line(Vector2(cx - 6.8, 20.0), Vector2(cx - 2.0, 21.6), Color("2B3238"), 1.3, true)
	if has_crown:
		_draw_crown(cx, 8.5, 11.5, 7.5, Palette.ACCENT_GOLD)

	# Kunci pas di sisi kanan karakter
	var wc: Color = Palette.ACCENT_GOLD if gold_wrench else Palette.CHROME_WARM
	draw_line(Vector2(38.0, 35.0), Vector2(39.2, 18.5), INK, 5.2, true)
	draw_line(Vector2(38.0, 35.0), Vector2(39.2, 18.5), wc, 3.0, true)
	draw_circle(Vector2(39.4, 16.0), 4.0, wc)
	draw_arc(Vector2(39.4, 16.0), 4.0, 0.0, TAU, 14, INK, 1.1, true)
	draw_rect(Rect2(38.0, 11.8, 2.8, 4.4), Color("F2F6F8"))


# --- 4. HEWAN PELIHARAAN (5 item) ---

func _draw_pet() -> void:
	match item_id:
		"pet_none":
			_draw_none_badge()
		"pet_cat_oyen":
			# Ekor melingkar custard di sisi kanan
			draw_arc(Vector2(33.0, 24.0), 7.0, -0.7, 2.1, 14, INK, 6.2, true)
			draw_arc(Vector2(33.0, 24.0), 7.0, -0.7, 2.1, 14, Palette.CUSTARD, 4.0, true)
			# Badan kucing oren tidur melingkar
			var body := PackedVector2Array()
			for i: int in 20:
				var a: float = float(i) * TAU / 20.0
				body.append(Vector2(25.0 + cos(a) * 13.5, 26.5 + sin(a) * 8.5))
			_poly_fill_outline(body, Color("D9822B"), INK, 1.2)
			# Garis belang halus
			draw_line(Vector2(25.0, 18.8), Vector2(26.5, 24.0), Color("B05E17"), 2.0, true)
			draw_line(Vector2(30.5, 19.8), Vector2(31.5, 25.0), Color("B05E17"), 2.0, true)
			# Telinga segitiga
			_poly_fill_outline(PackedVector2Array([Vector2(10.5, 18.5), Vector2(9.2, 9.8), Vector2(15.6, 15.0)]), Palette.TERRACOTTA, INK, 1.0)
			_poly_fill_outline(PackedVector2Array([Vector2(18.0, 15.0), Vector2(23.5, 9.8), Vector2(23.0, 18.5)]), Palette.TERRACOTTA, INK, 1.0)
			# Kepala bulat
			draw_circle(Vector2(16.5, 21.5), 8.2, Color("E3963E"))
			draw_arc(Vector2(16.5, 21.5), 8.2, 0.0, TAU, 20, INK, 1.2, true)
			# Mata merem tidur ("u u") + hidung pink
			draw_arc(Vector2(13.5, 22.0), 1.9, 0.2, PI - 0.2, 8, INK, 1.3, true)
			draw_arc(Vector2(19.3, 22.0), 1.9, 0.2, PI - 0.2, 8, INK, 1.3, true)
			draw_circle(Vector2(16.4, 24.5), 1.3, Palette.CHEEK)
			# Simbol tidur "Z" kecil
			draw_line(Vector2(31.0, 11.0), Vector2(35.0, 11.0), Color("5B7482"), 1.3, true)
			draw_line(Vector2(35.0, 11.0), Vector2(31.0, 15.0), Color("5B7482"), 1.3, true)
			draw_line(Vector2(31.0, 15.0), Vector2(35.0, 15.0), Color("5B7482"), 1.3, true)
		"pet_rooster":
			# Kaki kuning
			draw_line(Vector2(21.0, 30.0), Vector2(21.0, 36.5), Palette.ACCENT_GOLD, 2.2, true)
			draw_line(Vector2(27.0, 30.0), Vector2(27.0, 36.5), Palette.ACCENT_GOLD, 2.2, true)
			draw_line(Vector2(18.5, 36.5), Vector2(22.5, 36.5), Palette.ACCENT_GOLD, 1.8, true)
			draw_line(Vector2(25.0, 36.5), Vector2(29.0, 36.5), Palette.ACCENT_GOLD, 1.8, true)
			# Ekor melengkung caramel di kanan
			_poly_fill_outline(PackedVector2Array([
				Vector2(29.0, 23.0), Vector2(36.0, 13.5), Vector2(40.5, 16.5), Vector2(37.0, 26.5), Vector2(30.5, 28.0)
			]), Palette.CARAMEL, INK, 1.1)
			# Badan putih ayam jago
			var body := PackedVector2Array()
			for i: int in 18:
				var a: float = float(i) * TAU / 18.0
				body.append(Vector2(23.5 + cos(a) * 10.5, 25.0 + sin(a) * 7.8))
			_poly_fill_outline(body, Palette.FLOUR_WHITE, INK, 1.2)
			# Paruh emas
			_poly_fill_outline(PackedVector2Array([
				Vector2(11.8, 13.8), Vector2(5.5, 16.0), Vector2(11.8, 18.2)
			]), Palette.ACCENT_GOLD, INK, 1.0)
			# Jengger merah atas
			draw_circle(Vector2(15.2, 8.2), 3.0, Palette.TENT_BAJA_RED)
			draw_circle(Vector2(18.5, 6.8), 3.2, Palette.TENT_BAJA_RED)
			draw_circle(Vector2(21.5, 8.8), 2.5, Palette.TENT_BAJA_RED)
			# Kepala putih
			draw_circle(Vector2(17.5, 15.8), 6.8, Palette.FLOUR_WHITE)
			draw_arc(Vector2(17.5, 15.8), 6.8, 0.0, TAU, 18, INK, 1.2, true)
			# Jengger bawah (gelambir) & mata
			draw_circle(Vector2(12.8, 19.6), 2.2, Palette.TENT_BAJA_RED)
			draw_circle(Vector2(15.5, 14.8), 1.3, INK)
		"pet_shiba":
			# Ekor melambai di kanan
			_poly_fill_outline(PackedVector2Array([
				Vector2(31.5, 27.0), Vector2(39.0, 18.5), Vector2(42.0, 21.0), Vector2(35.5, 31.0)
			]), Palette.SHIBA_TAN, INK, 1.1)
			draw_circle(Vector2(40.2, 19.6), 2.6, Palette.FLOUR_WHITE)
			# Badan duduk shiba
			var torso := PackedVector2Array([
				Vector2(14.0, 36.5), Vector2(15.5, 23.0), Vector2(31.5, 23.0), Vector2(33.5, 36.5)
			])
			_poly_fill_outline(torso, Palette.SHIBA_TAN, INK, 1.2)
			draw_circle(Vector2(23.5, 30.5), 5.6, Palette.FLOUR_WHITE)
			# Kalung merah & lonceng emas
			_rect_fill_outline(Rect2(16.0, 21.2, 15.0, 3.0), Palette.TENT_BAJA_RED, INK, 0.9)
			draw_circle(Vector2(23.5, 25.0), 2.4, Palette.ACCENT_GOLD)
			draw_arc(Vector2(23.5, 25.0), 2.4, 0.0, TAU, 10, INK, 0.8, true)
			# Telinga runcing
			_poly_fill_outline(PackedVector2Array([Vector2(14.5, 13.0), Vector2(13.5, 4.5), Vector2(20.0, 10.0)]), Palette.SHIBA_TAN, INK, 1.1)
			_poly_fill_outline(PackedVector2Array([Vector2(27.0, 10.0), Vector2(33.5, 4.5), Vector2(32.5, 13.0)]), Palette.SHIBA_TAN, INK, 1.1)
			# Kepala bulat + pipi putih
			draw_circle(Vector2(23.5, 15.2), 8.8, Palette.SHIBA_TAN)
			draw_arc(Vector2(23.5, 15.2), 8.8, 0.0, TAU, 22, INK, 1.2, true)
			draw_circle(Vector2(23.5, 18.0), 5.2, Palette.FLOUR_WHITE)
			draw_circle(Vector2(19.8, 13.8), 1.4, INK)
			draw_circle(Vector2(27.2, 13.8), 1.4, INK)
			draw_circle(Vector2(23.5, 16.5), 1.8, Palette.DARK_BROWN)
		"pet_parrot":
			# Tangkringan kayu T-bar
			draw_line(Vector2(24.0, 26.5), Vector2(24.0, 36.5), Palette.DARK_BROWN, 2.8, true)
			draw_line(Vector2(16.0, 36.5), Vector2(32.0, 36.5), Palette.CARAMEL, 3.0, true)
			draw_line(Vector2(13.0, 26.5), Vector2(35.0, 26.5), Palette.PINE, 3.0, true)
			# Ekor biru memanjang ke bawah
			_poly_fill_outline(PackedVector2Array([
				Vector2(27.0, 24.0), Vector2(34.5, 34.5), Vector2(30.5, 35.8), Vector2(24.5, 25.0)
			]), Palette.TENT_BLUE, INK, 1.0)
			# Jambul merah atas
			_poly_fill_outline(PackedVector2Array([
				Vector2(18.5, 6.5), Vector2(22.5, 2.8), Vector2(26.5, 6.8)
			]), Palette.TENT_BAJA_RED, INK, 0.9)
			# Badan teal
			var body := PackedVector2Array()
			for i: int in 18:
				var a: float = float(i) * TAU / 18.0
				body.append(Vector2(23.0 + cos(a) * 7.8, 18.5 + sin(a) * 9.5))
			_poly_fill_outline(body, Palette.PARROT_TEAL, INK, 1.2)
			# Perut kuning mentega & sayap koral
			draw_circle(Vector2(20.5, 20.5), 4.8, Palette.BUTTER)
			_poly_fill_outline(PackedVector2Array([
				Vector2(24.5, 14.5), Vector2(31.8, 18.0), Vector2(30.0, 24.5), Vector2(24.0, 23.0)
			]), Palette.TENT_RETRO_CORAL, INK, 1.0)
			# Paruh emas melengkung & mata
			_poly_fill_outline(PackedVector2Array([
				Vector2(16.0, 10.2), Vector2(10.0, 12.2), Vector2(12.2, 16.0), Vector2(16.5, 14.0)
			]), Palette.ACCENT_GOLD, INK, 1.0)
			draw_circle(Vector2(19.0, 11.2), 1.4, INK)


# --- 5. DEKORASI BENGKEL & TROTOAR (5 item) ---

func _draw_decor() -> void:
	match item_id:
		"decor_none":
			_draw_none_badge()
		"decor_pennant":
			# Tali melengkung atas
			var rope := PackedVector2Array()
			var flag_cols: Array[Color] = [
				Palette.TENT_BAJA_RED, Palette.BUTTER, Palette.TENT_BLUE, Palette.TENT_PECEL_ORANGE, Palette.TENT_RETRO_MINT,
			]
			for i: int in 11:
				var t: float = float(i) / 10.0
				rope.append(Vector2(lerpf(3.0, 45.0, t), 10.0 + sin(t * PI) * 5.0))
			draw_polyline(rope, Palette.DARK_BROWN, 2.0, true)
			# 5 bendera segitiga warna-warni
			for i: int in 5:
				var t0: float = 0.04 + float(i) * 0.188
				var t1: float = t0 + 0.165
				var tm: float = (t0 + t1) * 0.5
				var x0: float = lerpf(3.0, 45.0, t0)
				var x1: float = lerpf(3.0, 45.0, t1)
				var xm: float = (x0 + x1) * 0.5
				var y0: float = 10.0 + sin(t0 * PI) * 5.0
				var y1: float = 10.0 + sin(t1 * PI) * 5.0
				var ym: float = 10.0 + sin(tm * PI) * 5.0 + 16.0
				_poly_fill_outline(PackedVector2Array([Vector2(x0, y0), Vector2(x1, y1), Vector2(xm, ym)]), flag_cols[i], INK, 1.1)
		"decor_bensin":
			# Tiang rak kayu kiri & kanan
			draw_rect(Rect2(10.0, 12.0, 2.8, 25.5), Palette.CARAMEL)
			draw_rect(Rect2(35.2, 12.0, 2.8, 25.5), Palette.CARAMEL)
			# Papan judul merah-kuning khas POM eceran
			_rect_fill_outline(Rect2(8.0, 4.0, 32.0, 8.2), Palette.TENT_BAJA_RED, INK, 1.1)
			draw_rect(Rect2(12.0, 6.2, 24.0, 3.6), Palette.BUTTER)
			# 2 papan rak + 6 botol bensin amber berleher putih & tutup merah
			for row_y: float in [22.0, 33.8]:
				_rect_fill_outline(Rect2(9.0, row_y, 30.0, 3.2), Palette.PINE, INK, 1.0)
				for b_i: int in 3:
					var bx: float = 13.0 + float(b_i) * 8.4
					_rect_fill_outline(Rect2(bx, row_y - 6.8, 5.4, 6.8), Palette.BENSIN_AMBER, INK, 0.9)
					draw_rect(Rect2(bx + 1.4, row_y - 9.0, 2.6, 2.2), Palette.FLOUR_WHITE)
					draw_rect(Rect2(bx + 1.1, row_y - 10.4, 3.2, 1.6), Palette.TENT_BAJA_RED)
			# Corong merah mungil di kanan rak
			_poly_fill_outline(PackedVector2Array([
				Vector2(38.0, 15.5), Vector2(44.0, 15.5), Vector2(41.8, 21.0), Vector2(40.2, 21.0)
			]), Palette.TENT_BAJA_RED, INK, 0.9)
		"decor_coffee":
			# Tiang atap gerobak
			draw_rect(Rect2(10.5, 11.5, 2.2, 11.5), Palette.DARK_BROWN)
			draw_rect(Rect2(35.3, 11.5, 2.2, 11.5), Palette.DARK_BROWN)
			# Atap mini belang mint & putih
			var aw := PackedVector2Array([Vector2(6.0, 12.0), Vector2(9.5, 5.0), Vector2(38.5, 5.0), Vector2(42.0, 12.0)])
			_poly_fill_outline(aw, Palette.TENT_RETRO_MINT, INK, 1.1)
			for s_i: int in [14.0, 24.0, 34.0]:
				draw_rect(Rect2(s_i - 2.0, 5.6, 4.0, 5.8), Palette.FLOUR_WHITE)
			# Termos perak (kiri) + toples kerupuk kuning tutup biru (kanan)
			_rect_fill_outline(Rect2(14.5, 15.0, 5.5, 7.6), Palette.CHROME_WARM, INK, 0.9)
			draw_rect(Rect2(15.2, 13.0, 4.1, 2.2), Palette.TENT_BAJA_RED)
			_rect_fill_outline(Rect2(25.5, 15.6, 7.8, 7.0), Palette.CUSTARD, INK, 0.9)
			draw_rect(Rect2(24.8, 13.6, 9.2, 2.2), Palette.TENT_BLUE)
			# Badan gerobak kayu + meja + 2 roda hitam
			_rect_fill_outline(Rect2(9.0, 22.6, 30.0, 10.2), Palette.CARAMEL, INK, 1.1)
			_rect_fill_outline(Rect2(7.5, 21.8, 33.0, 2.6), Palette.PINE, INK, 1.0)
			for wx: float in [15.0, 33.0]:
				draw_circle(Vector2(wx, 34.5), 3.6, Palette.RUBBER_DARK)
				draw_circle(Vector2(wx, 34.5), 1.3, Palette.CHROME_WARM)
		"decor_trophy":
			# Panji merah-emas kembar di kiri & kanan
			for sx: float in [9.0, 39.0]:
				draw_line(Vector2(sx, 7.0), Vector2(sx, 36.0), Palette.DARK_BROWN, 2.0, true)
				draw_circle(Vector2(sx, 6.2), 2.1, Palette.ACCENT_GOLD)
				var bx: float = sx - 5.0 if sx > 24.0 else sx
				_rect_fill_outline(Rect2(bx, 10.0, 5.4, 15.0), Palette.TENT_BALAP_RED, INK, 0.9)
				draw_rect(Rect2(bx + 1.1, 14.5, 3.2, 4.5), Palette.ACCENT_GOLD)
			# Piala emas juara besar di tengah
			_draw_trophy_cup(24.0, 34.5, 1.48)


# --- 6. LAMPU & SUASANA MALAM (4 item, dengan latar biru malam #25303D) ---

func _draw_lamp() -> void:
	match item_id:
		"lamp_default":
			# Tiang besi lengkung klasik + bohlam hangat
			draw_line(Vector2(17.5, 36.5), Vector2(17.5, 11.5), Palette.CARAMEL, 3.2, true)
			draw_arc(Vector2(23.5, 11.5), 6.0, PI, PI * 1.92, 12, Palette.CARAMEL, 3.0, true)
			draw_rect(Rect2(13.0, 34.8, 9.0, 2.6), Color("462511"))
			# Kap lampu + pendar cahaya
			var bp := Vector2(29.8, 15.2)
			draw_circle(bp, 10.2, Color(1.0, 0.72, 0.30, 0.25))
			draw_circle(bp, 6.4, Color(1.0, 0.78, 0.36, 0.45))
			_poly_fill_outline(PackedVector2Array([
				Vector2(bp.x - 6.0, bp.y - 3.0), Vector2(bp.x + 6.0, bp.y - 3.0),
				Vector2(bp.x + 2.5, bp.y - 6.5), Vector2(bp.x - 2.5, bp.y - 6.5)
			]), Palette.CARAMEL, INK, 0.9)
			draw_circle(bp, 3.6, Palette.LAMP)
			draw_circle(bp + Vector2(-0.8, -0.8), 1.4, Palette.FLOUR_WHITE)
		"lamp_string":
			# Kabel gantung melengkung + 5 bohlam kafe menyala
			var wire := PackedVector2Array()
			for i: int in 11:
				var t: float = float(i) / 10.0
				wire.append(Vector2(lerpf(3.0, 45.0, t), 11.0 + sin(t * PI) * 6.5))
			draw_polyline(wire, Color("6B5647"), 2.0, true)
			for i: int in 5:
				var t: float = 0.12 + float(i) * 0.19
				var bx: float = lerpf(3.0, 45.0, t)
				var by: float = 11.0 + sin(t * PI) * 6.5
				draw_line(Vector2(bx, by), Vector2(bx, by + 5.5), Color("6B5647"), 1.3, true)
				draw_circle(Vector2(bx, by + 8.5), 6.2, Color(1.0, 0.72, 0.30, 0.26))
				draw_circle(Vector2(bx, by + 8.5), 3.4, Palette.LAMP)
				draw_circle(Vector2(bx - 0.8, by + 7.6), 1.2, Palette.FLOUR_WHITE)
		"lamp_lantern":
			# Sepasang lampion merah hangat lengkap dengan rumbai emas
			for pos: Vector2 in [Vector2(15.5, 19.0), Vector2(32.5, 17.0)]:
				draw_line(Vector2(pos.x, 3.0), Vector2(pos.x, pos.y - 8.5), Color("C6A25E"), 1.2, true)
				draw_circle(pos, 10.5, Color(0.95, 0.38, 0.28, 0.24))
				draw_circle(pos, 7.6, Palette.LANTERN_RED)
				# Garis rangka bambu lampion
				draw_arc(pos, 7.6, 0.0, TAU, 18, Color("8C241B"), 1.0, true)
				draw_line(Vector2(pos.x, pos.y - 7.4), Vector2(pos.x, pos.y + 7.4), Color("FFD080"), 1.0, true)
				draw_arc(Vector2(pos.x + 1.0, pos.y), 7.6, PI * 0.65, PI * 1.35, 10, Color("FFA36B"), 1.0, true)
				# Tutup kayu atas & bawah + rumbai emas
				draw_rect(Rect2(pos.x - 4.2, pos.y - 9.0, 8.4, 2.2), Palette.DARK_BROWN)
				draw_rect(Rect2(pos.x - 3.8, pos.y + 6.8, 7.6, 2.2), Palette.DARK_BROWN)
				draw_line(Vector2(pos.x, pos.y + 9.0), Vector2(pos.x, pos.y + 14.5), Palette.ACCENT_GOLD, 2.2, true)
		"lamp_spot":
			# Rel lampu sorot showroom perak modern + 3 lampu sorot menyorot ke bawah
			draw_rect(Rect2(4.0, 6.0, 40.0, 2.8), Palette.STEEL_GRAY)
			for sx: float in [11.5, 24.0, 36.5]:
				# Berkas cahaya sorot kerucut hangat
				var cone := PackedVector2Array([
					Vector2(sx - 2.6, 15.5), Vector2(sx + 2.6, 15.5),
					Vector2(sx + 8.5, 36.0), Vector2(sx - 8.5, 36.0),
				])
				draw_colored_polygon(cone, Color(1.0, 0.85, 0.45, 0.24))
				# Tangkai & rumah lampu krom
				draw_rect(Rect2(sx - 1.2, 8.5, 2.4, 3.0), Palette.STEEL_GRAY)
				_poly_fill_outline(PackedVector2Array([
					Vector2(sx - 4.0, 11.2), Vector2(sx + 4.0, 11.2),
					Vector2(sx + 5.2, 16.0), Vector2(sx - 5.2, 16.0),
				]), Palette.CHROME_WARM, INK, 0.9)
				draw_line(Vector2(sx - 4.0, 16.0), Vector2(sx + 4.0, 16.0), Palette.LAMP, 2.6, true)
