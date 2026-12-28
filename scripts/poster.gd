extends CenterContainer
## Yksi etsintäkuulutus isona ruudulla, voxeleista. Sulkeutuu Escillä tai klikkaamalla lapun viereen.
## Taulu (board.gd) ja kirja (book.gd) käyttävät samoja apufunktioita.

const Lang := preload("res://scripts/lang.gd")
const Ui := preload("res://scripts/ui.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Battle := preload("res://scripts/battle.gd")
const Carving := preload("res://scripts/carving.gd")

const INK := Color("2a1608")
const BLACK := Color("161616")
const WHITE := Color("f1f1ed")
const BIG := Vector2i(140, 208)
const SMALL := Vector2i(72, 104)
const STAR := ["...#...", "...#...", "#######", ".#####.", "..###..", ".##.##.", ".#...#."]
const GUN := [".#...............", "################.", "################.", ".######..........", ".#######.........", "####.#.#.........", "####..##.........", "####.............", "###.............."]
const CURL := ["######.", "#....#.", "#.##.#.", "#.#..#.", "#.####.", "#......", ".#####."]

static var _bases := {}   # pohja: [korkokuva, mesh]


## gray = kirjasta: mustavalkoinen kuva valkoisella sivulla. show_map(i) avaa kartan tehtävän i kohdalta.
func _init(poster: Dictionary, gray: bool, show_map: Callable) -> void:
	add_to_group("zoomaus")
	mouse_filter = Control.MOUSE_FILTER_STOP
	var color := BLACK if gray else INK
	var base := paper(BIG, 0, gray)
	var top: RefCounted = base[0].copy()
	top.frame(8, 9, 124, 189, color)
	top.frame(10, 11, 120, 185, color.lightened(0.12))
	top.art(CURL, 13, 20, color)
	top.art(CURL, 120, 20, color, true)
	top.write(Lang.t("ETSITÄÄN"), 70, 173, 2, color, true, 2)
	top.art(STAR, 67, 163, color)
	for side: Array in [[22, 28], [82, 82]]:
		top.bar(side[0], 160, 36, 1, color)
		top.bar(side[1], 158, 30, 1, color)
	top.frame(38, 90, 64, 65, color)
	top.frame(40, 92, 60, 61, color, 2)
	top.face(bust(poster), 41, 93, 58, 59, 3, gray)
	top.write(Lang.t(poster["name"]), 70, 78, 1, color, true)
	var pay := Lang.f("%d $", poster["bounty"])
	top.write(pay, 70, 60, 2, color, true, 2)
	if Carving.span(pay, 2) <= 70:
		top.art(GUN, 14, 71, color)
		top.art(GUN, 109, 71, color, true)
	if not gray:
		top.nail(70, 202, 3.6)
	if poster["mission"] >= 0 and not poster["dead"]:
		top.frame(44, 12, 52, 11, color)
	if poster["dead"]:
		top.stamp(Vector2(70, 100), 2)
	var wide := 596.0
	var sheet := Carving.picture([base[1], top.mesh(true)], BIG, wide)
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(sheet)
	var cross := Ui.Cross.new(queue_free)
	cross.position = Vector2(wide + 6.0, 0.0)
	sheet.add_child(cross)
	line(sheet, BIG, wide, Lang.t("ELÄVÄNÄ TAI KUOLLEENA"), Rect2(20, 172, 100, 7), 17, color)
	for i: int in poster["crimes"].size():
		line(sheet, BIG, wide, poster["crimes"][i], Rect2(14, 57 - i * 6.4, 112, 6.4), 19, color)
	if poster["dead"]:
		return
	if poster["mission"] >= 0:
		sheet.add_child(map_button(BIG, wide, Rect2(45, 22, 50, 9), show_map.bind(poster["mission"]), color, 19))
	else:
		line(sheet, BIG, wide, Lang.t("Olinpaikka tuntematon"), Rect2(24, 22, 92, 9), 19, color.lightened(0.2))


func _ready() -> void:
	custom_minimum_size = get_viewport_rect().size


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.65))


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		queue_free()


## Näppäimet ja rulla eivät saa kääntää kirjan sivua lapun takana.
func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		queue_free()
	elif event.is_action_pressed("ui_left") or event.is_action_pressed("ui_right") or (event is InputEventMouseButton and event.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]):
		get_viewport().set_input_as_handled()


## Taulun pieni lappu: kuva, nimi ja palkkio.
static func small(poster: Dictionary, wide: float) -> TextureRect:
	var base := paper(SMALL, absi(hash(poster["name"])) % 3, false)
	var top: RefCounted = base[0].copy()
	top.write(Lang.t("ETSITÄÄN"), 36, 86, 1, INK, true)
	top.frame(14, 41, 44, 42, INK)
	top.face(bust(poster), 15, 42, 42, 40, 2, false)
	var who := Lang.t(poster["name"])
	if Carving.span(who) <= 64:
		top.write(who, 36, 28, 1, INK, true)
	else:
		var cut := maxi(who.rfind(" "), who.rfind("-")) + 1
		top.write(who.left(cut).strip_edges(), 36, 31, 1, INK, true)
		top.write(who.substr(cut), 36, 21, 1, INK, true)
	top.write(Lang.f("%d $", poster["bounty"]), 36, 5, 2, Color("7a1810"), true)
	top.nail(36, 99, 2.4)
	if poster["dead"]:
		top.stamp(Vector2(36, 56), 1, Color("ecd8a8"))
	return Carving.picture([base[1], top.mesh(true)], SMALL, wide)


## Paperi, jonka reunat ovat kevyesti kuluneet. Isossa on taitokset, tahrat ja luodinreiät, kirjan sivu on puhdas.
static func paper(grid: Vector2i, kind: int, gray: bool) -> Array:
	var key := [grid, kind, gray]
	if _bases.has(key):
		return _bases[key]
	var noise := FastNoiseLite.new()
	noise.seed = 4 + kind
	noise.frequency = 0.03
	var fine := FastNoiseLite.new()
	fine.seed = 8 + kind
	fine.frequency = 0.6
	var out := Carving.new(grid)
	var big := grid == BIG
	var worn := 2.2 if big else 1.5   # reunojen kuluma
	for y in grid.y:
		var left := worn * (0.7 + noise.get_noise_2d(3, y * 1.6))
		var right := grid.x - 1.0 - worn * (0.7 + noise.get_noise_2d(90, y * 1.6))
		for x in grid.x:
			var low := worn * (0.7 + noise.get_noise_2d(x * 1.6, 40))
			var high := grid.y - 1.0 - worn * (0.7 + noise.get_noise_2d(x * 1.6, 170))
			var edge := minf(minf(x - left, right - x), minf(y - low, high - y))
			if gray:
				out.lay(x, y, 0, WHITE.darkened(0.03 * maxf(0.0, fine.get_noise_2d(x, y))))
				continue
			if edge < 0.0 or (big and (absf(x - 98) < 2.5 - (y - low) * 0.6 or x + grid.y - y < 7)):
				continue
			var lift := 0
			if big:   # käpristyneet kulmat
				lift = maxi(0, maxi(int((x + y - (grid.x + grid.y - 26)) / 4.0), int((14 - x - y) / 3.0)))
			var c := Color("d8b776").lerp(Color("ecd8a8"), clampf(0.45 + noise.get_noise_2d(x * 1.5, y * 1.5), 0.0, 1.0))
			c = c.lerp(Color("8a5c28"), clampf(noise.get_noise_2d(x * 1.1 + 300, y * 1.1) * 1.7 - 0.25, 0.0, 0.5))
			if fine.get_noise_2d(x, y) > 0.4:
				c = c.darkened(0.12)
			if big:
				if y in [69, 139] or x == 69:
					c = c.darkened(0.2)
				elif y in [68, 138] or x == 70:
					c = c.lightened(0.3)
				if absf(Vector2(x - 115, y - 38).length() - 11.0) < 0.8:   # kahvikupin jälki
					c = c.lerp(Color("6b3f14"), 0.4)
			if edge < 3.0:
				c = c.lerp(Color("7a4f22"), [0.45, 0.25, 0.1][int(edge)])
			out.lay(x, y, lift, c)
	if big and not gray:
		for hole: Vector2i in [Vector2i(116, 144), Vector2i(121, 135), Vector2i(17, 96)]:
			for a in range(-2, 3):
				for b in range(-2, 3):
					var far := Vector2(a, b).length()
					if far < 2.5:
						out.lay(hole.x + a, hole.y + b, -2 if far <= 1.5 else 0, Color("120a04") if far <= 1.5 else Color("6e4a22"))
	_bases[key] = [out, out.mesh()]
	return _bases[key]


## Bossin voxelit päästä hartioihin.
static func bust(poster: Dictionary) -> Dictionary:
	var look := Battle.enemy_look(poster["unit"], poster["person"])
	var body: Dictionary = Voxels.person(look)["body"]
	var sleeve: Color = look["shirt"] if look.get("top", "") == "liivi" else look["coat"]
	var out := {}
	for at: Vector3i in body:
		if at.y >= 14:
			out[at] = body[at]
	for y in range(14, 21):   # hartiat: käsivarret ovat hahmossa omia palojaan
		var chest := range(-2, 14).filter(func(x: int) -> bool: return body.has(Vector3i(x, y, 5)))
		for z: int in [4, 5, 6]:
			for x: int in [chest[0] - 2, chest[0] - 1, chest[-1] + 1, chest[-1] + 2]:
				out[Vector3i(x, y, z)] = sleeve.darkened(0.08 * float((x + y) % 2))
	return out


## Tavallista tekstiä korkokuvan päälle. at on voxeleina: vasen reuna, yläreuna, leveys, korkeus. Pitkä teksti pienenee mahtuakseen.
## Suurin kirjainkoko, jolla teksti mahtuu leveyteen.
static func fitting(text: String, room: float, size: int, least := 11) -> int:
	while size > least and ThemeDB.fallback_font.get_string_size(Lang.t(text), HORIZONTAL_ALIGNMENT_LEFT, -1, size).x > room:
		size -= 1
	return size


static func line(sheet: Control, grid: Vector2i, wide: float, text: String, at: Rect2, size: int, color: Color, center := true) -> void:
	text = Lang.t(text)
	var room := at.size * wide / (grid.x + 6)
	size = fitting(text, room.x, size)
	var out := Ui.label(text, size, color)
	out.add_theme_constant_override("outline_size", 0)
	out.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER if center else HORIZONTAL_ALIGNMENT_LEFT
	out.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	out.clip_text = true
	_seat(out, grid, wide, at, room)
	sheet.add_child(out)


static func map_button(grid: Vector2i, wide: float, at: Rect2, action: Callable, color: Color, size: int) -> Button:
	var out := Ui.button(Lang.t("Näytä kartalla"), action, true, size)
	for look: Array in [["normal", 0.0], ["hover", 0.14], ["pressed", 0.28]]:
		out.add_theme_stylebox_override(look[0], Ui.box(Color(color, look[1]), color, 0, 0))
	for key: String in ["font_color", "font_hover_color", "font_pressed_color"]:
		out.add_theme_color_override(key, color)
	_seat(out, grid, wide, at, at.size * wide / (grid.x + 6))
	return out


static func _seat(out: Control, grid: Vector2i, wide: float, at: Rect2, room: Vector2) -> void:
	var z := 1 if grid == BIG else 10   # kirjan sivut kaartuvat ylös
	var corner := Carving.spot(Vector3(at.position.x, at.position.y, z), grid, wide)
	out.position = corner
	out.size = room
	out.rotation = (Carving.spot(Vector3(at.end.x, at.position.y, z), grid, wide) - corner).angle()


## Tekee lapusta klikattavan.
static func clickable(sheet: Control, zoom: Callable) -> void:
	sheet.add_to_group("laput")
	sheet.mouse_filter = Control.MOUSE_FILTER_STOP
	sheet.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	sheet.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			sheet.accept_event()
			zoom.call())
