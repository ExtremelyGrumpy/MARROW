class_name UiKit
extends RefCounted
## Small helpers for the chunky bone-and-amber UI.

const BONE := Color(0.92, 0.88, 0.80)
const ASH := Color(0.64, 0.61, 0.57)
const RUST := Color(0.72, 0.36, 0.20)
const AMBER := Color(1.0, 0.63, 0.16)
const AMBER_DEEP := Color(0.62, 0.34, 0.07)
const DARK := Color(0.06, 0.05, 0.04)
const PANEL_BG := Color(0.10, 0.085, 0.07, 0.96)
const PANEL_BORDER := Color(0.35, 0.24, 0.14)

static func flat(bg: Color, border := Color(0, 0, 0, 0), bw := 0, radius := 4) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.set_corner_radius_all(radius)
	if bw > 0:
		sb.set_border_width_all(bw)
		sb.border_color = border
	return sb

static func label(txt: String, size := 15, color := BONE) -> Label:
	var l := Label.new()
	l.text = txt
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

static func outline_label(txt: String, size := 15, color := BONE, outline := 6) -> Label:
	var l := label(txt, size, color)
	l.add_theme_constant_override("outline_size", outline)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.9))
	return l

static func button(txt: String, size := 15, cb := Callable()) -> Button:
	var b := Button.new()
	b.text = txt
	b.add_theme_font_size_override("font_size", size)
	b.add_theme_color_override("font_color", BONE)
	b.add_theme_color_override("font_hover_color", AMBER)
	b.add_theme_color_override("font_pressed_color", AMBER)
	b.add_theme_color_override("font_disabled_color", Color(0.5, 0.47, 0.42, 0.7))
	b.add_theme_stylebox_override("normal", flat(Color(0.16, 0.13, 0.10), PANEL_BORDER, 1, 4))
	b.add_theme_stylebox_override("hover", flat(Color(0.24, 0.18, 0.12), AMBER_DEEP, 1, 4))
	b.add_theme_stylebox_override("pressed", flat(Color(0.30, 0.20, 0.10), AMBER, 1, 4))
	b.add_theme_stylebox_override("disabled", flat(Color(0.10, 0.09, 0.08), Color(0.2, 0.17, 0.13), 1, 4))
	b.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
	if cb.is_valid():
		b.pressed.connect(cb)
	return b

static func panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", flat(PANEL_BG, PANEL_BORDER, 1, 8))
	return p

static func vspace(h: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(0, h)
	return c

static func hspace(w: float) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(w, 0)
	return c

static func fmt_time(sec: float) -> String:
	var s := int(sec)
	var m := int(s / 60.0)
	return "%d:%02d" % [m, s % 60]

static func bar(bg_col: Color, fill_col: Color, w: float, h: float, vertical := false) -> ProgressBar:
	var pb := ProgressBar.new()
	pb.min_value = 0.0
	pb.max_value = 1.0
	pb.value = 1.0
	pb.show_percentage = false
	pb.custom_minimum_size = Vector2(w, h)
	pb.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	if vertical:
		pb.fill_mode = 3  # bottom to top
	pb.add_theme_stylebox_override("background", flat(bg_col, Color(0, 0, 0, 0.6), 1, 2))
	pb.add_theme_stylebox_override("fill", flat(fill_col))
	return pb
