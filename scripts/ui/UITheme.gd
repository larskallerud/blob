class_name UITheme
extends RefCounted
## Builds the game's UI theme in code.
## Calm, clean and friendly: the rounded geometric Poppins font, soft white surfaces,
## gentle shadows, softly rounded corners and eased transitions.

## Poppins, bundled with the game (static weights; font() picks the nearest).
const POPPINS := {
	400: "res://assets/fonts/Poppins-Regular.ttf",
	500: "res://assets/fonts/Poppins-Medium.ttf",
	600: "res://assets/fonts/Poppins-SemiBold.ttf",
	700: "res://assets/fonts/Poppins-Bold.ttf",
	800: "res://assets/fonts/Poppins-ExtraBold.ttf",
	900: "res://assets/fonts/Poppins-Black.ttf",
}
## Used automatically for Arabic letters, which Poppins does not have.
const ARABIC_FONT_PATH := "res://assets/fonts/NotoSansArabic.ttf"
## Fonts for scripts Poppins does not have (Arabic + Urdu, Hebrew, Bengali,
## Chinese, Japanese, Korean; Poppins itself has Hindi). They are fallbacks:
## Godot uses them only for letters Poppins lacks.
const FALLBACK_FONTS := [
	"res://assets/fonts/NotoSansArabic.ttf",
	"res://assets/fonts/NotoSansHebrew.ttf",
	"res://assets/fonts/NotoSansDevanagari.ttf",
	"res://assets/fonts/NotoSansBengali.ttf",
	"res://assets/fonts/NotoSansSC.ttf",
	"res://assets/fonts/NotoSansJP.ttf",
	"res://assets/fonts/NotoSansKR.ttf",
]
const SC_INDEX := 4
const JP_INDEX := 5
static var _japanese_first := false

const INK := Color("1c2340")          # main text
const MUTED := Color("6b7390")        # secondary text
const PRIMARY := Color("1f3b73")      # primary button (deep calm blue)
const PRIMARY_HOVER := Color("29498a")
const PRIMARY_PRESSED := Color("172d5a")
const ACCENT := Color("ff7a33")       # the blob's orange, used sparingly
const SURFACE := Color(1, 1, 1, 0.97)
const LINE := Color("e3e6f0")
const GOOD := Color("1f9d5c")
const BAD := Color("d64561")
const GOLD := Color("e8a917")
const SILVER := Color("9aa4b8")
const BRONZE := Color("c27a3e")
const OUTLINE := Color("123a6b")      # dark outline of buttons and panels
## Dimmed backdrop behind panels.
const DIM := Color(0.1, 0.13, 0.22, 0.7)

## Button colours: [top, bottom, 3D edge]
const BLUE := [Color("62c9ff"), Color("1f8be6"), Color("1366b3")]
const GREEN := [Color("9be65f"), Color("43b22f"), Color("2c8420")]
const ORANGE := [Color("ffd25e"), Color("ff9a1f"), Color("c9620a")]
const WHITE := [Color("ffffff"), Color("e3ebf6"), Color("b3c3db")]

static var _font_cache: Dictionary = {}
static var _theme: Theme


## Shared theme instance; assign it to the root Control of every screen.
static func get_theme() -> Theme:
	if _theme == null:
		_theme = build()
	return _theme


static func font(weight: int = 500, tabular: bool = false) -> Font:
	var key := "%d_%s" % [weight, tabular]
	if _font_cache.has(key):
		return _font_cache[key]
	var base: FontFile = load(poppins_path(weight))
	var fv := FontVariation.new()
	fv.base_font = base
	var ts := TextServerManager.get_primary_interface()
	if tabular:
		# Fixed-width digits so running clocks never wobble.
		fv.opentype_features = {ts.name_to_tag("tnum"): 1}
	var fallbacks: Array[Font] = []
	for path: String in FALLBACK_FONTS:
		var f := FontVariation.new()
		f.base_font = load(path)
		f.variation_opentype = {ts.name_to_tag("wght"): weight}
		fallbacks.append(f)
	fv.fallbacks = fallbacks
	if _japanese_first:
		_order_cjk(fv)
	_font_cache[key] = fv
	return fv


## The Poppins file closest to a weight (400 regular … 900 black).
static func poppins_path(weight: int) -> String:
	var best := 400
	for w: int in POPPINS:
		if absi(w - weight) < absi(best - weight):
			best = w
	return POPPINS[best]


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = font(500)
	t.default_font_size = 24
	t.set_color("font_color", "Label", INK)

	# Buttons: chunky glossy pills with a 3D edge (see GameStyleBox)
	_button_type(t, "Button", BLUE)
	_button_type(t, "GreenButton", GREEN)
	_button_type(t, "DailyButton", ORANGE)
	t.set_type_variation("DailyButton", "Button")
	_button_type(t, "SecondaryButton", WHITE)
	t.set_type_variation("GreenButton", "Button")
	t.set_type_variation("SecondaryButton", "Button")
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "Button", Color.WHITE)
		t.set_color(c, "GreenButton", Color.WHITE)
		t.set_color(c, "SecondaryButton", INK)
	t.set_color("font_disabled_color", "Button", Color("eef1f7"))
	for type in ["Button", "GreenButton"]:
		t.set_color("font_outline_color", type, OUTLINE)
		t.set_constant("outline_size", type, 7)
	t.set_constant("outline_size", "SecondaryButton", 0)
	for type in ["Button", "GreenButton", "SecondaryButton", "IconButton", "DailyButton"]:
		t.set_font("font", type, font(800))
	t.set_font_size("font_size", "Button", 25)

	# Round HUD / icon buttons: blue circles
	t.add_type("IconButton")
	t.set_type_variation("IconButton", "Button")
	_button_type(t, "IconButton", BLUE, 5.0)
	t.set_stylebox("focus", "IconButton", StyleBoxEmpty.new())

	# Panels: a light frame around a warm cream inside, dark outline
	t.set_stylebox("panel", "PanelContainer", panel_box())
	# Shop cards
	t.add_type("Card")
	t.set_type_variation("Card", "PanelContainer")
	t.set_stylebox("panel", "Card", card_box(false))
	t.add_type("CardSelected")
	t.set_type_variation("CardSelected", "PanelContainer")
	t.set_stylebox("panel", "CardSelected", card_box(true))

	# Text input (player name)
	var edit := StyleBoxFlat.new()
	edit.bg_color = Color.WHITE
	edit.set_corner_radius_all(16)
	edit.set_border_width_all(3)
	edit.border_color = OUTLINE
	edit.set_content_margin_all(12)
	edit.content_margin_left = 18
	edit.anti_aliasing = true
	t.set_stylebox("normal", "LineEdit", edit)
	var edit_focus := edit.duplicate() as StyleBoxFlat
	edit_focus.border_color = Color("2f8fe8")
	t.set_stylebox("focus", "LineEdit", edit_focus)
	t.set_color("font_color", "LineEdit", INK)
	t.set_color("font_placeholder_color", "LineEdit", MUTED)
	t.set_color("caret_color", "LineEdit", INK)
	t.set_font("font", "LineEdit", font(600))
	t.set_font_size("font_size", "LineEdit", 22)

	# Toggles
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "CheckButton", INK)
	t.set_color("font_disabled_color", "CheckButton", MUTED)
	t.set_font_size("font_size", "CheckButton", 22)
	var empty := StyleBoxEmpty.new()
	empty.content_margin_left = 6
	empty.content_margin_right = 6
	for s in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
		t.set_stylebox(s, "CheckButton", empty)
	var cfocus := StyleBoxFlat.new()
	cfocus.bg_color = Color(0.12, 0.23, 0.45, 0.07)
	cfocus.set_corner_radius_all(12)
	t.set_stylebox("focus", "CheckButton", cfocus)
	t.set_icon("checked", "CheckButton", _toggle_icon(true, false))
	t.set_icon("unchecked", "CheckButton", _toggle_icon(false, false))
	t.set_icon("checked_disabled", "CheckButton", _toggle_icon(true, true))
	t.set_icon("unchecked_disabled", "CheckButton", _toggle_icon(false, true))

	# Sliders: rounded track, filled part in the primary colour, round knob
	var track_box := StyleBoxFlat.new()
	track_box.bg_color = Color("e3e6f0")
	track_box.set_corner_radius_all(6)
	track_box.content_margin_top = 5
	track_box.content_margin_bottom = 5
	var fill_box := track_box.duplicate() as StyleBoxFlat
	fill_box.bg_color = PRIMARY
	t.set_stylebox("slider", "HSlider", track_box)
	t.set_stylebox("grabber_area", "HSlider", fill_box)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill_box)
	t.set_icon("grabber", "HSlider", _knob_icon(PRIMARY))
	t.set_icon("grabber_highlight", "HSlider", _knob_icon(PRIMARY_HOVER))
	t.set_icon("grabber_disabled", "HSlider", _knob_icon(Color("c9cede")))

	# Dropdowns (language picker): white like secondary buttons, with a list below
	# (normal/hover/pressed and the right-to-left "mirrored" variants for Arabic)
	for suffix in ["", "_mirrored"]:
		t.set_stylebox("normal" + suffix, "OptionButton", game_box(WHITE, 5.0, 22.0))
		t.set_stylebox("hover" + suffix, "OptionButton", game_box(_lighter(WHITE), 5.0, 22.0))
		t.set_stylebox("pressed" + suffix, "OptionButton", game_box(WHITE, 0.0, 22.0, 5.0))
	t.set_stylebox("focus", "OptionButton", _focus_box())
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color"]:
		t.set_color(c, "OptionButton", INK)
	t.set_font("font", "OptionButton", font(600))
	t.set_font_size("font_size", "OptionButton", 22)
	t.set_constant("h_separation", "OptionButton", 14)
	t.set_icon("arrow", "OptionButton", _chevron_icon())
	var popup := StyleBoxFlat.new()
	popup.bg_color = Color.WHITE
	popup.set_corner_radius_all(16)
	popup.shadow_color = Color(0.08, 0.1, 0.25, 0.18)
	popup.shadow_size = 18
	popup.shadow_offset = Vector2(0, 6)
	popup.set_content_margin_all(10)
	popup.anti_aliasing = true
	t.set_stylebox("panel", "PopupMenu", popup)
	var item_hover := StyleBoxFlat.new()
	item_hover.bg_color = Color("eef1f8")
	item_hover.set_corner_radius_all(10)
	t.set_stylebox("hover", "PopupMenu", item_hover)
	t.set_font("font", "PopupMenu", font(500))
	t.set_font_size("font_size", "PopupMenu", 22)
	t.set_color("font_color", "PopupMenu", INK)
	t.set_color("font_hover_color", "PopupMenu", INK)
	t.set_constant("v_separation", "PopupMenu", 18)
	t.set_constant("h_separation", "PopupMenu", 14)
	t.set_constant("item_start_padding", "PopupMenu", 12)
	t.set_constant("item_end_padding", "PopupMenu", 18)
	t.set_icon("radio_checked", "PopupMenu", _dot_icon(PRIMARY))
	t.set_icon("radio_unchecked", "PopupMenu", _dot_icon(Color(0, 0, 0, 0)))

	# Scrollbar: a wide blue handle in a soft track, easy to grab with a finger
	for state in ["grabber", "grabber_highlight", "grabber_pressed"]:
		var grabber := StyleBoxFlat.new()
		grabber.bg_color = {"grabber": BLUE[1], "grabber_highlight": BLUE[0].darkened(0.1), "grabber_pressed": BLUE[2]}[state]
		grabber.set_corner_radius_all(11)
		grabber.border_color = OUTLINE
		grabber.set_border_width_all(2)
		grabber.content_margin_left = 11
		grabber.content_margin_right = 11
		grabber.content_margin_top = 24
		grabber.content_margin_bottom = 24
		grabber.anti_aliasing = true
		t.set_stylebox(state, "VScrollBar", grabber)
	var track := StyleBoxFlat.new()
	track.bg_color = Color(0.12, 0.23, 0.45, 0.12)
	track.set_corner_radius_all(11)
	track.content_margin_left = 11
	track.content_margin_right = 11
	t.set_stylebox("scroll", "VScrollBar", track)
	t.set_stylebox("scroll_focus", "VScrollBar", track)
	return t


## Small downward chevron for dropdowns.
static func _chevron_icon() -> Texture2D:
	var img := Image.create(22, 22, false, Image.FORMAT_RGBA8)
	for y in 22:
		for x in 22:
			# distance to the two strokes of a "v" from (5,8) to (11,14) to (17,8)
			var p := Vector2(x + 0.5, y + 0.5)
			var d := minf(_seg_dist(p, Vector2(5, 8), Vector2(11, 14)), _seg_dist(p, Vector2(11, 14), Vector2(17, 8)))
			var a := clampf(2.2 - d, 0.0, 1.0)
			img.set_pixel(x, y, Color(MUTED, a))
	return ImageTexture.create_from_image(img)


static func _seg_dist(p: Vector2, a: Vector2, b: Vector2) -> float:
	var t := clampf((p - a).dot(b - a) / (b - a).length_squared(), 0.0, 1.0)
	return p.distance_to(a + (b - a) * t)


## Small filled dot marking the selected item in a dropdown list.
static func _dot_icon(color: Color) -> Texture2D:
	var img := Image.create(14, 14, false, Image.FORMAT_RGBA8)
	for y in 14:
		for x in 14:
			var d := Vector2(x + 0.5, y + 0.5).distance_to(Vector2(7, 7))
			img.set_pixel(x, y, Color(color, color.a * clampf(4.5 - d, 0.0, 1.0)))
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ game styles
static func game_box(colors: Array, lip: float = 6.0, radius: float = -1.0, press: float = 0.0) -> GameStyleBox:
	var b := GameStyleBox.new()
	b.top_color = colors[0]
	b.bottom_color = colors[1]
	b.lip_color = colors[2]
	b.lip = lip
	b.radius = radius
	b.press_offset = press
	b.outline_color = OUTLINE
	b.content_margin_left = 30
	b.content_margin_right = 30
	b.content_margin_top = 8 + press
	b.content_margin_bottom = 10 + lip
	return b


static func _lighter(colors: Array) -> Array:
	return [colors[0].lightened(0.12), colors[1].lightened(0.1), colors[2]]


static func _button_type(t: Theme, type: String, colors: Array, lip: float = 6.0) -> void:
	t.set_stylebox("normal", type, game_box(colors, lip))
	t.set_stylebox("hover", type, game_box(_lighter(colors), lip))
	t.set_stylebox("pressed", type, game_box(colors, 0.0, -1.0, lip))
	t.set_stylebox("hover_pressed", type, game_box(colors, 0.0, -1.0, lip))
	t.set_stylebox("disabled", type, game_box([Color("c9d0dc"), Color("aab3c3"), Color("8a93a6")], lip))
	var focus := _focus_box()
	focus.set_corner_radius_all(60)
	t.set_stylebox("focus", type, focus)


## Framed panel: light frame, cream inside, dark outline.
static func panel_box() -> GameStyleBox:
	var b := GameStyleBox.new()
	b.top_color = Color("f3f7ff")
	b.bottom_color = Color("cddbf1")
	b.lip_color = Color("9fb3d3")
	b.lip = 6.0
	b.radius = 34.0
	b.gloss = 0.0
	b.frame = 12.0
	b.outline_width = 4.0
	b.shadow_offset = 10.0
	b.shadow_color = Color(0.02, 0.05, 0.15, 0.3)
	b.content_margin_left = 34
	b.content_margin_right = 34
	b.content_margin_top = 40
	b.content_margin_bottom = 42
	return b


## A card in the shop (selected = green edge).
static func card_box(selected: bool) -> GameStyleBox:
	var b := GameStyleBox.new()
	b.top_color = Color("f2fff0") if selected else Color("ffffff")
	b.bottom_color = Color("d8f5cf") if selected else Color("e8eef8")
	b.lip_color = Color("3fae3a") if selected else Color("b3c3db")
	b.lip = 5.0
	b.radius = 20.0
	b.gloss = 0.0
	b.outline_color = Color("2c8420") if selected else OUTLINE
	b.outline_width = 4.0 if selected else 3.0
	b.shadow_offset = 4.0
	b.content_margin_left = 12
	b.content_margin_right = 12
	b.content_margin_top = 12
	b.content_margin_bottom = 16
	return b


static func _focus_box() -> StyleBoxFlat:
	var focus := StyleBoxFlat.new()
	focus.draw_center = false
	focus.set_corner_radius_all(17)
	focus.set_border_width_all(3)
	focus.border_color = Color("ffd84a")
	focus.expand_margin_left = 3
	focus.expand_margin_right = 3
	focus.expand_margin_top = 3
	focus.expand_margin_bottom = 3
	focus.anti_aliasing = true
	return focus


## A round slider knob: white with a coloured ring.
static func _knob_icon(ring: Color) -> Texture2D:
	var d := 30
	var img := Image.create(d, d, false, Image.FORMAT_RGBA8)
	var c := Vector2(d / 2.0, d / 2.0)
	for y in d:
		for x in d:
			var dist := Vector2(x + 0.5, y + 0.5).distance_to(c)
			var outer := clampf(d / 2.0 - 1.0 - dist + 0.5, 0.0, 1.0)
			var inner := clampf(d / 2.0 - 6.0 - dist + 0.5, 0.0, 1.0)
			var col := Color(ring, outer).lerp(Color(1, 1, 1, outer), inner)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


## Draws a smooth pill-shaped toggle switch into a texture.
static func _toggle_icon(on: bool, disabled: bool) -> Texture2D:
	var w := 60
	var h := 34
	var img := Image.create(w, h, false, Image.FORMAT_RGBA8)
	var bg := (PRIMARY if on else Color("cfd3e0"))
	if disabled:
		bg = bg.lerp(Color.WHITE, 0.55)
	var r := h / 2.0
	var knob_x := w - r if on else r
	for y in h:
		for x in w:
			var px := Vector2(x + 0.5, y + 0.5)
			var d := px.distance_to(Vector2(clampf(px.x, r, w - r), r))
			var a := clampf(r - d + 0.5, 0.0, 1.0)
			var col := Color(bg, a)
			var ka := clampf(r - 4.0 - px.distance_to(Vector2(knob_x, r)) + 0.5, 0.0, 1.0)
			col = col.lerp(Color(1, 1, 1, maxf(a, ka)), ka)
			img.set_pixel(x, y, col)
	return ImageTexture.create_from_image(img)


# ------------------------------------------------------------------ helpers for screens
static func make_label(text: String, size: int, color: Color = INK, weight: int = 500) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(weight))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return l


static func make_button(text: String, secondary: bool = false, min_width: float = 300.0) -> Button:
	var b := Button.new()
	b.text = text
	if secondary:
		b.theme_type_variation = "SecondaryButton"
	b.custom_minimum_size = Vector2(min_width, 68)
	b.focus_mode = Control.FOCUS_ALL
	b.pressed.connect(AudioManager.play_ui)
	return b


## A rounded "pill" with an outline (behind HUD text, coin counters).
static func pill(color: Color = Color(1, 1, 1, 0.95)) -> StyleBox:
	var b := game_box([color, color.darkened(0.08), color.darkened(0.25)], 4.0)
	b.gloss = 0.0
	b.content_margin_left = 26
	b.content_margin_right = 26
	b.content_margin_top = 4
	b.content_margin_bottom = 10
	return b


## A green "go" button (Play, buy).
static func make_green_button(text: String, min_width: float = 300.0) -> Button:
	var b := make_button(text, false, min_width)
	b.theme_type_variation = "GreenButton"
	return b


static func medal_color(medal: String) -> Color:
	match medal:
		"gold":
			return GOLD
		"silver":
			return SILVER
		"bronze":
			return BRONZE
	return Color(0, 0, 0, 0)


static func medal_name(medal: String) -> String:
	match medal:
		"gold":
			return "Gull"
		"silver":
			return "Sølv"
		"bronze":
			return "Bronse"
	return ""


## Chinese and Japanese share many characters but draw them a little
## differently: in Japanese the Japanese font goes before the Chinese one.
static func prefer_language(code: String) -> void:
	var want := code == "ja"
	if want == _japanese_first:
		return
	_japanese_first = want
	for fv: FontVariation in _font_cache.values():
		_order_cjk(fv)


static func _order_cjk(fv: FontVariation) -> void:
	var list := fv.fallbacks.duplicate()
	var sc: Font
	var jp: Font
	for f: FontVariation in list:
		if f.base_font.resource_path.ends_with("NotoSansSC.ttf"):
			sc = f
		elif f.base_font.resource_path.ends_with("NotoSansJP.ttf"):
			jp = f
	list[SC_INDEX] = jp if _japanese_first else sc
	list[JP_INDEX] = sc if _japanese_first else jp
	fv.fallbacks = list


## Smoothly fades a control in while it glides up a few pixels.
static func animate_in(c: Control, delay: float = 0.0) -> void:
	c.modulate.a = 0.0
	var tw := c.create_tween()
	tw.tween_interval(delay)
	tw.tween_property(c, "modulate:a", 1.0, 0.35).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	if not c.get_parent() is Container:
		var end := c.position
		c.position.y += 14.0
		c.create_tween().tween_property(c, "position", end, 0.45).set_delay(delay).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
