extends RefCounted
## Kaupungin ja valikoiden yhteinen ulkoasu.

const Lang := preload("res://scripts/lang.gd")

const INK := Color("20140c")
const PAPER := Color("ffeccc")
const GOLD := Color("ffc861")
const FADED := Color("a8957a")
const SHORT := Color("ff5a46")   # raha ei riitä


static func label(text: String, size := 20, color := PAPER, wrap := 0.0) -> Label:
	var out := Label.new()
	out.text = Lang.t(text)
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
	out.text = Lang.t(text)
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


## Kielen vaihto. Lippu on kielen nimen perässä, ja nimi pysyy napin keskellä.
static func language(action: Callable) -> Button:
	var out := button(Lang.f("Kieli: %s", Lang.NAMES[Lang.current]), action)
	var flag := TextureRect.new()
	flag.name = "Flag"
	flag.texture = _flag(Lang.current)
	flag.mouse_filter = Control.MOUSE_FILTER_IGNORE
	out.add_child(flag)
	out.ready.connect(func() -> void:
		var half := out.get_theme_font("font").get_string_size(out.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x / 2.0
		var size := flag.texture.get_size()
		out.custom_minimum_size.x = 2.0 * (half + 12.0 + size.x + 12.0)
		flag.set_anchors_preset(Control.PRESET_CENTER)
		flag.offset_left = half + 12.0
		flag.offset_right = half + 12.0 + size.x
		flag.offset_top = -size.y / 2.0
		flag.offset_bottom = size.y / 2.0)
	return out


## Suomen tai Britannian lippu pikseleinä, tummissa reunoissa.
static func _flag(id: String) -> ImageTexture:
	var picture := Image.create(44, 30, false, Image.FORMAT_RGBA8)
	picture.fill(INK)
	var white := Color("f4efe4")
	if id == "fi":
		var blue := Color("1f4f9c")
		picture.fill_rect(Rect2i(2, 2, 40, 26), white)
		picture.fill_rect(Rect2i(2, 12, 40, 6), blue)
		picture.fill_rect(Rect2i(12, 2, 6, 26), blue)
	else:
		var red := Color("c8202f")
		var half := Vector2(20, 13)
		for y in 26:
			for x in 40:
				var at := Vector2(x + 0.5, y + 0.5) - half
				var side := signf(at.x * at.y)   # kumpi vinoraita
				var off := (at.y * half.x - side * at.x * half.y) / half.length()
				var color := Color("1d3a7a")
				if absf(off) < 3.0:
					color = white
				# Punainen vinoraita on puolikas, ja se vaihtaa reunaa keskellä kuten oikeassa lipussa.
				if off * signf(at.x) < 0.0 and absf(off) < 1.9:
					color = red
				if absf(at.x) < 4.0 or absf(at.y) < 4.0:
					color = white
				if absf(at.x) < 2.4 or absf(at.y) < 2.4:
					color = red
				picture.set_pixel(x + 2, y + 2, color)
	return ImageTexture.create_from_image(picture)



static func box(color: Color, border: Color, width: int, margin: int) -> StyleBoxFlat:
	var out := StyleBoxFlat.new()
	out.bg_color = color
	out.border_color = border
	out.set_border_width_all(width)
	out.set_content_margin_all(margin)
	return out


## Punainen raksi ikkunan oikeaan yläkulmaan.
class Cross extends Button:
	const SHAPE: Array[String] = ["##.....##", "###...###", ".###.###.", "..#####..", "...###...", "..#####..", ".###.###.", "###...###", "##.....##"]
	const DOT := 3.0

	func _init(action: Callable) -> void:
		custom_minimum_size = Vector2(44, 44)
		focus_mode = Control.FOCUS_NONE
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		for look: String in ["normal", "hover", "pressed", "hover_pressed", "disabled"]:
			add_theme_stylebox_override(look, StyleBoxEmpty.new())
		pressed.connect(action)

	func _draw() -> void:
		var from := ((size - Vector2.ONE * SHAPE.size() * DOT) / 2.0).round()
		for pass_number in 2:   # ensin tumma reuna, sitten raksi
			for y in SHAPE.size():
				for x in SHAPE.size():
					if SHAPE[y][x] == "#":
						var at := Rect2(from + Vector2(x, y) * DOT, Vector2.ONE * DOT)
						if pass_number == 0:
							draw_rect(at.grow(DOT), INK)
						else:
							draw_rect(at, Color("ff6a5a") if is_hovered() else (Color("d8342c") if y < 5 else Color("b0241f")))


## Ostoskärryn pikselikuva.
class Trolley extends Control:
	const SHAPE: Array[String] = ["##..........", ".##.........", "..#########.", "..#w#w#w#w#.", "..#########.", "..#w#w#w#w#.", "...#######..", "...#........", "...########.", "............", "....##..##..", "....##..##.."]
	const DOT := 3.0

	func _init() -> void:
		custom_minimum_size = Vector2(12, 12) * DOT
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for y in SHAPE.size():
			for x in SHAPE[y].length():
				if SHAPE[y][x] != ".":
					draw_rect(Rect2(Vector2(x, y) * DOT, Vector2.ONE * DOT), GOLD if SHAPE[y][x] == "#" else Color("6e4d2a"))


## Pieni pikselikuva: muistikirja tai hautakivi.
class Pixels extends Control:
	const SHAPES := {
		"book": ["..kkkkkkkkkk..", ".kbbbbbbbbbbk.", ".kbyyyyyyyybk.", ".kbyddddddybk.", ".kbyyyyyyyybk.", ".kbbbbbbbbbbk.", ".kbbbbbbrrbbk.", ".kbbbbbbrrbbk.", ".kbbbbbbrrbbk.", ".kbbbbbbrrbbk.", ".kwwwwwwrrwwk.", ".kwwwwwwrrwwk.", ".kbbbbbbrrbbk.", "..kkkkkkkkkk.."],
		"stone": ["....kkkkkk....", "...kssssssk...", "..ksslssssdk..", "..kssskkssdk..", "..kssskkssdk..", "..kskkkkkkdk..", "..kskkkkkkdk..", "..kssskkssdk..", "..kssskkssdk..", "..kssskkssdk..", "..kssssssddk..", ".kkssssssddkk.", "kggggggggggggk", "kkkkkkkkkkkkkk"],
	}
	const INKS := {"k": Color("20140c"), "b": Color("8a5230"), "y": Color("e8c98a"), "d": Color("6e665e"), "r": Color("c8342c"), "w": Color("f4e6c4"), "s": Color("a39a90"), "l": Color("c9c1b6"), "g": Color("6b8a3a")}
	const DOT := 5.0
	var _shape: Array

	func _init(id: String) -> void:
		_shape = SHAPES[id]
		custom_minimum_size = Vector2(14, 14) * DOT
		size_flags_vertical = Control.SIZE_SHRINK_CENTER
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for y in _shape.size():
			for x in _shape[y].length():
				if _shape[y][x] != ".":
					draw_rect(Rect2(Vector2(x, y) * DOT, Vector2.ONE * DOT), INKS[_shape[y][x]])


## Keskellä oleva puupaneeli. Palauttaa [paneeli, sisältölaatikko]. shut = mitä kulman raksi tekee, ilman sitä raksia ei ole.
static func panel(root: Control, title: String, width: float, shut := Callable()) -> Array:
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
	var head := label(title, 32, GOLD)
	if shut.is_valid():
		head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		content.add_child(row([head, Cross.new(shut)]))
	else:
		content.add_child(head)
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


## Hinta omassa kohdassaan ja ostonappi. Hinta näkyy aina, myös kun ostaa ei voi. why = muu este kuin raha.
static func deal(price: int, money: int, text: String, action: Callable, why := "", size := 20) -> HBoxContainer:
	var tag := label(Lang.f("%d $", price), size, GOLD if money >= price else SHORT)
	tag.name = "hinta"
	tag.custom_minimum_size.x = size * 3.4
	tag.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	var buy := button(why if why != "" else (text if money >= price else Lang.t("Ei varaa")), action, why == "" and money >= price, size)
	buy.custom_minimum_size.x = size * 6.0
	buy.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return row([tag, buy], 10)


## Teksti vasemmalla ja nappi oikealla.
static func offer(title: String, text: String, action: Control, picture: Control = null) -> HBoxContainer:
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(label(title, 21))
	if text != "":
		words.add_child(label(text, 16, FADED.lightened(0.25)))
	action.custom_minimum_size.x = 170
	return row(([picture] if picture != null else []) + [words, action])
