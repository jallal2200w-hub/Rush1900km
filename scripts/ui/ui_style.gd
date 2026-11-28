class_name UiStyle
extends RefCounted
## Shared neon-dashboard look for menus and HUD.

const ACCENT := Color(0.18, 0.62, 1.0)
const WARM := Color(1.0, 0.62, 0.22)
const PANEL := Color(0.025, 0.04, 0.085, 0.82)
const BOLD := preload("res://assets/fonts/Vazirmatn-Bold.ttf")


static func box(fill: Color, border: Color, radius: int = 18, border_width: int = 2) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = fill
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(radius)
	style.set_content_margin_all(18)
	return style


static func label(text: String, size: int, color: Color = Color.WHITE, bold: bool = false) -> Label:
	var node := Label.new()
	node.text = text
	node.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	node.add_theme_font_size_override("font_size", size)
	node.add_theme_color_override("font_color", color)
	if bold:
		node.add_theme_font_override("font", BOLD)
	return node


static func button(text: String, primary: bool = false) -> Button:
	var node := Button.new()
	node.text = text
	node.custom_minimum_size = Vector2(380, 76)
	node.focus_mode = Control.FOCUS_NONE
	node.add_theme_font_size_override("font_size", 30)
	node.add_theme_font_override("font", BOLD)
	var fill := Color(0.06, 0.34, 0.75, 0.95) if primary else Color(0.05, 0.09, 0.18, 0.92)
	node.add_theme_stylebox_override("normal", box(fill, ACCENT))
	node.add_theme_stylebox_override("hover", box(fill.lightened(0.08), ACCENT))
	node.add_theme_stylebox_override("pressed", box(fill.lightened(0.25), Color.WHITE))
	return node


static func panel() -> PanelContainer:
	var node := PanelContainer.new()
	var style := box(PANEL, Color(ACCENT, 0.55), 28)
	style.set_content_margin_all(30)
	node.add_theme_stylebox_override("panel", style)
	return node


static func column(separation: int = 16) -> VBoxContainer:
	var node := VBoxContainer.new()
	node.add_theme_constant_override("separation", separation)
	return node


## Margins (left, top, right, bottom) that keep UI out of notches, in UI units.
static func safe_margins(viewport: Viewport) -> Vector4:
	if not OS.has_feature("mobile"):
		return Vector4.ZERO
	var window := Vector2(DisplayServer.window_get_size())
	var safe := DisplayServer.get_display_safe_area()
	if window.x <= 0.0 or safe.size.x <= 0:
		return Vector4.ZERO
	var scale := viewport.get_visible_rect().size / window
	return Vector4(
		maxf(safe.position.x, 0.0) * scale.x,
		maxf(safe.position.y, 0.0) * scale.y,
		maxf(window.x - safe.end.x, 0.0) * scale.x,
		maxf(window.y - safe.end.y, 0.0) * scale.y)
