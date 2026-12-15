class_name UITheme
## Shared D2-flavoured UI styling helpers.

const GOLD := Color(0.84, 0.72, 0.48)
const GOLD_HI := Color(0.98, 0.88, 0.62)
const BONE := Color(0.90, 0.87, 0.80)
const DIM := Color(0.62, 0.58, 0.50)
const FAINT := Color(0.42, 0.39, 0.34)
const RED := Color(0.92, 0.32, 0.26)
const BLUE := Color(0.46, 0.62, 1.0)
const GREEN := Color(0.48, 0.86, 0.46)
const YELLOW := Color(1.0, 0.90, 0.38)
const ORANGE := Color(0.95, 0.62, 0.28)
const PURPLE := Color(0.72, 0.52, 0.95)

static var _fonts: Dictionary = {}
static var _sb_cache: Dictionary = {}


static func font(size: int, style: String = "ui") -> Font:
	var key := style + "|" + str(size)
	if _fonts.has(key):
		return _fonts[key]
	var f := SystemFont.new()
	match style:
		"ui":
			f.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans SC", "SimHei"])
			f.font_weight = 500
		"ui_bold":
			f.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei", "Noto Sans SC", "SimHei"])
			f.font_weight = 700
		"serif":
			f.font_names = PackedStringArray(["Noto Serif SC", "STSong", "SimSun", "Microsoft YaHei"])
			f.font_weight = 600
		"serif_bold":
			f.font_names = PackedStringArray(["Noto Serif SC", "STSong", "SimSun", "Microsoft YaHei"])
			f.font_weight = 800
		"latin":
			f.font_names = PackedStringArray(["Constantia", "Georgia", "Times New Roman"])
			f.font_weight = 700
		"latin_serif":
			f.font_names = PackedStringArray(["Constantia", "Palatino Linotype", "Georgia"])
			f.font_weight = 400
		_:
			f.font_names = PackedStringArray(["Microsoft YaHei UI", "Microsoft YaHei"])
			f.font_weight = 500
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	f.allow_system_fallback = true
	_fonts[key] = f
	return f


static func label(text: String, size: int = 20, color: Color = BONE, style: String = "ui") -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font(size, style))
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	l.add_theme_constant_override("shadow_offset_x", 1)
	l.add_theme_constant_override("shadow_offset_y", 2)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func richly(text: String, size: int = 20, color: Color = BONE, style: String = "ui") -> RichTextLabel:
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.text = text
	r.add_theme_font_override("normal_font", font(size, style))
	r.add_theme_font_override("bold_font", font(size, "ui_bold"))
	r.add_theme_font_size_override("normal_font_size", size)
	r.add_theme_font_size_override("bold_font_size", size)
	r.add_theme_color_override("default_color", color)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


static func sb_tex(file: String, margin_h: int, margin_v: int, content_h: int, content_v: int) -> StyleBoxTexture:
	var key := "%s|%d|%d|%d|%d" % [file, margin_h, margin_v, content_h, content_v]
	if _sb_cache.has(key):
		return _sb_cache[key]
	var sb := StyleBoxTexture.new()
	sb.texture = Assets.tex(file)
	sb.texture_margin_left = margin_h
	sb.texture_margin_right = margin_h
	sb.texture_margin_top = margin_v
	sb.texture_margin_bottom = margin_v
	sb.content_margin_left = content_h
	sb.content_margin_right = content_h
	sb.content_margin_top = content_v
	sb.content_margin_bottom = content_v
	_sb_cache[key] = sb
	return sb


static func panel_box() -> StyleBoxTexture:
	return sb_tex("ui_panel.png", 32, 32, 26, 24)


static func dark_box() -> StyleBoxTexture:
	return sb_tex("ui_panel_dark.png", 22, 22, 16, 14)


static func gold_box() -> StyleBoxTexture:
	return sb_tex("ui_panel_gold.png", 28, 28, 22, 20)


static func tooltip_box() -> StyleBoxTexture:
	return sb_tex("ui_tooltip.png", 10, 10, 12, 10)


static func slot_box() -> StyleBoxTexture:
	return sb_tex("ui_slot.png", 14, 14, 4, 4)


static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", panel_box())
	return p


static func dark_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", dark_box())
	return p


static func gold_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", gold_box())
	return p


static func button(text: String, size: int = 20, min_w: float = 0.0, min_h: float = 46.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_w, min_h)
	b.focus_mode = Control.FOCUS_NONE
	b.add_theme_font_override("font", font(size, "serif_bold"))
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", BONE)
	b.add_theme_color_override("font_hover_color", GOLD_HI)
	b.add_theme_color_override("font_pressed_color", GOLD)
	b.add_theme_color_override("font_disabled_color", Color(0.4, 0.38, 0.34))
	b.add_theme_stylebox_override("normal", sb_tex("ui_button.png", 18, 16, 22, 8))
	b.add_theme_stylebox_override("hover", sb_tex("ui_button_hover.png", 18, 16, 22, 8))
	b.add_theme_stylebox_override("pressed", sb_tex("ui_button_pressed.png", 18, 16, 22, 8))
	b.add_theme_stylebox_override("disabled", sb_tex("ui_button.png", 18, 16, 22, 8))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_entered.connect(func(): if not b.disabled: Audio.sfx("ui_click", 0.03, -14.0))
	return b


static func small_button(text: String, size: int = 16, min_w: float = 0.0, min_h: float = 34.0) -> Button:
	var b := button(text, size, min_w, min_h)
	b.add_theme_stylebox_override("normal", sb_tex("ui_button.png", 18, 16, 14, 4))
	b.add_theme_stylebox_override("hover", sb_tex("ui_button_hover.png", 18, 16, 14, 4))
	b.add_theme_stylebox_override("pressed", sb_tex("ui_button_pressed.png", 18, 16, 14, 4))
	b.add_theme_stylebox_override("disabled", sb_tex("ui_button.png", 18, 16, 14, 4))
	return b


static func icon_rect(icon_name: String, size: float = 48.0) -> TextureRect:
	var rect := TextureRect.new()
	rect.texture = Assets.icon(icon_name)
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	rect.custom_minimum_size = Vector2(size, size)
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return rect


static func spacer(h: float = 8.0) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


static func info_tip(control: Control, text: String) -> void:
	control.tooltip_text = text


static func divider() -> TextureRect:
	var t := TextureRect.new()
	t.texture = Assets.tex("ui_divider.png")
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.custom_minimum_size = Vector2(360, 18)
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t
