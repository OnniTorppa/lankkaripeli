extends RefCounted
## Kaupungin ja valikoiden yhteinen ulkoasu.

const INK := Color("20140c")
const PAPER := Color("ffeccc")
const GOLD := Color("ffc861")
const FADED := Color("a8957a")


static func label(text: String, size := 20, color := PAPER, wrap := 0.0) -> Label:
	var out := Label.new()
	out.text = text
	out.add_theme_font_size_override("font_size", size)
	out.add_theme_color_override("font_color", color)
	out.add_theme_color_override("font_outline_color", INK)
	out.add_theme_constant_override("outline_size", 6)
	out.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if wrap > 0.0:
		out.custom_minimum_size.x = wrap
		out.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return out


static func button(text: String, action: Callable, enabled := true, size := 20) -> Button:
	var out := Button.new()
	out.text = text
	out.disabled = not enabled
	out.focus_mode = Control.FOCUS_NONE
	out.pressed.connect(action)
	out.add_theme_font_size_override("font_size", size)
	for look: Array in [["normal", Color("5a3a22"), Color("a87a44")], ["hover", Color("7a4e2c"), GOLD],
			["pressed", Color("8f5a30"), GOLD], ["disabled", Color("33261b"), Color("5a4732")]]:
		out.add_theme_stylebox_override(look[0], box(look[1], look[2], 2, 10))
	out.add_theme_color_override("font_color", PAPER)
	out.add_theme_color_override("font_hover_color", GOLD)
	out.add_theme_color_override("font_disabled_color", FADED)
	return out


static func box(color: Color, border: Color, width: int, margin: int) -> StyleBoxFlat:
	var out := StyleBoxFlat.new()
	out.bg_color = color
	out.border_color = border
	out.set_border_width_all(width)
	out.set_content_margin_all(margin)
	return out


## Keskellä oleva puupaneeli. Palauttaa [paneeli, sisältölaatikko].
static func panel(root: Control, title: String, width: float) -> Array:
	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_STOP
	root.add_child(center)
	var frame := PanelContainer.new()
	frame.custom_minimum_size.x = width
	frame.add_theme_stylebox_override("panel", box(Color(0.16, 0.1, 0.06, 0.94), Color("a87a44"), 4, 26))
	center.add_child(frame)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	frame.add_child(content)
	content.add_child(label(title, 32, GOLD))
	return [center, content]


## Vaikeus pääkalloina, enintään viisi.
class Skulls extends Control:
	const SHAPE: Array[String] = [".#####.", "#######", "#..#..#", "#..#..#", "###.###", ".#####.", ".#.#.#."]
	const BLOOD: Array[Vector2i] = [Vector2i(1, 0), Vector2i(2, 0), Vector2i(3, 0), Vector2i(4, 0), Vector2i(5, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(3, 1), Vector2i(4, 1),
			Vector2i(6, 1), Vector2i(0, 2), Vector2i(3, 2), Vector2i(6, 2), Vector2i(3, 3), Vector2i(6, 3), Vector2i(6, 4), Vector2i(1, 6), Vector2i(5, 5)]
	var _count: int
	var _dot: float
	var _bloody: bool

	func _init(count: int, dot := 4.0, bloody := false) -> void:
		_count = count
		_bloody = bloody
		_dot = dot
		custom_minimum_size = Vector2(5 * 9 - 2, 7) * dot
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for i in 5:
			for y in SHAPE.size():
				for x in 7:
					if SHAPE[y][x] == "#":
						var color := Color("c8202c") if _bloody and Vector2i(x, y) in BLOOD else (Color("f0b8a0") if _bloody else PAPER)
						draw_rect(Rect2(Vector2(i * 9 + x, y) * _dot, Vector2.ONE * _dot), color if i < _count else Color(FADED, 0.28))


static func row(parts: Array, gap := 14) -> HBoxContainer:
	var out := HBoxContainer.new()
	out.add_theme_constant_override("separation", gap)
	for part: Control in parts:
		out.add_child(part)
	return out


## Teksti vasemmalla ja nappi oikealla.
static func offer(title: String, text: String, action: Control, picture: Control = null) -> HBoxContainer:
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(label(title, 21))
	if text != "":
		words.add_child(label(text, 16, FADED.lightened(0.25)))
	action.custom_minimum_size.x = 170
	return row(([picture] if picture != null else []) + [words, action])
