extends VBoxContainer
## Aseenkantolupa paperina: nimet kirjoitetaan viivoille, allekirjoitus piirtyy itsestään ja sheriffi leimaa luvan.

signal signed(person: Dictionary)
signal cancelled

const Lang := preload("res://scripts/lang.gd")
const Ui := preload("res://scripts/ui.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Carving := preload("res://scripts/carving.gd")
const Poster := preload("res://scripts/poster.gd")

const GRID := Vector2i(200, 128)
const WIDE := 980.0
const INK := Color("2a1608")
const FAINT := Color("6a4a28")
const STAMP_TIME := 1.0

static var _base: Array = []   # [korkokuva, paperin mesh, painatus, leiman mesh]

var person: Dictionary
var _sheet: Control
var _stamp: Control
var _marks: Array[Label] = []
var _signature := _line("", 34, INK)
var _sign_button: Button
var _done := false


func _init(known: Dictionary) -> void:
	person = {"first": "", "last": "", "woman": false}.merged(known, true)
	set_anchors_preset(Control.PRESET_FULL_RECT)
	alignment = BoxContainer.ALIGNMENT_CENTER
	mouse_filter = Control.MOUSE_FILTER_STOP
	add_theme_constant_override("separation", 16)
	if _base.is_empty():
		_base = _print()
	_sheet = Carving.picture([_base[0], _base[1]], GRID, WIDE)
	_sheet.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	add_child(_sheet)
	_text(Lang.t("Pölylaakson sheriffi myöntää tämän luvan kantaa asetta"), Rect2(20, 92, 160, 9), 20)
	for field: Array in [[Lang.t("Etunimi"), "first", 79], [Lang.t("Sukunimi"), "last", 64]]:
		_text(field[0], Rect2(22, field[2], 40, 10), 20, HORIZONTAL_ALIGNMENT_LEFT)
		_add_edit(field[1], Rect2(64, field[2] + 1, 114, 11))
	for i in 2:
		_add_choice(i == 1, 64 + i * 46)
	var pen := FontVariation.new()
	pen.base_font = ThemeDB.fallback_font
	pen.variation_transform = Transform2D(Vector2(1.0, 0.28), Vector2(0.0, 1.0), Vector2.ZERO)
	_signature.add_theme_font_override("font", pen)
	_signature.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(_signature, Rect2(78, 32, 100, 14))
	_text(Lang.t("Allekirjoitus"), Rect2(78, 18, 100, 7), 15, HORIZONTAL_ALIGNMENT_CENTER, FAINT)
	_stamp = Carving.picture([_base[2]], GRID, WIDE)
	_stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_stamp.hide()
	_sheet.add_child(_stamp)
	_sign_button = Ui.button(Lang.t("Allekirjoita"), sign_it)
	var buttons := Ui.row([_sign_button, Ui.button(Lang.t("Takaisin"), func() -> void:
		if not _done:
			cancelled.emit())])
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(buttons)
	_refresh()


## Leima paperiin ja hetken päästä eteenpäin. Klikkaus ohittaa odotuksen.
func sign_it() -> void:
	if _done or _sign_button.disabled:
		return
	_done = true
	_stamp.show()
	_sign_button.disabled = true
	for edit: LineEdit in _sheet.find_children("*", "LineEdit", true, false):
		edit.editable = false
		edit.release_focus()
	await get_tree().create_timer(STAMP_TIME).timeout
	_go_on()


func _input(event: InputEvent) -> void:
	if _done and event is InputEventMouseButton and event.pressed:
		get_viewport().set_input_as_handled()
		_go_on()


func _go_on() -> void:
	if is_queued_for_deletion() or not is_inside_tree():
		return
	queue_free()
	signed.emit(person)


func _refresh() -> void:
	_signature.text = Campaign.name_of({"person": person})
	_sign_button.disabled = _signature.text == ""
	var size := 34
	while size > 16 and _signature.get_theme_font("font").get_string_size(_signature.text, HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > _signature.size.x:
		size -= 1
	_signature.add_theme_font_size_override("font_size", size)
	for i in 2:
		_marks[i].visible = person["woman"] == (i == 1)


func _add_edit(key: String, at: Rect2) -> void:
	var edit := LineEdit.new()
	edit.name = key
	edit.text = person[key]
	edit.max_length = 20
	edit.add_theme_font_size_override("font_size", 27)
	for color: String in ["font_color", "font_uneditable_color", "caret_color"]:
		edit.add_theme_color_override(color, INK)
	edit.add_theme_color_override("selection_color", Color(INK, 0.25))
	for look: String in ["normal", "read_only", "focus"]:
		edit.add_theme_stylebox_override(look, StyleBoxEmpty.new())
	edit.text_changed.connect(func(text: String) -> void:
		person[key] = text
		_refresh())
	edit.text_submitted.connect(func(_text: String) -> void: sign_it())
	_place(edit, at)
	if key == "first":
		edit.grab_focus.call_deferred()


func _add_choice(woman: bool, x: int) -> void:
	var mark := _line("X", 32, INK)
	mark.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_place(mark, Rect2(x, 50, 10, 10))
	_marks.append(mark)
	var pick := Ui.button(Lang.t("Nainen") if woman else Lang.t("Mies"), func() -> void:
		if _done:
			return
		if person["woman"] != woman:
			person.erase("look")
		person["woman"] = woman
		_refresh())
	pick.alignment = HORIZONTAL_ALIGNMENT_LEFT
	for look: String in ["normal", "hover", "pressed"]:
		var skin := StyleBoxFlat.new()
		skin.bg_color = Color(INK, 0.1 if look != "normal" else 0.0)
		skin.content_margin_left = 62
		pick.add_theme_stylebox_override(look, skin)
	for color: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		pick.add_theme_color_override(color, INK)
	_place(pick, Rect2(x - 1, 49, 42, 12))


static func _line(text: String, size: int, color: Color) -> Label:
	var out := Ui.label(text, size, color)
	out.add_theme_constant_override("outline_size", 0)
	out.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	return out


func _text(text: String, at: Rect2, size: int, side := HORIZONTAL_ALIGNMENT_CENTER, color := INK) -> void:
	var out := _line(Lang.t(text), size, color)
	out.horizontal_alignment = side
	_place(out, at)


## at voxeleina: vasen reuna, alareuna, leveys, korkeus.
func _place(node: Control, at: Rect2) -> void:
	var corner := Carving.spot(Vector3(at.position.x, at.end.y, 1), GRID, WIDE)
	node.position = corner
	node.size = at.size * WIDE / (GRID.x + 6)
	node.rotation = (Carving.spot(Vector3(at.end.x, at.end.y, 1), GRID, WIDE) - corner).angle()
	_sheet.add_child(node)


## Suorareunainen paperi, yksi taitos, koristekehys ja sheriffin tähti.
static func _print() -> Array:
	var paper := Carving.new(GRID)
	var noise := FastNoiseLite.new()
	noise.seed = 12
	noise.frequency = 0.025
	for y in GRID.y:
		for x in GRID.x:
			var c := Color("e6d09a").lerp(Color("f3e4bd"), clampf(0.5 + noise.get_noise_2d(x * 1.4, y * 1.4), 0.0, 1.0))
			if x == 99:
				c = c.darkened(0.14)
			elif x == 100:
				c = c.lightened(0.25)
			if mini(mini(x, y), mini(GRID.x - 1 - x, GRID.y - 1 - y)) < 2:
				c = c.darkened(0.12)
			paper.lay(x, y, 0, c)
	var top: RefCounted = paper.copy()
	top.frame(6, 6, GRID.x - 12, GRID.y - 12, INK)
	top.frame(8, 8, GRID.x - 16, GRID.y - 16, FAINT)
	for x in range(12, GRID.x - 12, 4):   # helminauha kehyksen sisällä
		top.put(x, 11, FAINT)
	for y in range(11, GRID.y - 11, 4):
		top.put(11, y, FAINT)
		top.put(GRID.x - 12, y, FAINT)
	top.write(Lang.t("ASEENKANTOLUPA"), GRID.x / 2, 102, 2, INK, true, 2)
	for y: int in [79, 64]:
		top.bar(64, y, 114, 1, INK)
	for x: int in [64, 110]:
		top.frame(x, 50, 10, 10, INK)
	top.bar(78, 30, 100, 1, INK)
	for r in Poster.STAR.size():
		for i in 7:
			if Poster.STAR[r][i] == "#":
				top.bar(24 + i * 4, 44 - r * 4, 4, 4, Color("c8962e").darkened(0.06 * float((i + r) % 3)), 3)
	var ink: RefCounted = paper.copy()
	ink.stamp(Vector2(52, 27), 1, Color("ecd8a8"), Lang.t("HYVÄKSYTTY"))   # tähden päälle, jotta allekirjoitus jää näkyviin
	return [paper.mesh(), top.mesh(true), ink.mesh(true)]