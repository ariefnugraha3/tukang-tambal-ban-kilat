class_name Palette
extends RefCounted

## Palet warna hangat & material bersama sesuai VISUAL_STYLE_GUIDE.md §5.
## Semua bagian memakai warna verteks (vertex_color_use_as_albedo = true) agar jumlah
## kombinasi shader minimal dan material dibagi pakai ulang di seluruh objek 3D.

const SUN: Color = Color("FFE3A8")
const LAMP: Color = Color("FFAA44")
const BG: Color = Color("F5E6CA")
const FLOUR_WHITE: Color = Color("FFFBF5")
const GOLD_CRUST: Color = Color("D9822B")
const CARAMEL: Color = Color("8C4A1E")
const DARK_BROWN: Color = Color("5A2E12")
const BUTTER: Color = Color("FCE38A")
const CUSTARD: Color = Color("F9D371")
const PINE: Color = Color("C99A62")
const TERRACOTTA: Color = Color("C4693D")
const STRAWBERRY: Color = Color("FFB7B2")
const MINT: Color = Color("B5EAD7")
const LAVENDER: Color = Color("C7CEEA")
const CHEEK: Color = Color("FF9AA2")
const ACCENT_GOLD: Color = Color("F5B301")
const SHADOW_BLOB: Color = Color(75.0 / 255.0, 45.0 / 255.0, 27.0 / 255.0, 0.30)

# Warna bengkel & kendaraan lokal yang tetap dalam spektrum hangat & kontras nilai jelas
const ASPHALT_WARM: Color = Color("59504A")
const SIDEWALK_CREAM: Color = Color("DFCBB0")
const RUBBER_DARK: Color = Color("2B2420")
const RUBBER_HIGHLIGHT: Color = Color("463B35")
const STEEL_GRAY: Color = Color("B5B0A8")
const CHROME_WARM: Color = Color("E5DEC9")
const DENIM_BLUE: Color = Color("4B6D8E")
const SKIN_WARM: Color = Color("F4C29F")

const TENT_BLUE: Color = Color("487EA8")
const TENT_BLUE_ALT: Color = Color("FFFBF5")
const TENT_PECEL_ORANGE: Color = Color("EB8228")
const TENT_PECEL_YELLOW: Color = Color("FCE38A")
const TENT_BAJA_RED: Color = Color("C84337")
const TENT_BAJA_TRIM: Color = Color("D6CFC4")
const TENT_SULTAN_DARK: Color = Color("2A2320")
const TENT_SULTAN_GOLD: Color = Color("F5B301")

const OJOL_GREEN: Color = Color("3BA55D")
const ANGKOT_BLUE: Color = Color("3B9AD9")
const TRUK_YELLOW: Color = Color("F2B632")
const VIP_DARK: Color = Color("332924")
const GLASS_TINT: Color = Color(0.78, 0.88, 0.91, 0.72)

# Warna aksen UI Cozy & Estetik (lembut, hangat, bebas outline kartun kasar)
const UI_EMERALD: Color = Color("5C9A72")
const UI_EMERALD_DARK: Color = Color("3E7350")
const UI_AMBER: Color = Color("E8A444")
const UI_AMBER_DARK: Color = Color("BE7B24")
const UI_CORAL: Color = Color("D66853")
const UI_CORAL_DARK: Color = Color("A84937")
const UI_CREAM_CARD: Color = Color("FAF4E8")
const UI_CREAM_INSET: Color = Color("F0E4CE")
const UI_INSET_BORDER: Color = Color("D8C3A5")
const UI_WALNUT_BORDER: Color = Color("6E4B32")
const UI_SAND_BTN: Color = Color("E7D7BF")
const UI_SAND_LIP: Color = Color("C4AD8E")
const UI_SAGE_TINT: Color = Color("E3EFE6")
const UI_HONEY_TINT: Color = Color("F6E3BE")
const UI_HEADER_RIBBON: Color = Color("E8A444")
const UI_HEADER_BORDER: Color = Color("6E4B32")
const UI_ESPRESSO: Color = Color("3E2718")
const UI_MUTED_INK: Color = Color("7D6049")

static var _cache: Dictionary[String, Material] = {}
static var _font_display: FontFile = null
static var _font_bold: FontFile = null
static var _font_medium: FontFile = null
static var _ui_theme: Theme = null


static func _ensure_fonts() -> void:
	if _font_display != null:
		return
	_font_display = load("res://assets/fonts/Nunito-ExtraBold.ttf") as FontFile
	_font_bold = load("res://assets/fonts/Nunito-Bold.ttf") as FontFile
	_font_medium = load("res://assets/fonts/Nunito-SemiBold.ttf") as FontFile

	_ui_theme = Theme.new()
	if _font_bold != null:
		_ui_theme.default_font = _font_bold
	_ui_theme.default_font_size = 15


static func font_display() -> Font:
	_ensure_fonts()
	return _font_display if _font_display != null else ThemeDB.fallback_font


static func font_bold() -> Font:
	_ensure_fonts()
	return _font_bold if _font_bold != null else ThemeDB.fallback_font


static func font_medium() -> Font:
	_ensure_fonts()
	return _font_medium if _font_medium != null else ThemeDB.fallback_font


static func ui_theme() -> Theme:
	_ensure_fonts()
	return _ui_theme


static func _make_standard(rough: float, metal: float, emis: Color = Color.BLACK) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_PER_PIXEL
	m.albedo_color = Color.WHITE
	m.roughness = rough
	m.metallic = metal
	m.metallic_specular = 0.5
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_LAMBERT
	m.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.emission_enabled = emis != Color.BLACK
	if m.emission_enabled:
		m.emission = emis
		m.emission_energy_multiplier = 0.85
	return m


static func _make_unshaded_alpha() -> StandardMaterial3D:
	# Kaca tipis dan bayangan palsu memakai material unshaded transparan (cepat & bebas shader glitch).
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color.WHITE
	m.cull_mode = BaseMaterial3D.CULL_BACK
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.no_depth_test = false
	return m


static func mat_matte() -> StandardMaterial3D:
	if not _cache.has("matte"):
		_cache["matte"] = _make_standard(0.85, 0.0)
	return _cache["matte"] as StandardMaterial3D


static func mat_soft() -> StandardMaterial3D:
	if not _cache.has("soft"):
		_cache["soft"] = _make_standard(0.90, 0.0)
	return _cache["soft"] as StandardMaterial3D


static func mat_metal() -> StandardMaterial3D:
	if not _cache.has("metal"):
		_cache["metal"] = _make_standard(0.45, 0.45)
	return _cache["metal"] as StandardMaterial3D


static func mat_lamp() -> StandardMaterial3D:
	if not _cache.has("lamp"):
		_cache["lamp"] = _make_standard(0.85, 0.0, LAMP)
	return _cache["lamp"] as StandardMaterial3D


static func mat_unshaded_alpha() -> StandardMaterial3D:
	if not _cache.has("unshaded_alpha"):
		_cache["unshaded_alpha"] = _make_unshaded_alpha()
	return _cache["unshaded_alpha"] as StandardMaterial3D


static func get_all_shared_materials() -> Array[Material]:
	return [
		mat_matte(),
		mat_soft(),
		mat_metal(),
		mat_lamp(),
		mat_unshaded_alpha(),
	]
