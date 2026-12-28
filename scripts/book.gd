extends VBoxContainer
## Avoin kirja: aukeamalla neljä bossia aakkosjärjestyksessä. Sivu vaihtuu nuolista, nuolinäppäimillä ja rullalla.

const Lang := preload("res://scripts/lang.gd")
const Ui := preload("res://scripts/ui.gd")
const Poster := preload("res://scripts/poster.gd")

const Carving := preload("res://scripts/carving.gd")

const PER_PAGE := 2
const PAGE := Vector2i(140, 170)
const GRID := Vector2i(288, 178)   # sivut ja kannen reuna
const WIDE := 1000.0

static var _base: Array   # avoin kirja: [korkokuva, mesh]

var page := 0
var _posters: Array
var _zoom: Callable
var _show_map: Callable
var _spread := CenterContainer.new()
var _number := Ui.label("", 20)
var _back: Button
var _next: Button


## zoom(lappu, true) näyttää bossin isona, show_map(i) avaa kartan tehtävän i kohdalta.
func _init(posters: Array, zoom: Callable, show_map: Callable) -> void:
	_show_map = show_map
	_posters = posters.duplicate()
	_posters.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["listed"].to_lower() < b["listed"].to_lower())
	_zoom = zoom
	add_theme_constant_override("separation", 10)
	add_child(_spread)
	_back = Ui.button(Lang.t("<  Edellinen"), turn.bind(-1))
	_next = Ui.button(Lang.t("Seuraava  >"), turn.bind(1))
	var bar := Ui.row([_back, _number, _next], 30)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	add_child(bar)
	turn(0)


func pages() -> int:
	return ceili(_posters.size() / float(PER_PAGE * 2))


func turn(step: int) -> void:
	page = clampi(page + step, 0, pages() - 1)
	_number.text = Lang.f("Aukeama %d / %d", [page + 1, pages()])
	_back.disabled = page == 0
	_next.disabled = page == pages() - 1
	for old in _spread.get_children():
		_spread.remove_child(old)
		old.queue_free()
	var base := _open_book()
	var top: RefCounted = base[0].copy()
	var here := _posters.slice(page * PER_PAGE * 2, (page + 1) * PER_PAGE * 2)
	for side in 2:
		var left := 4 + 5 + side * 147
		var names := here.slice(side * PER_PAGE, (side + 1) * PER_PAGE)
		if names.is_empty():
			continue
		var from: String = names[0]["listed"].left(1)
		var to: String = names[-1]["listed"].left(1)
		top.write(Lang.t("ETSITÄÄN ") + (from if from == to else Lang.f("%s-%s", [from, to])), left + 61, 160, 1, Poster.BLACK, true)
		top.bar(left, 156, 122, 1, Poster.BLACK)
		top.bar(left, 154, 122, 1, Poster.BLACK)
		if names.size() > 1:
			top.bar(left, 80, 122, 1, Color("9a9a96"))
	for i in here.size():
		_carve(top, here[i], _corner(i))
	var sheet := Carving.picture([base[1], top.mesh(true)], GRID, WIDE)
	_spread.add_child(sheet)
	for i in here.size():
		_words(sheet, here[i], _corner(i))


## Kuulutuksen vasen alakulma aukeaman kohdassa i.
func _corner(i: int) -> Vector2i:
	return Vector2i(9 + (i / PER_PAGE) * 147, 84 - (i % PER_PAGE) * 74)


func _carve(top: RefCounted, poster: Dictionary, at: Vector2i) -> void:
	top.frame(at.x, at.y + 15, 42, 50, Poster.BLACK, 2)
	top.face(Poster.bust(poster), at.x + 1, at.y + 16, 40, 48, 2, true)
	var who: String = poster["listed"]
	var high := at.y + 57
	if Carving.span(who) > 78 and ", " in who:   # pitkä nimi kahdelle riville
		top.write(who.get_slice(", ", 0) + ",", at.x + 45, high, 1, Poster.BLACK)
		high -= 10
		who = who.get_slice(", ", 1)
	top.write(who, at.x + 45, high, 1, Poster.BLACK)
	top.write(Lang.f("%d $", poster["bounty"]), at.x + 45, high - 18, 2, Poster.BLACK, false, 2)
	if poster["mission"] >= 0 and not poster["dead"]:
		top.frame(at.x, at.y + 3, 42, 10, Poster.BLACK)
	if poster["dead"]:
		top.stamp(Vector2(at.x + 58, at.y + 42), 2)


func _words(sheet: Control, poster: Dictionary, at: Vector2i) -> void:
	var area := Control.new()
	var a := Carving.spot(Vector3(at.x, at.y + 66, 8), GRID, WIDE)
	area.position = a
	area.size = Carving.spot(Vector3(at.x + 122, at.y + 2, 8), GRID, WIDE) - a
	Poster.clickable(area, _zoom.bind(poster, true))
	sheet.add_child(area)
	var high := at.y + (24 if Carving.span(poster["listed"]) > 78 and ", " in poster["listed"] else 34)
	var step := minf(6.2, (high - at.y - 1) / float(maxi(1, poster["crimes"].size())))
	# Kaikki rikokset samalla koolla, pisimmän mukaan, sivun viivojen sisällä
	var size: int = poster["crimes"].map(func(crime: String) -> int: return Poster.fitting(crime, 74.0 * WIDE / (GRID.x + 6), 15, 9)).reduce(func(a: int, b: int) -> int: return mini(a, b), 15)
	for i: int in poster["crimes"].size():
		Poster.line(sheet, GRID, WIDE, poster["crimes"][i], Rect2(at.x + 45, high - i * step, 74, step), size, Poster.BLACK, false)
	if poster["dead"]:
		return
	if poster["mission"] >= 0:
		sheet.add_child(Poster.map_button(GRID, WIDE, Rect2(at.x + 1, at.y + 12, 40, 8), _show_map.bind(poster["mission"]), Poster.BLACK, 15))
	else:
		Poster.line(sheet, GRID, WIDE, Lang.t("Olinpaikka tuntematon"), Rect2(at.x, at.y + 12, 42, 8), 14, Color("5a5a5a"))


## Punaiset kannet, kaartuvat valkoiset sivut ja taitteen läpi lyöty iso naula.
static func _open_book() -> Array:
	if not _base.is_empty():
		return _base
	var out := Carving.new(GRID)
	for x in GRID.x:
		var far := absf(x + 0.5 - GRID.x / 2.0)
		var bend := exp(-far / 7.0)
		var z := 3 + roundi(7.0 * (1.0 - bend))
		for y in GRID.y:
			if far < PAGE.x and y >= 4 and y < 4 + PAGE.y:
				out.lay(x, y, z, Poster.WHITE.darkened(0.35 * bend))
			else:
				out.lay(x, y, 0, Color("6e3020").darkened(0.05 * float((x * 7 + y * 13) % 5)))
	out.nail(GRID.x / 2, GRID.y / 2, 8.0)
	_base = [out, out.mesh()]
	return _base

func _input(event: InputEvent) -> void:
	var step := 0
	if event.is_action_pressed("ui_right"):
		step = 1
	elif event.is_action_pressed("ui_left"):
		step = -1
	elif event is InputEventMouseButton and event.pressed:
		step = int(event.button_index == MOUSE_BUTTON_WHEEL_DOWN) - int(event.button_index == MOUSE_BUTTON_WHEEL_UP)
	if step != 0:
		turn(step)
		get_viewport().set_input_as_handled()
