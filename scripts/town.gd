extends Node3D
## Kotikaupunki. Pyssymies kävelee vapaasti (stroll.gd). Paikan klikkaus vie ovelle ja avaa paikan näkymän.

const Rules := preload("res://scripts/rules.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Grid := preload("res://scripts/grid.gd")
const Maps := preload("res://scripts/maps.gd")
const Unit := preload("res://scripts/unit.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Ground := preload("res://scripts/ground.gd")
const Scenery := preload("res://scripts/scenery.gd")
const Biomes := preload("res://scripts/biomes.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Battle := preload("res://scripts/battle.gd")
const TravelMap := preload("res://scripts/travel_map.gd")
const PerkTree := preload("res://scripts/perk_tree.gd")
const Ui := preload("res://scripts/ui.gd")
const Creator := preload("res://scripts/creator.gd")
const Pals := preload("res://scripts/pals.gd")
const Looks := preload("res://scripts/looks.gd")
const Foes := preload("res://scripts/foes.gd")
const Pictures := preload("res://scripts/pictures.gd")
const VoxelProps := preload("res://scripts/voxel_props.gd")
const Board := preload("res://scripts/board.gd")
const Poster := preload("res://scripts/poster.gd")
const Cart := preload("res://scripts/cart.gd")
const Stroll := preload("res://scripts/stroll.gd")

const TREES := {"survival": "Survival", "craft": "Crafting", "social": "Social", "kill": "Tappopuu"}
const PLACES := {"saloon": "Saluuna", "store": "Kauppa", "guns": "Asekauppa", "doctor": "Lääkäri", "map": "Tallit", "board": "Etsintäkuulutukset"}

var _grid := Grid.new()
var _map: Dictionary
var _player: Unit
var _stroll := Stroll.new()
var _camera: Camera3D = _stroll.camera
var _root := Control.new()
var _status := Ui.label("", 24)
var _message := Ui.label("", 22, Ui.GOLD)
var _prompt := Ui.label("", 24)  # paikka, jonka ovella ollaan
var _near := ""
var _tags: Dictionary = {}       # paikka -> nimi rakennuksen yläpuolella
var _boxes: Dictionary = {}      # paikka -> rakennuksen tila, johon hiiri osuu
var _hovered := ""
var _board: Node3D               # ilmoitustaulu, vaihtuu lappujen määrän mukaan
var _sheets := -1
var _mouse := Vector2(-1, -1)
var _intro := 0.0                # ensikäynnillä kaikki nimet näkyvät hetken
var _panel: Control
var _sounds: Sounds
var _carts: Dictionary = {}      # kaupan tunnus -> kärry, tyhjenee kun ikkuna suljetaan
var _going := ""             # paikka, johon kävellään klikkauksesta
var _draft: Array = []      # koulutettavan toverin uudet perkit
var _tree := "survival"
var _shown := {"survival": "sitkea", "craft": "paja", "social": "maine", "kill": "taito"}


## Kaupungin kuva valikon taustaksi. Palauttaa solmun, jota kääntämällä kamera kiertää.
static func add_town_view(parent: Node3D, hour: float) -> Node3D:
	var map := Maps.home_town()
	var grid := Grid.new()
	Maps.fill(map, grid)
	_build(parent, map, grid, hour)
	var pivot := Node3D.new()
	pivot.position = Vector3(18, 0, 12)
	var camera := Camera3D.new()
	camera.position = Vector3(0, 9, 19)
	camera.rotation.x = deg_to_rad(-24)
	camera.fov = 45
	pivot.add_child(camera)
	parent.add_child(pivot)
	return pivot


static func _build(parent: Node3D, map: Dictionary, grid: Grid, hour: float) -> void:
	var ground := Ground.new()
	parent.add_child(ground)
	ground.setup(grid.size, Maps.ground_kinds(map), Biomes.of(map["biome"]))
	Maps.add_models(grid, parent)
	var scenery := Scenery.new()
	parent.add_child(scenery)
	scenery.setup(grid.size, hour, map)
	var horse := Voxels.build(VoxelProps.thing("horse"))
	parent.add_child(horse)
	horse.position = Unit.cell_to_world(Vector3i(31, 17, 0))
	horse.rotation.y = deg_to_rad(100)


func _ready() -> void:
	var sounds := Sounds.new()
	add_child(sounds)
	sounds.loop("music")
	_sounds = sounds
	Battle.mission = {}
	_map = Maps.home_town()
	var start: Vector3i = Maps.fill(_map, _grid)[0][1]
	_build(self, _map, _grid, 10.0 + Campaign.number("day") * 3 % 9)
	_dress(start)
	add_child(_stroll)
	_stroll.arrived.connect(_arrive)

	var layer := CanvasLayer.new()
	add_child(layer)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_root)
	for id: String in PLACES:
		var tag := Ui.label(PLACES[id], 26)
		tag.add_theme_constant_override("outline_size", 9)
		tag.modulate.a = 0.0
		_root.add_child(tag)
		_tags[id] = tag
		_boxes[id] = Board.SPOT if id == "board" else _box_of(_map["buildings"][id])
	_stroll.setup(_grid, _boxes.keys().filter(func(id: String) -> bool: return id != "board").map(func(id: String) -> AABB: return _boxes[id]))
	_prompt.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 110)
	_prompt.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_prompt.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_prompt.add_theme_constant_override("outline_size", 9)
	_root.add_child(_prompt)
	if not Campaign.state.get("town_seen", true):
		_intro = 3.0
		Campaign.state["town_seen"] = true
		Campaign.save()   # nimet esitellään vain kerran
	Campaign.state["town_seen"] = true
	_status.position = Vector2(24, 20)
	_root.add_child(_status)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 140)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.add_child(_message)
	_news()
	var bar := Ui.row([
		Ui.button("Perkit", open.bind("perks")), Ui.button("Aseet", open.bind("arms")), Ui.button("Valmistus", open.bind("craft")), Ui.button("Hahmo", open.bind("person")), Ui.button("Farmi", open.bind("farm")),
		Ui.button("Hautausmaa", func() -> void: get_tree().change_scene_to_file("res://graveyard.tscn")),
		Ui.button("Tallenna ja lopeta", to_menu)])
	_root.add_child(bar)
	bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	bar.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var deeds: Dictionary = Campaign.state.get("deeds", {})
	if deeds.has("friend"):
		var friend := Unit.new()
		_grid.blocked[Vector3i(20, 16, 0)] = "Ystävä"
		friend.setup("civilian", Vector3i(20, 16, 0), Voxels.person(Looks.marked("civilian", Looks.known(deeds["friend"]))), Ui.PAPER)
		add_child(friend)
		friend.hide_marker()
		friend.face(_player.cell)
		_say("%s: \"Hei, %s! En unohda, että autoit minua.\"" % [deeds["friend"], _player.display_name])
	_refresh()
	_process.call_deferred(0.0)


## Pelaajan hahmo kaupungissa. Tehdään uudelleen, kun ulkonäkö vaihtuu.
func _dress(at: Vector3i) -> void:
	var spot: Variant = null if _player == null else _player.position
	if _player != null:
		_player.queue_free()
	_player = Unit.new()
	_player.setup("player", at, Voxels.person(Battle.player_look(Campaign.state.get("person", {}))), Ui.PAPER)
	if Campaign.name_of(Campaign.state) != "":
		_player.display_name = Campaign.name_of(Campaign.state)
		_player.heal(0)
	add_child(_player)
	_player.hide_marker()
	if spot != null:
		_player.position = spot
	_stroll.player = _player


## Hiukset ja vaatteet. Vanhan tallennuksen hahmon voi muokata kerran kokonaan.
func _wardrobe() -> void:
	close()
	var person: Dictionary = Campaign.state.get("person", {})
	var creator := Creator.new(person, person.has("look"), Campaign.weapons())
	creator.cancelled.connect(open.bind("person"))
	creator.done.connect(func(look: Dictionary) -> void:
		person["look"] = look
		Campaign.state["person"] = person
		Campaign.save()
		_dress(_player.cell)
		open("person"))
	_root.add_child(creator)
	_panel = creator


func _process(delta: float) -> void:
	if not is_inside_tree():
		return   # näkymä vaihtui juuri tässä ruudussa
	_intro = maxf(0.0, _intro - delta)
	_stroll.frozen = _panel != null
	_near = "" if _panel != null or _going != "" else _door_near()
	_prompt.text = "" if _near == "" else "%s   F: avaa" % PLACES[_near]
	var over := "" if _panel != null or get_viewport().gui_get_hovered_control() != null else _place_at(_mouse)
	if over != _hovered:
		_hovered = over
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if over != "" else Input.CURSOR_ARROW)
	for id: String in _tags:
		var tag: Label = _tags[id]
		var shown := _panel == null and (id == _hovered or _intro > 0.0)
		tag.modulate.a = move_toward(tag.modulate.a, 1.0 if shown else 0.0, delta * (6.0 if _panel != null or _intro <= 0.0 and id == _hovered else 3.0))
		if _panel != null or _camera.is_position_behind(_boxes[id].get_center()):
			tag.modulate.a = 0.0
		var box: AABB = _boxes[id]
		var at := _camera.unproject_position(box.position + Vector3(box.size.x / 2.0, box.size.y, box.size.z / 2.0))
		tag.position = (at - Vector2(tag.size.x / 2.0, tag.size.y)).clamp(Vector2(8, 8), _root.size - tag.size - Vector2(8, 8))


## Rakennuksen tila katon harjaan asti.
func _box_of(plot: Rect2i) -> AABB:
	var top := 0
	for level: Dictionary in [_grid.props, _grid.floors]:
		for c: Vector3i in level:
			if plot.has_point(Vector2i(c.x, c.y)):
				top = maxi(top, c.z)
	return AABB(Vector3(plot.position.x, 0, plot.position.y), Vector3(plot.size.x, Unit.cell_to_world(Vector3i(0, 0, top)).y + 1.0, plot.size.y))


## Paikka ruudun kohdassa, "" jos siinä ei ole rakennusta.
func _place_at(at: Vector2) -> String:
	var from := _camera.project_ray_origin(at)
	var along := _camera.project_ray_normal(at)
	var best := ""
	var nearest := INF
	for id: String in _boxes:
		if _stroll.is_ghost(_boxes[id]):
			continue   # läpikuultavan rakennuksen läpi klikataan maata
		var hit: Variant = (_boxes[id] as AABB).intersects_ray(from, along)
		if hit != null and from.distance_to(hit) < nearest:
			nearest = from.distance_to(hit)
			best = id
	return best


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position


func _unhandled_input(event: InputEvent) -> void:
	if _panel != null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := _place_at(event.position)
		if id != "":
			go_to(id)
		else:
			_walk_to_point(event.position)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F and _near != "":
		_face_door(_near)
		open(_near)


## Paikka, jonka oven vieressä hahmo on.
func _door_near() -> String:
	var best := ""
	var nearest := 1.7
	for id: String in PLACES:
		var away: float = _player.position.distance_to(Unit.cell_to_world(_map["doors"][id]))
		if away < nearest:
			nearest = away
			best = id
	return best


## Kävelee klikattuun maan kohtaan tai sen viereen.
func _walk_to_point(at: Vector2) -> void:
	var hit: Variant = Plane(Vector3.UP, 0.0).intersects_ray(_camera.project_ray_origin(at), _camera.project_ray_normal(at))
	if hit == null:
		return
	var c := Vector3i(floori(hit.x), floori(hit.z), 0)
	if not _grid.is_free(c):
		c = _grid.nearest_free(c)
	if _grid.in_bounds(c) and Vector2(c.x + 0.5 - hit.x, c.y + 0.5 - hit.z).length() < 2.5:
		_going = ""
		_stroll.walk_to(c)


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


## Kertoo odottavat ilmoitukset. said = mitä muuta sanotaan samalla.
func _news(said := "") -> void:
	if Campaign.wanted().size() > Board.LIMIT and not Campaign.state.has("book_seen"):
		Campaign.state["book_seen"] = true
		Campaign.tell("Sheriffiltä loppuivat naulat.")
	if Campaign.state.has("notice"):
		said += ("\n" if said != "" else "") + Campaign.state["notice"]
		Campaign.state.erase("notice")
		Campaign.save()
	if said != "":
		_say(said)


func _refresh() -> void:
	var s := Campaign.state
	if Campaign.wanted().size() != _sheets:
		_sheets = Campaign.wanted().size()
		if _board != null:
			_board.queue_free()
		_board = Board.add_to(self, _sheets)
	_status.text = "Pölylaakso, päivä %d%s\n%d $   HP %d / %d   Taso %d (%d / %d XP)\nTNT %d   Siteitä %d%s" % [
		Campaign.number("day"), "   Ironman" if s["ironman"] else "", Campaign.number("money"), Campaign.number("hp"), Campaign.max_hp(),
		Campaign.number("level"), Campaign.number("xp"), Campaign.xp_needed(), Campaign.number("tnt"), Campaign.number("bandages"),
		"\nUusi perkki valittavana!" if Campaign.number("points") + Campaign.number("kill_points") > 0 else ""]
	for pal: Dictionary in s["pals"]:
		_status.text += "\n%s: HP %d / %d" % [Campaign.name_of(pal), int(pal["hp"]), Pals.max_hp(pal)]


func _say(text: String) -> void:
	_message.text = text


func to_menu() -> void:
	Campaign.save()
	get_tree().change_scene_to_file("res://main.tscn")


func go_to(id: String) -> void:
	if _panel != null:
		return
	_say("")
	_going = id if _stroll.walk_to(_map["doors"][id]) else ""


func _arrive() -> void:
	var id := _going
	_going = ""
	if id != "" and _panel == null:
		_face_door(id)
		open(id)


func _face_door(id: String) -> void:
	_player.face(_player.cell + (Vector3i(0, 1, 0) if id in ["map", "guns"] else Vector3i(0, -1, 0)))


# --- Paikkojen näkymät ---

func close() -> void:
	_carts.clear()
	_shut()


func _shut() -> void:
	if _panel != null:
		_panel.queue_free()
		_panel = null
	_refresh()


func open(id: String) -> void:
	_going = ""
	_stroll.stop()
	_shut()
	match id:
		"map":
			var map := TravelMap.new(Campaign.state["missions"])
			map.closed.connect(close)
			map.chosen.connect(_leave)
			map.retired.connect(func() -> void:
				Campaign.bury("", {}, "", true)
				get_tree().change_scene_to_file("res://graveyard.tscn"))
			_root.add_child(map)
			_panel = map
		"saloon": _saloon()
		"board":
			var sheets := _begin("Etsintäkuulutukset", 1140)
			var show_map := func(i: int) -> void:
				open("map")
				_panel.select(i)
			Board.fill(sheets, Campaign.wanted(), func(poster: Dictionary, gray: bool) -> void:
				_panel.add_child(Poster.new(poster, gray, show_map)), show_map)
			sheets.add_child(Ui.button("Sulje", close))
		"pals": _pals()
		"black": _black_market()
		"store": _store()
		"doctor": _doctor()
		"perks": _perks()
		"arms": _arms()
		"guns": _gun_shelf()
		"smith": _smith()
		"craft": _craft()
		"person": _person()
		"farm": _farm()


func _begin(title: String, width: float) -> VBoxContainer:
	var made := Ui.panel(_root, title, width)
	_panel = made[0]
	return made[1]


## Varoittaa ennen lähtöä, jos toveri on huonossa kunnossa.
func _leave(mission: Dictionary) -> void:
	var weak := Pals.weak()
	if weak.is_empty():
		travel(mission)
		return
	close()
	var box := _begin("Toveri on haavoittunut", 700)
	for pal: Dictionary in weak:
		box.add_child(Ui.label("%s: HP %d / %d" % [Campaign.name_of(pal), int(pal["hp"]), Pals.max_hp(pal)], 21, Color("ff9a70")))

	box.add_child(Ui.row([Ui.button("Lähde silti", travel.bind(mission)), Ui.button("Lääkäriin", open.bind("doctor")), Ui.button("Takaisin karttaan", open.bind("map"))]))


func travel(mission: Dictionary) -> void:
	Battle.mission = Campaign.travel(mission)
	get_tree().change_scene_to_file("res://battle.tscn")


## Tekee toiminnon ja avaa saman näkymän uudelleen, jotta hinnat ja määrät päivittyvät.
func _do(id: String, action: Callable, said: String) -> void:
	var before := Campaign.number("money")
	if action.call() != false:
		_news(said)
	if Campaign.number("money") != before:
		_sounds.play("cash", _camera.global_position + _camera.global_basis * Vector3(0, -2, -8))
	open(id)


# --- Ostoskärry ---

func _cart(shop: String) -> Cart:
	if not _carts.has(shop):
		_carts[shop] = Cart.new()
	return _carts[shop]


## Kaupan ikkuna: tavarat vasemmalla, kärry oikealla. Palauttaa tavaroiden laatikon.
func _shop_window(shop: String, title: String, width: float) -> VBoxContainer:
	var box := _begin(title, width + 390.0)
	var goods := VBoxContainer.new()
	goods.add_theme_constant_override("separation", 5)
	goods.custom_minimum_size.x = width
	var side := PanelContainer.new()
	side.custom_minimum_size.x = 360
	side.add_theme_stylebox_override("panel", Ui.box(Color(0.1, 0.06, 0.03, 0.8), Color("6e4d2a"), 2, 14))
	var column := VBoxContainer.new()
	side.add_child(column)
	box.add_child(Ui.row([goods, side], 24))
	goods.add_child(_money())
	var cart := _cart(shop)
	column.add_child(Ui.label("Kärry", 24, Ui.GOLD))
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in cart.lines.size():
		var line: Dictionary = cart.lines[i]
		var words := Ui.label("%s%s" % [Cart.name_of(line), " x %d" % line["count"] if line["count"] > 1 else ""], 16, Ui.PAPER, 130)
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var parts: Array = [Pictures.of(line["id"], 26.0), words, Ui.label("%d $" % (Cart.price_of(line) * line["count"]), 16), Ui.button("−", _uncart.bind(shop, i), true, 15)]
		list.add_child(Ui.row(parts, 6))
		if Rules.section("weapons").has(Rules.base(line["id"])) and Rules.tier(line["id"]) > 0:
			list.add_child(Ui.label(Rules.mod_text(line["id"]), 14, Ui.FADED.lightened(0.25), 300))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 260
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.add_child(list)
	column.add_child(scroll)
	column.add_child(Ui.label("Yhteensä %d $" % cart.total(), 20))
	column.add_child(Ui.label("Rahaa jää %d $" % cart.left(), 18, Ui.PAPER if cart.left() >= 0 else Color("ff9a70")))
	column.add_child(Ui.row([Ui.button("Maksa", _checkout.bind(shop), not cart.lines.is_empty() and cart.left() >= 0), Ui.button("Tyhjennä", _empty_cart.bind(shop), not cart.lines.is_empty())]))
	return goods


## Nappi, joka lisää tavaran kärryyn tai kertoo, miksi ei voi.
func _add_button(shop: String, kind: String, id: String, index := -1, size := 20) -> Button:
	var why := _cart(shop).why_not(kind, id, index)
	return Ui.button(why if why != "" else "%d $" % Cart.price_of({"kind": kind, "id": id}), func() -> void:
		_cart(shop).add(kind, id, index)
		open(shop), why == "", size)


func _uncart(shop: String, at: int) -> void:
	_cart(shop).remove(at)
	open(shop)


func _empty_cart(shop: String) -> void:
	_carts.erase(shop)
	open(shop)


func _checkout(shop: String) -> void:
	var names: Array = _cart(shop).lines.map(func(line: Dictionary) -> String: return Cart.name_of(line) + (" x %d" % line["count"] if line["count"] > 1 else ""))
	_do(shop, _cart(shop).pay, "Ostit: %s" % ", ".join(names))


func _money() -> Label:
	return Ui.label("Rahaa %d $" % Campaign.number("money"), 22, Ui.GOLD)


func _saloon() -> void:
	var box := _begin("Saluuna", 720)
	box.add_child(_money())
	var deeds: Dictionary = Campaign.state["deeds"]
	var price := Campaign.rest_price()
	if deeds.has("barman"):
		box.add_child(Ui.label("Baarimikko %s: \"%s\"" % [deeds["barman"], "Sinä pelastit minut. Tämä yö on ilmainen!" if deeds.has("free_night") else "Tervetuloa takaisin, ystävä."], 19, Ui.PAPER, 660))
	box.add_child(Ui.offer("Oma sänky farmilla" if Campaign.has_room("bed") else "Huone yöksi", "Täydet HP:t. Päivä vaihtuu.",
			Ui.button("Et ole väsynyt" if not Campaign.can_sleep() else "%d $" % price if price > 0 else "Ilmainen", _do.bind("saloon", _rest, "Nukuit hyvin"), Campaign.can_sleep() and Campaign.number("money") >= price)))
	box.add_child(Ui.offer("Heinissä tallissa", "Parantaa HP:ta. Päivä vaihtuu.",
			Ui.button("Ilmainen" if Campaign.can_sleep() else "Et ole väsynyt", _do.bind("saloon", _sleep_rough, "Heräsit heinä suussa"), Campaign.can_sleep())))
	box.add_child(Ui.label("HP %d / %d" % [Campaign.number("hp"), Campaign.max_hp()], 20))
	box.add_child(Ui.offer("Toverit", "Palkkaa taistelija rinnallesi." if Pals.limit() > 0 else "Vaatii Social-puun perkin Toveri.", Ui.button("Toverit", open.bind("pals"), Pals.limit() > 0)))
	box.add_child(Ui.button("Takaisin", close))


func _rest() -> bool:
	if not Campaign.rest():
		return false
	Pals.rest()
	Campaign.save()
	return true


func _sleep_rough() -> bool:
	if not Campaign.sleep_rough():
		return false
	Pals.rough()
	Campaign.save()
	return true


## Omat toverit ja kolme ehdokasta.
func _pals() -> void:
	var box := _begin("Toverit", 1180)
	box.add_theme_constant_override("separation", 7)
	box.add_child(_money())
	var pals: Array = Campaign.state["pals"]
	for i in pals.size():
		var pal: Dictionary = pals[i]
		var buttons: Array = []
		var with := Campaign.effects()
		if with.has("pal_gun"):
			var guns := Pals.guns_for()
			if pal["gun"] != "" and not pal["gun"] in guns:
				guns.append(pal["gun"])
			var next: String = guns[(guns.find(pal["gun"]) + 1) % guns.size()]
			buttons.append(Ui.button("Ase: %s" % (Rules.weapon(pal["gun"])["name"].to_lower() if pal["gun"] != "" else "revolveri"), _do.bind("pals", Pals.give_gun.bind(i, next), "Ase vaihdettiin"), guns.size() > 1, 15))
		if with.has("train"):
			buttons.append(Ui.button("Koulutettu" if pal["trained"] else "Kouluta", _train.bind(i, "survival", "", true), not pal["trained"], 15))
		buttons.append(Ui.button("Erota", _do.bind("pals", Pals.dismiss.bind(i), "%s lähti" % Campaign.name_of(pal)), true, 15))
		box.add_child(_pal_row(pal, buttons))
		for injury: String in pal["injuries"]:
			var price := Campaign.doctor_price()
			box.add_child(Ui.row([Ui.label("Vamma: %s" % Rules.section("injuries")[injury]["name"], 16, Color("ff9a70"), 300), Ui.button("Lääkäri %d $" % price, _do.bind("pals", Pals.heal.bind(i, injury), "Vamma parani"), Campaign.number("money") >= price, 15)]))
	box.add_child(Ui.label("Tarjolla (paikkoja %d / %d)" % [pals.size(), Pals.limit()], 20, Ui.GOLD))
	for i in Pals.candidates().size():
		var pal: Dictionary = Pals.candidates()[i]
		box.add_child(_pal_row(pal, [Ui.button("Palkkaa %d $" % Pals.price(pal), _do.bind("pals", Pals.hire.bind(i), "Palkkasit: %s" % Campaign.name_of(pal)), pals.size() < Pals.limit() and Campaign.number("money") >= Pals.price(pal), 16)]))
	box.add_child(Ui.button("Takaisin", open.bind("saloon")))


func _pal_row(pal: Dictionary, buttons: Array) -> HBoxContainer:
	var words := Ui.label("HP %d / %d. %s" % [int(pal["hp"]), Pals.max_hp(pal), ", ".join(perk_names(pal["perks"], "perks"))], 16, Ui.PAPER, 560)
	return Ui.row([Ui.label(Campaign.name_of(pal), 19, Ui.GOLD.lightened(0.3), 200), words] + buttons, 10)


## Koulutus: perkkien määrä pysyy samana.
func _train(index: int, tree: String, picked := "", fresh := false) -> void:
	var pal: Dictionary = Campaign.state["pals"][index]
	if fresh:
		_draft = pal["perks"].duplicate()
	close()
	var box := _begin("%s: koulutus" % Campaign.name_of(pal), 1240)
	box.add_theme_constant_override("separation", 7)
	var buttons: Array = []
	for id: String in TREES:
		buttons.append(Ui.button(TREES[id], _train.bind(index, id), id != tree, 18))
	buttons.append(Ui.label("Perkkejä %d / %d" % [_draft.size(), pal["perks"].size()], 20, Ui.GOLD))
	box.add_child(Ui.row(buttons))
	var gun: String = "revolver"
	var view := PerkTree.new(tree, picked, _draft, true)
	view.picked.connect(func(id: String) -> void:
		if Campaign.is_open(id, _draft):
			if not Foes.usable(id, gun):
				_say("Toveri ei hyödy tästä perkistä")
			elif _draft.size() >= pal["perks"].size():
				_say("Poista ensin jokin perkki klikkaamalla sitä")
			else:
				_draft = _draft + [id]
		elif id in _draft:
			_draft = Campaign.forget(id, _draft)
		_train(index, tree, id))
	box.add_child(view)
	var text := Ui.label("Klikkaa perkkiä lisätäksesi tai poistaaksesi sen. Koulutuksen voi tehdä vain kerran." if picked == "" else "%s: %s" % [Rules.section("perks")[picked]["name"], Rules.section("perks")[picked]["text"]], 17, Ui.PAPER, 1160)
	text.custom_minimum_size.y = 74
	box.add_child(text)
	box.add_child(Ui.row([Ui.button("Vahvista koulutus", _do.bind("pals", Pals.train.bind(index, _draft), "Koulutus on valmis"), _draft.size() == pal["perks"].size()), Ui.button("Peru", open.bind("pals"))]))


## Harvinaiset varusteet ja yksi tason II ase.
func _black_market() -> void:
	var box := _shop_window("black", "Pimeä kauppa", 1040)
	for id: String in Rules.section("gear"):
		if Rules.section("gear")[id].get("rare", false):
			_gear_row(box, id, "black")
	var shelf: Array = Campaign.state["guns"].get("black", [])
	for i in shelf.size():
		box.add_child(_gun_row(shelf[i], [_add_button("black", "black", shelf[i], i, 15)]))
	box.add_child(Ui.label("Varasto vaihtuu joka vuorokausi.", 16, Ui.FADED.lightened(0.25)))
	box.add_child(Ui.button("Takaisin", open.bind("store")))


func _gear_row(box: Control, id: String, place: String) -> void:
	var item: Dictionary = Rules.section("gear")[id]
	box.add_child(Ui.offer(item["name"], item["text"], _add_button(place, "gear", id), Pictures.of(id)))


func _store() -> void:
	var box := _shop_window("store", "Kauppa", 860)
	for id: String in Rules.section("shop"):
		var item: Dictionary = Rules.section("shop")[id]
		var stock := Campaign.in_stock(id)
		box.add_child(Ui.offer("%s   %d / %d" % [item["name"], Campaign.number(id), Campaign.max_of(id)], item["text"] + ("" if stock < 0 else " Varastossa %d." % stock),
				_add_button("store", "item", id), Pictures.of(id)))
	box.add_child(Ui.label("Varasto vaihtuu joka vuorokausi.", 16, Ui.FADED.lightened(0.25)))
	for id: String in Rules.section("gear"):
		if not Rules.section("gear")[id].get("rare", false):
			_gear_row(box, id, "store")
	box.add_child(Ui.row(([Ui.button("Takahuone", open.bind("black"))] if Campaign.effects().has("black") else []) + [Ui.button("Takaisin", close)]))


func _doctor() -> void:
	var box := _begin("Lääkäri", 760)
	var price := Campaign.doctor_price()
	box.add_child(_money())
	if Campaign.state["injuries"].is_empty():
		box.add_child(Ui.label("Olet terve.", 20))
	for id: String in Campaign.state["injuries"]:
		var injury: Dictionary = Rules.section("injuries")[id]
		box.add_child(Ui.offer(injury["name"], injury["text"], Ui.button("Paranna %d $" % price,
				_do.bind("doctor", Campaign.heal_injury.bind(id), "Parani: %s" % injury["name"]), Campaign.number("money") >= price)))
		if Campaign.number("kits") > 0:
			box.add_child(Ui.offer("", "Tai hoida se itse", Ui.button("Leikkaussarja",
					_do.bind("doctor", Campaign.use_kit.bind(id), "Parani: %s" % injury["name"]))))
	var pals: Array = Campaign.state["pals"]
	if not pals.is_empty():
		box.add_child(Ui.label("Toverit", 20, Ui.GOLD))
	for i in pals.size():
		var pal: Dictionary = pals[i]
		var who := Campaign.name_of(pal)
		var hurt := int(pal["hp"]) < Pals.max_hp(pal)
		box.add_child(Ui.offer(who, "HP %d / %d" % [int(pal["hp"]), Pals.max_hp(pal)], Ui.button("Hoida %d $" % Pals.treat_price() if hurt else "Terve",
				_do.bind("doctor", Pals.treat.bind(i), "%s on taas kunnossa" % who), hurt and Campaign.number("money") >= Pals.treat_price())))
		for id: String in pal["injuries"]:
			var injury: Dictionary = Rules.section("injuries")[id]
			box.add_child(Ui.offer("%s: %s" % [who, injury["name"].to_lower()], injury["text"], Ui.button("Paranna %d $" % price,
					_do.bind("doctor", Pals.heal.bind(i, id), "Parani: %s" % injury["name"]), Campaign.number("money") >= price)))
	box.add_child(Ui.button("Takaisin", close))


func _perks() -> void:
	var kill := _tree == "kill"
	var id: String = _shown[_tree]
	var box := _begin("Perkit: %s" % TREES[_tree], 1240)
	box.add_theme_constant_override("separation", 7 if kill else 12)
	var per_point := int(Rules.section("campaign")["kills_per_point"])
	box.add_child(Ui.row([
		Ui.button("Survival (%d)" % Campaign.number("points"), _show_tree.bind("survival"), _tree != "survival", 18),
		Ui.button("Crafting (%d)" % Campaign.number("points"), _show_tree.bind("craft"), _tree != "craft", 18),
		Ui.button("Social (%d)" % Campaign.number("points"), _show_tree.bind("social"), _tree != "social", 18),
		Ui.button("Tappopuu (%d)" % Campaign.number("kill_points"), _show_tree.bind("kill"), not kill, 18),
		Ui.label("Pisteitä %d. Yksi piste %d taposta, nyt %d / %d." % [Campaign.number("kill_points"), per_point, Campaign.number("kills") % per_point, per_point] if kill
				else "Pisteitä %d, yksi jokaisesta tasosta." % Campaign.number("points"), 20, Ui.GOLD)]))
	var tree := PerkTree.new(_tree, id)
	tree.picked.connect(_show_perk)
	box.add_child(tree)
	var perk: Dictionary = Rules.section("perks")[id]
	var levels := int(perk.get("levels", 1))
	var word := "Opettele"
	if Campaign.level_of(id) >= levels:
		word = "Opittu"
	elif perk.get("soon", false):
		word = "Tulossa"
	var text := Ui.label(perk["text"], 18 if not kill else 17, Ui.PAPER, 960)
	text.custom_minimum_size.y = 74
	var words := VBoxContainer.new()
	words.add_child(Ui.label(perk["name"] + ("   taso %d / %d" % [Campaign.level_of(id), levels] if levels > 1 else "") + ("   (valitse yksi samasta ryhmästä)" if perk.has("group") else ""), 21, Ui.GOLD))
	words.add_child(text)
	var learn := Ui.button(word, _do.bind("perks", Campaign.learn.bind(id), "Opit: %s" % perk["name"]), Campaign.can_learn(id))
	learn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	learn.custom_minimum_size.x = 170
	box.add_child(Ui.row([words, learn], 40))
	box.add_child(Ui.button("Takaisin", close))


func _show_tree(tree: String) -> void:
	_tree = tree
	open("perks")


func _show_perk(id: String) -> void:
	_tree = Rules.section("perks")[id]["tree"]
	_shown[_tree] = id
	open("perks")


## Aseiden luvut yhdellä rivillä.
static func weapon_text(id: String) -> String:
	var data := Rules.weapon(id)
	var parts: Array[String] = ["vaurio %d-%d" % [data["damage"][0], data["damage"][1]]]
	if data.has("capacity"):
		parts.append("lipas %d" % int(data["capacity"]))
	if data.has("optimal_range"):
		parts.append("etäisyys %s%d" % ["4-" if data.has("optimal_min") else "", int(data["optimal_range"])])
	if data.has("cone_deg"):
		parts.append("kartio %d°" % int(data["cone_deg"]))
	if int(data.get("hit", 0)) != 0:
		parts.append("%+d osumiin" % int(data["hit"]))
	parts.append({"elephant": "2 toimintoa, 3x suojiin", "bow": "äänetön, 1 laukaus vuorossa", "knife": "voi heittää 4 ruutua",
			"axe": "isku kolmeen ruutuun", "pick": "5x suojiin", "machete": "kaksi iskua, kumpikin %d" % int(data.get("double_hit", 0))}.get(Rules.base(id), ""))
	return ", ".join(parts.filter(func(p: String) -> bool: return p != ""))


## Omat aseet. Kaupan asehyllyllä voi myös ostaa ja myydä.
## Mitkä aseet otetaan mukaan. Ostaminen ja parantaminen ovat asekaupassa.
func _arms() -> void:
	var box := _begin("Aseet", 1100)
	box.add_theme_constant_override("separation", 5)
	var dual: bool = Campaign.effects().has("dual")
	for group: Array in [["Yhden käden", "one"], ["Kahden käden", "two"], ["Lähitaistelu", "melee"]]:
		box.add_child(Ui.label(group[0], 18, Ui.GOLD))
		for slot: String in Campaign.state["arms"]:
			var id: String = Campaign.state["arms"][slot]
			if id != "" and slot.trim_suffix("2") == group[1]:
				box.add_child(_gun_row(id, [Ui.label("mukana" if slot != "one2" else ("toisessa kädessä" if dual else "odottaa perkkiä"), 16, PerkTree.LEARNED)]))
		for id: String in _unique(Campaign.state["stash"]):
			if Rules.weapon(id)["class"] != group[1]:
				continue
			var buttons: Array = [Ui.button("Ota mukaan", _do.bind("arms", Campaign.carry.bind(id, group[1]), "Mukana: %s" % Rules.weapon(id)["name"]), true, 15)]
			if group[1] == "one" and dual:
				buttons.append(Ui.button("Toiseen käteen", _do.bind("arms", Campaign.carry.bind(id, "one2"), "Toisessa kädessä: %s" % Rules.weapon(id)["name"]), true, 15))
			box.add_child(_gun_row(id, buttons))
	var packed: bool = Campaign.state["arms"]["melee"] == ""
	for i in Campaign.state["knives"].size():
		var side: Array = []
		if not packed and i == 0:
			side.append(Ui.button("Ota puukot mukaan", _do.bind("arms", Campaign.carry_knives, "Mukana: puukot"), true, 15))
		else:
			side.append(Ui.label("mukana" if packed else "varastossa", 16, PerkTree.LEARNED if packed else Ui.FADED.lightened(0.25)))
		box.add_child(_gun_row(Rules.knife_id(Campaign.state["knives"][i]), side))
	box.add_child(Ui.button("Takaisin", close))


static func _unique(list: Array) -> Array:
	var out: Array = []
	for id: String in list:
		if not id in out:
			out.append(id)
	return out


## Aseen nimi, luvut ja parannukset sekä napit oikealla.
func _gun_row(id: String, buttons: Array) -> HBoxContainer:
	var numbers := Ui.label(weapon_text(id) + ("\n" + Rules.mod_text(id) if Rules.tier(id) > 0 else ""), 15, Ui.FADED.lightened(0.25))
	numbers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Ui.row([Pictures.of(id, 32.0), Ui.label(Rules.weapon(id)["name"], 18, Ui.GOLD.lightened(0.3) if Rules.tier(id) > 0 else Ui.PAPER, 200), numbers] + buttons, 8)


## Asekaupan arvottu hylly.
func _gun_shelf() -> void:
	var box := _shop_window("guns", "Asekauppa", 1100)
	for part: Array in [["Ampuma-aseet", "guns"], ["Lähitaistelu", "blades"]]:
		box.add_child(Ui.label(part[0], 18, Ui.GOLD))
		var shelf: Array = Campaign.state["guns"][part[1]]
		for i in shelf.size():
			box.add_child(_gun_row(shelf[i], [_add_button("guns", part[1], shelf[i], i, 15)]))
		if shelf.is_empty():
			box.add_child(Ui.label("Loppuunmyyty", 16, Ui.FADED))
	box.add_child(_gun_row("knife", [_add_button("guns", "knife", "knife", -1, 15)]))
	box.add_child(Ui.label("Hylly vaihtuu joka vuorokausi.", 16, Ui.FADED.lightened(0.25)))
	box.add_child(Ui.row([Ui.button("Omat aseet: myy ja paranna", open.bind("smith")), Ui.button("Takaisin", close)]))


## Omat aseet: myynti, tierin nosto, parannuksen arpominen uudelleen ja haulikon sahaaminen.
func _smith() -> void:
	var box := _begin("Aseseppä", 1180)
	box.add_theme_constant_override("separation", 6)
	box.add_child(_money())
	var smith := int(Campaign.effects().get("smith", 0))
	box.add_child(Ui.label(["Perkillä Asemuutokset aseen voi nostaa tasolle I ja perkillä Mestariase tasolle II.", "Voit nostaa aseen tasolle I.", "Voit nostaa aseen tasolle II."][mini(2, smith)]
			+ " Yhden parannuksen arpominen uudelleen maksaa %d $." % Campaign.reroll_price(), 16, Ui.FADED.lightened(0.25)))
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 8)
	for slot: String in Campaign.state["arms"]:
		if Campaign.state["arms"][slot] != "":
			_smith_row(list, ["arms", slot])
	for i in Campaign.state["stash"].size():
		_smith_row(list, ["stash", i])
	for i in Campaign.state["knives"].size():
		_smith_row(list, ["knives", i])
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size.y = 470
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.add_child(list)
	box.add_child(scroll)
	box.add_child(Ui.row([Ui.button("Hyllyyn", open.bind("guns")), Ui.button("Takaisin", close)]))


func _smith_row(list: Control, where: Array) -> void:
	var id := Campaign.gun_at(where)
	var money := Campaign.number("money")
	var buttons: Array = []
	if Campaign.can_upgrade(id):
		buttons.append(Ui.button("Nosta tasoa %d $" % Campaign.upgrade_price(id), _do.bind("smith", Campaign.upgrade.bind(where), "Ase parani"), money >= Campaign.upgrade_price(id), 15))
	if where[0] == "stash":
		if Rules.base(id) == "shotgun" and Campaign.effects().has("smith"):
			buttons.append(Ui.button("Sahaa", _do.bind("smith", Campaign.saw.bind(where[1]), "Haulikko on nyt sahattu"), true, 15))
		buttons.append(Ui.button("Myy %d $" % Campaign.sell_price(id), _do.bind("smith", Campaign.sell_weapon.bind(id), "Myit: %s" % Rules.weapon(id)["name"]), true, 15))
	elif where[0] == "knives" and Rules.tier(id) > 0:
		buttons.append(Ui.button("Myy %d $" % Campaign.sell_price(id), _do.bind("smith", Campaign.sell_knife.bind(where[1]), "Myit puukon"), true, 15))
	elif where[0] == "arms":
		buttons.append(Ui.label("mukana", 16, PerkTree.LEARNED))
	list.add_child(_gun_row(id, buttons))
	var mods := Rules.mods(id)
	if not mods.is_empty():
		var row: Array = [Ui.label("Arvo uudelleen:", 15, Ui.FADED.lightened(0.25), 200)]
		for mod: String in mods:
			row.append(Ui.button(Rules.section("mods")[mod]["name"], _do.bind("smith", Campaign.reroll.bind(where, mod), "Uusi parannus arvottiin"), money >= Campaign.reroll_price(), 14))
		list.add_child(Ui.row(row, 8))


## Palanut farmi rakennetaan uudelleen huone kerrallaan.
func _farm() -> void:
	var box := _begin("Kotifarmi", 820)
	box.add_child(_money())
	box.add_child(Ui.label("Rosvot polttivat farmin. Voit rakentaa sen uudelleen.", 18, Ui.FADED.lightened(0.25)))
	for id: String in Rules.section("farm"):
		var room: Dictionary = Rules.section("farm")[id]
		var done := Campaign.has_room(id)
		box.add_child(Ui.offer(room["name"], room["text"], Ui.button("Rakennettu" if done else "%d $" % int(room["price"]), _do.bind("farm", Campaign.build.bind(id), "Valmistui: %s" % room["name"]), not done and Campaign.number("money") >= int(room["price"]))))
	box.add_child(Ui.button("Takaisin", close))


func _craft() -> void:
	var box := _begin("Valmistus", 940)
	box.add_theme_constant_override("separation", 7)
	var s := Campaign.state
	box.add_child(Ui.label("Kangas %d   Ruuti %d   Rauta %d   Alkoholi %d   TNT %d   Siteitä %d" % ["cloth", "powder", "iron", "alcohol", "tnt", "bandages"].map(Campaign.number), 21, Ui.GOLD))
	for id: String in Rules.section("recipes"):
		var recipe: Dictionary = Rules.section("recipes")[id]
		var parts := Campaign.parts_of(id)
		var need := ", ".join(parts.keys().map(func(part: String) -> String: return "%s %d" % [Campaign.item_name(part).to_lower(), parts[part]]))
		var known: bool = recipe["perk"] in s["perks"]
		var full := Campaign.number(id) >= Campaign.max_of(id)
		box.add_child(Ui.offer("%s  %d / %d   (%s)" % [recipe["name"], Campaign.number(id), Campaign.max_of(id), need], recipe["text"],
				Ui.button("Vaatii perkin" if not known else ("Täynnä" if full else "Valmista"),
				_do.bind("craft", Campaign.craft.bind(id), "Valmistit: %s" % recipe["name"]), Campaign.can_craft(id), 17), Pictures.of(id)))
	box.add_child(Ui.button("Takaisin", close))


## Nimet ilman toistoa. Monitasoisen perkin tasot näkyvät numerona, tuntemattomat ohitetaan.
static func perk_names(ids: Array, section: String) -> Array:
	return Rules.names(ids, section)


func _person() -> void:
	var box := _begin(_player.display_name, 640)
	box.add_child(Ui.label("Taso %d, %d / %d XP\nHP %d / %d\nVoitettuja tehtäviä %d, tappoja %d" % [
		Campaign.number("level"), Campaign.number("xp"), Campaign.xp_needed(), Campaign.number("hp"), Campaign.max_hp(),
		Campaign.number("wins"), Campaign.number("kills")], 21))
	box.add_child(Ui.label("Kangas %d   Ruuti %d   Rauta %d   Alkoholi %d\nLeikkaussarjoja %d   Arpia %d" % ["cloth", "powder", "iron", "alcohol", "kits", "healed"].map(Campaign.number), 20))
	for part: Array in [["Vammat", "injuries"], ["Varusteet", "gear"], ["Perkit", "perks"]]:
		var names := perk_names(Campaign.state[part[1]], part[1])
		box.add_child(Ui.label("%s: %s" % [part[0], ", ".join(names) if not names.is_empty() else "ei vielä"], 20, Ui.PAPER, 580))
	box.add_child(Ui.button("Vaihda hiukset ja vaatteet" if Campaign.state.get("person", {}).has("look") else "Muokkaa ulkonäköä (kerran kokonaan)", _wardrobe))
	box.add_child(Ui.button("Takaisin", close))
