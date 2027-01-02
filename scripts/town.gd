extends Node3D
## Kotikaupunki. Pyssymies kävelee vapaasti (stroll.gd). Paikan klikkaus vie ovelle ja avaa paikan näkymän.

const Lang := preload("res://scripts/lang.gd")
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
const Jobs := preload("res://scripts/jobs.gd")
const Board := preload("res://scripts/board.gd")
const Poster := preload("res://scripts/poster.gd")
const Cart := preload("res://scripts/cart.gd")
const Stroll := preload("res://scripts/stroll.gd")
const Notebook := preload("res://scripts/notebook.gd")
const Pause := preload("res://scripts/pause.gd")
const Sundial := preload("res://scripts/sundial.gd")
const Residents := preload("res://scripts/residents.gd")
const Night := preload("res://scripts/night.gd")

const TREES := Notebook.TREES
const PLACES := {"saloon": "Saluuna", "store": "Kauppa", "guns": "Asekauppa", "doctor": "Lääkäri", "map": "Tallit", "board": "Ilmoitustaulu", "farm": "Farmille", "graveyard": "Hautausmaa"}
const ROADS: Array[String] = ["farm", "graveyard", "town"]   # näihin siirrytään kävelemällä perille

static var next: Dictionary = {}   # mihin seuraava kaupunkinäkymä avautuu: {"place": "farm", "door": "bed"}

var _draft: Array = []      # koulutettavan toverin uudet perkit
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
var _places: Dictionary = PLACES
var _at_farm := false
var _armed := false              # tien päästä siirrytään vasta, kun siitä on ensin käyty kauempana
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
var _pages := {}             # kärry -> sivu, jolta se avattiin (asekauppa tai aseseppä)
var _cart_of := ""           # kauppa, jonka kärry on auki
var _doctor_at := 0       # lääkärin listan vieritys säilyy, kun rivi menee kärryyn
var _net: Node
var _friend: Unit            # verkkopelissä kaverin hahmo
var _friend_goal := Vector3.ZERO
var _going := ""             # paikka, johon kävellään klikkauksesta
var _icon := Notebook.Icon.new()
var _swap := Ui.button("", swap_hero, true, 18)   # kahden hahmon pelissä: kumpi asioi
var _residents: Residents         # vapautetut kadulla
var _who := Ui.label("", 24)       # hiiren alla olevan asukkaan nimi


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
	for mark: Array in map.get("marks", []):
		var c := Vector3i(mark[1], mark[2], 0)
		var node := Voxels.build(Voxels.gravestone(2 + mark[1] % 5) if mark[0] == "stone" else VoxelProps.thing(mark[0]))
		parent.add_child(node)
		node.position = Unit.cell_to_world(c)
		if mark[0] == "horse":
			node.rotation.y = deg_to_rad(100)
		for side in ([-1, 1] if mark[0] == "gate" else [0]):
			grid.blocked[c + Vector3i(side, 0, 0)] = Lang.t("Este")
	for plot: Rect2i in map.get("ruins", []):
		var ruin := Voxels.build(VoxelProps.ruin(plot), Voxels.SIZE, Vector3.ZERO)
		parent.add_child(ruin)
		ruin.position = Vector3(plot.position.x, 0, plot.position.y)
		for x in range(plot.position.x, plot.end.x):
			for y in range(plot.position.y, plot.end.y):
				grid.blocked[Vector3i(x, y, 0)] = Lang.t("Raunio")


func _ready() -> void:
	_net = get_node("/root/Net")
	_net.at_town()
	var sounds := Sounds.new()
	add_child(sounds)
	sounds.loop("music")
	_sounds = sounds
	Battle.mission = {}
	_at_farm = next.get("place", "") == "farm"
	_map = Maps.home_farm(Campaign.state["farm"]) if _at_farm else Maps.home_town()
	var start: Vector3i = Maps.fill(_map, _grid)[0][1]
	start = _map["doors"].get(next.get("door", ""), start)
	next = {}
	if _at_farm:
		Campaign.meet("farmi")
		Campaign.save()
		_places = {"town": Lang.t("Pölylaakso")}
		for id: String in Maps.ROOMS:
			_places[id] = Rules.section("farm")[id]["name"]
	var hour := clampf(float(Campaign.state["clock"]), 7.0, 19.0) if Campaign.state.has("clock") else 10.0 + Campaign.number("day") * 3 % 9
	_build(self, _map, _grid, hour)
	_dress(start)
	if _net.together() and _net.seat() == 1:
		_player.position.x += 1.2   # kaverukset vierekkäin
	add_child(_stroll)
	_stroll.arrived.connect(_arrive)

	var layer := CanvasLayer.new()
	add_child(layer)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_root)
	for id: String in _places:
		var tag := Ui.label(_places[id], 26)
		tag.add_theme_constant_override("outline_size", 9)
		tag.modulate.a = 0.0
		_root.add_child(tag)
		_tags[id] = tag
		_boxes[id] = Board.SPOT if id == "board" else _box_of(_map["buildings"][id])
		if id in ROADS:
			_boxes[id].size.y = 2.4
	_stroll.setup(_grid, _boxes.keys().filter(func(id: String) -> bool: return id != "board" and not id in ROADS and not _map["buildings"][id] in _map.get("ruins", [])).map(func(id: String) -> AABB: return _boxes[id]))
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
	var dial := Sundial.new()
	dial.hour = hour
	_root.add_child(dial)
	dial.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 8)
	_message.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 140)
	_message.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_root.add_child(_message)
	_news()
	_root.add_child(_icon)
	_icon.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	_icon.pressed.connect(open.bind("book"))
	_root.add_child(_swap)
	var deeds: Dictionary = Campaign.state.get("deeds", {})
	if not _at_farm:
		_residents = Residents.new()
		add_child(_residents)
		_residents.setup(_grid, _map, Campaign.freed(), Campaign.number("day"), hour, _player)
		_who.add_theme_constant_override("outline_size", 9)
		_who.hide()
		_root.add_child(_who)
	if deeds.has("friend") and not _at_farm:
		_say(Lang.f("%s: \"Hei, %s! En unohda, että autoit minua.\"", [deeds["friend"], _player.display_name]))
	_refresh()
	_process.call_deferred(0.0)
	if Campaign.state.has("at") and not _at_farm:
		open.call_deferred("map")


## Pelaajan hahmo kaupungissa. Tehdään uudelleen, kun ulkonäkö vaihtuu.
func _dress(at: Vector3i) -> void:
	var spot: Variant = null if _player == null else _player.position
	if _player != null:
		_player.queue_free()
	_player = Unit.new()
	_player.setup("player", at, Voxels.person(Battle.player_look(Campaign.state.get("person", {}))), Ui.PAPER)
	_player.scars = Campaign.state["scars"]
	_player.injuries = Campaign.state["injuries"]
	_player.show_hurt()
	if Campaign.name_of(Campaign.state) != "":
		_player.display_name = Campaign.name_of(Campaign.state)
		_player.heal(0)
	add_child(_player)
	_player.hide_marker()
	if spot != null:
		_player.position = spot
	_stroll.player = _player
	if _residents != null:
		_residents.player = _player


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
	_intro = maxf(0.0, _intro - minf(delta, 0.05))   # latauksen pitkä ruutu ei syö nimiä
	_stroll.frozen = _panel != null
	_move_friend(delta)
	_near = "" if _panel != null or _going != "" else _door_near()
	if _panel == null and _at_road_end():
		return
	_prompt.text = "" if _near == "" else Lang.f("%s%s", [_places[_near], "" if _near in ROADS else Lang.t("   F: avaa")])
	var over := "" if _panel != null or get_viewport().gui_get_hovered_control() != null else _place_at(_mouse)
	if _name_resident(_panel == null and get_viewport().gui_get_hovered_control() == null):
		over = ""
	if over != _hovered:
		_hovered = over
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if over != "" else Input.CURSOR_ARROW)
	for id: String in _tags:
		var tag: Label = _tags[id]
		tag.text = Lang.t(_places[id])   # kieli voi vaihtua muistikirjassa
		var shown := _panel == null and (id == _hovered or _intro > 0.0)
		tag.modulate.a = move_toward(tag.modulate.a, 1.0 if shown else 0.0, delta * (6.0 if _panel != null or _intro <= 0.0 and id == _hovered else 3.0))
		if _panel != null or _camera.is_position_behind(_boxes[id].get_center()):
			tag.modulate.a = 0.0
		var box: AABB = _boxes[id]
		var at := _camera.unproject_position(box.position + Vector3(box.size.x / 2.0, box.size.y, box.size.z / 2.0))
		tag.position = (at - Vector2(tag.size.x / 2.0, tag.size.y)).clamp(Vector2(8, 8), _root.size - tag.size - Vector2(8, 8))


## Asukkaan nimi näkyy, kun hiiri on hänen päällään.
func _name_resident(open_view: bool) -> bool:
	var who: Unit = _residents.at(_mouse, _camera) if _residents != null and open_view else null
	_who.visible = who != null
	if who != null:
		_who.text = who.display_name
		_who.reset_size()
		_who.position = _camera.unproject_position(who.position + Vector3(0, 2.0, 0)) - Vector2(_who.size.x / 2.0, _who.size.y)
	return who != null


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
	if Pause.asked(event):
		get_viewport().set_input_as_handled()
		if _panel == null:
			add_child(Pause.new(_sounds, _translate, "Tallenna ja lopeta", to_menu))
		elif _cart_of != "":
			open(_pages.get(_cart_of, _cart_of))
		elif _panel is Creator:
			_panel.cancelled.emit()
		else:
			close()
		return
	if _panel != null:
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		var id := _place_at(event.position)
		if id != "":
			go_to(id)
		else:
			_walk_to_point(event.position)
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_TAB:
		open("book")
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F1:
		Notebook.topic = Notebook.Facts.KEYS
		open("info")
	elif event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F and _near != "":
		_face_door(_near)
		open(_near)


## Tien pää vie perille, kun hahmo kävelee siihen. Palauttaa true, jos näkymä vaihtuu.
func _at_road_end() -> bool:
	var away := INF
	var where := ""
	for id in ROADS:
		if _places.has(id):
			var far: float = _player.position.distance_to(Unit.cell_to_world(_map["doors"][id]))
			if far < away:
				away = far
				where = id
	if away > 1.6:
		_armed = true
	elif _armed and away < 0.75:
		_armed = false
		open(where)
		return true
	return false


## Paikka, jonka oven vieressä hahmo on.
func _door_near() -> String:
	var best := ""
	var nearest := 1.7
	for id: String in _places:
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
		said = Campaign.notice() if said == "" else Lang.join("\n", [said, Campaign.notice()])
		Campaign.save()
	if said != "":
		_say(said)


## Toinen hahmo asioimaan. Kaikki ikkunat ja kaupat koskevat aina näkyvää hahmoa.
func swap_hero() -> void:
	if not Campaign.has_partner() or _panel != null or _net.together():
		return
	Campaign.swap_hero()
	Campaign.save()
	_dress(_player.cell)
	_refresh()


# --- Kaveri verkkopelissä ---

## Oma paikka kaverille: ollaanko farmilla, missä kohdassa, ja johdanko matkaa kartalla.
func my_place() -> Array:
	return [_at_farm, _player.position.x, _player.position.z, _panel is TravelMap and _panel.is_leading()]


func friend_at(farm: Variant, x: Variant, z: Variant, leads: Variant) -> void:
	if not farm is bool or not x is float or not z is float or not leads is bool or not is_finite(x) or not is_finite(z) or not Campaign.has_partner():
		return
	var riding: bool = _panel is TravelMap and _panel.watch
	# Kaveri lähti ratsastamaan: mukaan kartalle. Jos molemmat lähtivät yhtä aikaa, isäntä johtaa.
	if leads and not riding and Campaign.state.has("at") and not (my_place()[3] and _net.seat() == 0):
		if _panel is TravelMap:
			_panel.follow(Campaign.partner_name())
		else:
			open("map")
			_panel.follow(Campaign.partner_name())
	elif not leads and _panel is TravelMap and (riding or not Campaign.state.has("at") and _panel.leads and not _panel.is_leading()):
		if Campaign.state.has("at"):
			_panel.free_reins()
		else:
			close()
	if _friend == null:
		_friend = Unit.new()
		_friend.setup("player", _player.cell, Voxels.person(Battle.player_look(Campaign.state["partner"].get("person", {}))), Ui.PAPER)
		_friend.display_name = Campaign.partner_name()
		_friend.heal(0)
		add_child(_friend)
		_friend.hide_marker()
		_friend.position = Vector3(x, _player.position.y, z)
	_friend.visible = farm == _at_farm and not leads and not Campaign.state.has("at")
	_friend_goal = Vector3(x, _friend.position.y, z)


func _move_friend(delta: float) -> void:
	if _friend == null:
		return
	if not _net.together():
		_friend.queue_free()
		_friend = null
		_refresh()
		return
	var way := _friend_goal - _friend.position
	if way.length() > 4.0:
		_friend.position = _friend_goal
	elif way.length() > 0.03:
		_friend.roam(way * minf(1.0, delta * 9.0), delta)
	else:
		_friend.stand()


## Kaverin teot muuttivat yhteisiä tietoja.
func friend_changed() -> void:
	if _panel is TravelMap:
		return   # kartta lukee tiedot itse
	_refresh()


func _refresh() -> void:
	var s := Campaign.state
	_swap.visible = Campaign.has_partner() and _panel == null and not _net.together()
	if Campaign.has_partner():
		_swap.text = Lang.f("Vaihda: %s", Campaign.partner_name())
		_swap.reset_size()
		_swap.position = Vector2(_icon.position.x + _icon.size.x + 20, _icon.position.y + _icon.size.y - _swap.size.y)
	if not _at_farm and Campaign.wanted().size() != _sheets:
		_sheets = Campaign.wanted().size()
		if _board != null:
			_board.queue_free()
		_board = Board.add_to(self, _sheets)
	_status.text = Lang.f("%s, päivä %d%s\n%d $   HP %d / %d   Taso %d (%d / %d XP)\nDynamiitti %d   Siteitä %d", [
		Lang.t("Kotifarmi") if _at_farm else Lang.t("Pölylaakso"), Campaign.number("day"), Lang.t("   Yksi elämä") if s["ironman"] else "", Campaign.number("money"), Campaign.number("hp"), Campaign.max_hp(),
		Campaign.number("level"), Campaign.number("xp"), Campaign.xp_needed(), Campaign.number("tnt"), Campaign.number("bandages")])
	_icon.ribbon = Campaign.number("points") + Campaign.number("kill_points") > 0
	_icon.sun.visible = Campaign.has_sun("icon")
	_icon.dusk.visible = Campaign.has_sun("dusk_icon")
	if Campaign.has_partner():
		_status.text += Lang.f("\n%s: HP %d", [Campaign.partner_name(), int(s["partner"]["hp"])])
	for pal: Dictionary in s["pals"]:
		_status.text += Lang.f("\n%s: HP %d / %d", [Campaign.name_of(pal), int(pal["hp"]), Pals.max_hp(pal)])


func _translate() -> void:
	_message.text = Lang.again(_message.text)
	_refresh()


func _say(text: String) -> void:
	_message.text = Lang.t(text)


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
	var way: Vector3 = _boxes[id].get_center() - Unit.cell_to_world(_map["doors"][id])
	_player.face(_player.cell + (Vector3i(int(signf(way.x)), 0, 0) if id == "house" else Vector3i(0, int(signf(way.z)), 0)))


# --- Paikkojen näkymät ---

func close() -> void:
	if _panel is TravelMap and Campaign.state.has("at"):
		return   # matkalla kartta pysyy auki, kunnes ollaan perillä
	_doctor_at = 0
	_carts.clear()
	_shut()
	if Campaign.state.has("notice"):
		_news()


func _shut() -> void:
	_cart_of = ""
	if _panel != null:
		_panel.queue_free()
		_panel = null
	_refresh()


func open(id: String) -> void:
	_going = ""
	_stroll.stop()
	_shut()
	if id.begins_with("cart:"):
		_cart_window(id.trim_prefix("cart:"))
		return
	match id:
		"map":
			var map := TravelMap.new(Campaign.state["missions"])
			map.closed.connect(close)
			map.chosen.connect(_leave)
			map.to_board.connect(open.bind("board"))
			map.to_farm.connect(func() -> void: _travel_to({"place": "farm", "door": "town"}))
			map.retired.connect(func() -> void:
				Campaign.bury("", {}, "", true)
				get_tree().change_scene_to_file("res://graveyard.tscn"))
			_root.add_child(map)
			_panel = map
		"saloon": _saloon()
		"board":
			var box := _begin(Lang.t("Tehtävät"), 1140)
			box.add_child(Ui.row([Ui.button(Lang.t("Etsintäkuulutukset"), open.bind("posters")), Ui.button(Lang.t("Kartta"), open.bind("map"))]))
			box.add_child(Jobs.new())
		"posters":
			var sheets := _begin(Lang.t("Etsintäkuulutukset"), 1140)
			sheets.add_child(Ui.row([Ui.button(Lang.t("Tehtävät"), open.bind("board"))]))
			var show_map := func(i: int) -> void:
				if Campaign.state["missions"][i].get("taken", false):
					open("map")
					_panel.select(i)
				else:   # ensin pitää hyväksyä tehtävä
					open("board")
					_panel.find_children("*", "HBoxContainer", true, false).filter(func(n: Node) -> bool: return n is Jobs)[0].show_job(i)
			Board.fill(sheets, Campaign.wanted(), func(poster: Dictionary, gray: bool) -> void:
				_panel.add_child(Poster.new(poster, gray, show_map)), show_map)
		"pals": _pals()
		"black": _black_market()
		"materials": _materials()
		"store": _store()
		"doctor": _doctor()
		"book", "perks", "arms", "craft", "person", "info": _book("" if id == "book" else id)
		"guns": _gun_shelf()
		"smith": _smith()
		"farm":
			Campaign.save()
			_travel_to({"place": "farm", "door": "town"})
		"town":
			Campaign.save()
			_travel_to({"door": "farm"})
		"graveyard":
			Campaign.save()
			get_tree().change_scene_to_file("res://graveyard.tscn")
		"bed", "forge", "stable", "clinic", "house": _room(id)


func _from_book(what: String) -> void:
	match what:
		"wardrobe": _wardrobe()
		"quit": to_menu()


func _book(at: String) -> void:
	Campaign.clear_sun("icon")
	Campaign.clear_sun("dusk_icon")
	_icon.sun.hide()
	_icon.dusk.hide()
	var book := Notebook.new(false, at, Lang.t("Kotifarmi") if _at_farm else Lang.t("Pölylaakso"))
	book.sounds = _sounds
	book.closed.connect(func() -> void:
		close()
		_refresh())   # kieli voi vaihtua kirjassa
	book.acted.connect(func(said: String) -> void:
		_news(said)
		_refresh())
	book.asked.connect(_from_book)
	_root.add_child(book)
	_panel = book


func _begin(title: String, width: float) -> VBoxContainer:
	var made := Ui.panel(_root, title, width, close)
	_panel = made[0]
	return made[1]


## Varoittaa ennen lähtöä, jos toveri on huonossa kunnossa.
func _leave(mission: Dictionary) -> void:
	var weak := Pals.weak()
	if weak.is_empty() or Campaign.state.has("at"):
		travel(mission)
		return
	close()
	var box := _begin(Lang.t("Toveri on haavoittunut"), 700)
	for pal: Dictionary in weak:
		box.add_child(Ui.label(Lang.f("%s: HP %d / %d", [Campaign.name_of(pal), int(pal["hp"]), Pals.max_hp(pal)]), 21, Color("ff9a70")))

	box.add_child(Ui.row([Ui.button(Lang.t("Lähde silti"), travel.bind(mission)), Ui.button(Lang.t("Lääkäriin"), open.bind("doctor")), Ui.button(Lang.t("Takaisin karttaan"), open.bind("map"))]))


func travel(mission: Dictionary) -> void:
	if _net.active():
		_net.depart(mission)
		return
	Battle.mission = Campaign.travel(mission)
	get_tree().change_scene_to_file("res://battle.tscn")


## Tekee toiminnon ja avaa saman näkymän uudelleen, jotta hinnat ja määrät päivittyvät.
func _do(id: String, action: Callable, said: String) -> void:
	var before := Campaign.number("money")
	if action.call() != false:
		_news(said)
	_player.injuries = Campaign.state["injuries"]
	_player.scars = Campaign.state["scars"]
	_player.show_hurt()
	if Campaign.number("money") != before:
		_sounds.play("cash", _camera.global_position + _camera.global_basis * Vector3(0, -2, -8))
	open(id)


## Nukkuu yön: animaatio näytetään vain, jos uni onnistui.
func _sleep(id: String, action: Callable, said: String) -> void:
	if Night.wanted() and Campaign.can_sleep():
		var money := Campaign.number("money")
		if action.call() == false:
			open(id)
			return
		if Campaign.number("money") != money:
			_sounds.play("cash", _camera.global_position + _camera.global_basis * Vector3(0, -2, -8))
		var night := Night.new([Campaign.state.get("person", {})] + Campaign.state["pals"].map(func(pal: Dictionary) -> Dictionary: return pal["person"]), action == _sleep_rough)
		_root.add_child(night)
		await night.over
		action = func() -> bool: return true
	_do(id, action, said)


# --- Ostoskärry ---

func _cart(shop: String) -> Cart:
	if not _carts.has(shop):
		_carts[shop] = Cart.new()
	return _carts[shop]


## Kaupan ikkuna: rahat ja kärryn nappi ylhäällä, tavarat alla. Palauttaa tavaroiden laatikon.
func _shop_window(shop: String, title: String, width: float, page := "") -> VBoxContainer:
	_pages[shop] = page if page != "" else shop
	var goods := _begin(title, width)
	goods.add_theme_constant_override("separation", 5)
	var cart := _cart(shop)
	var amount := cart.lines.reduce(func(sum: int, line: Dictionary) -> int: return sum + int(line["count"]), 0) as int
	var money := _money()
	money.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var button := Ui.button(Lang.f("%d %s, %s", [amount, "tavara" if amount == 1 else "tavaraa", _dollars(cart.total())]), open.bind("cart:" + shop), amount > 0)
	button.name = "karry"
	goods.add_child(Ui.row([money, Ui.Trolley.new(), button], 10))
	return goods


## Ostoskärry omana ikkunanaan. Mitään ei osteta ennen hyväksymistä, joka on alhaalla vasemmalla, kaukana kärryn napista.
func _cart_window(shop: String) -> void:
	var made := Ui.panel(_root, Lang.t("Ostoskärry"), 860, open.bind(_pages.get(shop, shop)))
	_panel = made[0]
	_cart_of = shop
	var box: VBoxContainer = made[1]
	var cart := _cart(shop)
	var list := VBoxContainer.new()
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	for i in cart.lines.size():
		var line: Dictionary = cart.lines[i]
		var armed: bool = Rules.section("weapons").has(Rules.base(line["id"])) and not Cart.PLAIN.has(line["kind"])
		var job: bool = Cart.JOBS.has(line["kind"]) and line["kind"] != "sell_item" and line["count"] == 1
		var price := Cart.price_of(line)
		var name_label := Ui.label((Lang.t("Osta: ") if shop == "guns" and not job else "") + Cart.text_of(line), 19)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		words.add_child(name_label)
		if armed and Rules.tier(line["id"]) > 0:
			words.add_child(Ui.label(Rules.mod_text(line["id"]), 14, Ui.FADED.lightened(0.25)))
		list.add_child(Ui.row([Pictures.of(line["id"], 34.0), words, Ui.label("" if job else Lang.f("%d kpl", line["count"]), 18, Ui.PAPER, 70), Ui.label(_dollars(price) + ("" if job else Lang.t(" / kpl")), 18, PerkTree.LEARNED if price < 0 else Ui.GOLD, 130), Ui.button("−", _uncart.bind(shop, i), true, 18)], 12))
	if cart.lines.is_empty():
		list.add_child(Ui.label(Lang.t("Kärry on tyhjä."), 19))
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 330
	scroll.add_child(list)
	box.add_child(scroll)
	for sum: Array in [[Lang.t("Yhteensä"), cart.total(), PerkTree.LEARNED if cart.total() < 0 else Ui.GOLD], [Lang.t("Omat rahat"), Campaign.number("money"), Ui.PAPER], [Lang.t("Jää ostosten jälkeen"), cart.left(), Ui.PAPER if cart.left() >= 0 else Ui.SHORT]]:
		var what := Ui.label(sum[0], 20)
		what.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		box.add_child(Ui.row([what, Ui.label(_dollars(sum[1]) if sum[0] == Lang.t("Yhteensä") else Lang.f("%d $", sum[1]), 20, sum[2])]))
	box.add_child(Ui.row([Ui.button(Lang.t("Hyväksy ostos"), _checkout.bind(shop), not cart.lines.is_empty() and cart.left() >= 0), Ui.button(Lang.t("Jatka ostoksia"), open.bind(_pages.get(shop, shop)))]))


## Myynti on miinusta kärryn hinnassa, mutta pelaajalle plussaa.
static func _dollars(price: int) -> String:
	return Lang.f("+%d $", -price) if price < 0 else Lang.f("%d $", price)

## Nappi, joka lisää tavaran kärryyn tai kertoo, miksi ei voi.
func _add_button(shop: String, kind: String, id: String, index := -1, size := 20) -> Control:
	var why := _cart(shop).why_not(kind, id, index)
	return Ui.deal(Cart.price_of({"kind": kind, "id": id}), _cart(shop).left(), Lang.t("Kärryyn"), func() -> void:
		_cart(shop).add(kind, id, index)
		open(shop), "" if why == Lang.t("Ei varaa") else why, size)


## Myyntinappi puoleen hintaan. Harmaa, kun myytävää ei ole.
func _sell_button(shop: String, kind: String, id: String) -> Button:
	var why := _cart(shop).why_not(kind, id)
	var out := Ui.button(Lang.f("Myy %d $", Campaign.resale(Cart.PLAIN[kind], id)), func() -> void:
		_cart(shop).add(kind, id)
		open(shop), why == "", 16)
	out.custom_minimum_size.x = 110
	return out


func _uncart(shop: String, at: int) -> void:
	_cart(shop).remove(at)
	open("cart:" + shop)


func _checkout(shop: String) -> void:
	var bought: Array = []
	var sold: Array = []
	var cured: Array = []
	var worked := false
	for line: Dictionary in _cart(shop).lines:
		var words := Lang.t(Cart.name_of(line)) + (" x %d" % line["count"] if line["count"] > 1 else "")
		if line["kind"].begins_with("sell"):
			sold.append(words)
		elif line["kind"] in Cart.CARE:
			cured.append(words)
		elif Cart.JOBS.has(line["kind"]):
			worked = true
		else:
			bought.append(words)
	var before: Dictionary = Campaign.state["arms"].duplicate()
	var paid: bool = _cart(shop).pay()
	var now: Dictionary = Campaign.state["arms"]
	var taken: Array = now.keys().filter(func(slot: String) -> bool: return before[slot] == "" and now[slot] != "").map(func(slot: String) -> String: return Rules.weapon(now[slot])["name"])
	var said: Array[String] = []
	for part: Array in [[Lang.t("Ostit"), bought], [Lang.t("Myit"), sold], [Lang.t("Parani"), cured], [Lang.t("Otit käyttöön"), taken]]:
		if not part[1].is_empty():
			said.append(Lang.f("%s: %s", [part[0], Lang.join(", ", part[1])]))
	if worked:
		said.append(Lang.t("Asesepän työt ovat valmiit"))
	_do(_pages.get(shop, shop), func() -> bool: return paid, Lang.join(". ", said))
	if paid:
		_sounds.play("cash", _camera.global_position + _camera.global_basis * Vector3(0, -2, -8))

func _money() -> Label:
	return Ui.label(Lang.f("Rahaa %d $", Campaign.number("money")), 22, Ui.GOLD)


func _saloon() -> void:
	var box := _begin(Lang.t("Saluuna"), 720)
	box.add_child(_money())
	var deeds: Dictionary = Campaign.state["deeds"]
	var price := Campaign.rest_price()
	if deeds.has("barman"):
		box.add_child(Ui.label(Lang.f("Baarimikko %s: \"%s\"", [deeds["barman"], Lang.t("Sinä pelastit minut. Tämä yö on ilmainen!") if deeds.has("free_night") else Lang.t("Tervetuloa takaisin, ystävä.")]), 19, Ui.PAPER, 660))
	box.add_child(Ui.offer(Lang.t("Huone yöksi"), Lang.t("Täydet HP:t. Päivä vaihtuu."),
			Ui.deal(price, Campaign.number("money"), Lang.t("Nuku"), _sleep.bind("saloon", _rest, Lang.t("Nukuit hyvin")), "" if Campaign.can_sleep() else Lang.t("Et ole väsynyt")) if price > 0
			else Ui.button(Lang.t("Ilmainen") if Campaign.can_sleep() else Lang.t("Et ole väsynyt"), _sleep.bind("saloon", _rest, Lang.t("Nukuit hyvin")), Campaign.can_sleep())))
	box.add_child(Ui.offer(Lang.t("Heinissä tallissa"), Lang.t("Parantaa HP:ta. Päivä vaihtuu."),
			Ui.button(Lang.t("Ilmainen") if Campaign.can_sleep() else Lang.t("Et ole väsynyt"), _sleep.bind("saloon", _sleep_rough, Lang.t("Heräsit heinä suussa")), Campaign.can_sleep())))
	box.add_child(Ui.label(Lang.f("HP %d / %d", [Campaign.number("hp"), Campaign.max_hp()]), 20))
	box.add_child(Ui.offer(Lang.t("Toverit"), Lang.t("Palkkaa pelastamasi ihminen rinnallesi.") if Pals.limit() > 0 else Lang.t("Vaatii perkin Toveri puusta Sosiaalinen."), Ui.button(Lang.t("Toverit"), open.bind("pals"), Pals.limit() > 0)))


func _rest(home := false) -> bool:
	if not Campaign.rest(home):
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


## Omat toverit ja kaupungin pelastetut.
func _pals() -> void:
	var box := _begin(Lang.t("Toverit"), 1180)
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
			buttons.append(Ui.button(Lang.f("Ase: %s", (Rules.weapon(pal["gun"])["name"].to_lower() if pal["gun"] != "" else "revolveri")), _do.bind("pals", Pals.give_gun.bind(i, next), Lang.t("Ase vaihdettiin")), guns.size() > 1, 15))
		if with.has("train"):
			buttons.append(Ui.button(Lang.f("Perkit (%d)", Pals.points(pal)), _train.bind(i, "kill" if int(pal.get("points", 0)) == 0 and Pals.points(pal) > 0 else "survival"), true, 15))
		buttons.append(Ui.button(Lang.t("Jää kaupunkiin"), _do.bind("pals", Pals.dismiss.bind(i), Lang.f("%s jäi kaupunkiin", Campaign.name_of(pal))), true, 15))
		box.add_child(_pal_row(pal, buttons))
		for injury: String in pal["injuries"]:
			var price := Campaign.doctor_price()
			box.add_child(Ui.row([Ui.label(Lang.f("Vamma: %s", Rules.section("injuries")[injury]["name"]), 16, Color("ff9a70"), 300), Ui.deal(price, Campaign.number("money"), Lang.t("Lääkäri"), _do.bind("pals", Pals.heal.bind(i, injury), Lang.t("Vamma parani")), "", 15)]))
	box.add_child(Ui.label(Lang.f("Pelastetut (mukana %d / %d)", [pals.size(), Pals.limit()]), 20, Ui.GOLD))
	var waiting := Pals.candidates()
	if waiting.is_empty():
		box.add_child(Ui.label(Lang.t("Kaupungissa ei ole pelastettuja. Vapauta vankeja tehtävissä."), 17))
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 7)
	for i in waiting.size():
		var price := Pals.price(waiting[i])
		var room := pals.size() < Pals.limit()
		var go := _do.bind("pals", Pals.join.bind(i), Lang.f("%s lähti mukaan", Campaign.name_of(waiting[i])))
		list.add_child(_pal_row(waiting[i], [Ui.deal(price, Campaign.number("money"), Lang.t("Palkkaa"), go, "" if room else Lang.t("Ei tilaa"), 15) if price > 0 else Ui.button(Lang.t("Pyydä mukaan"), go, room, 15)]))
	if waiting.size() > 5:
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size = Vector2(1120, 300)
		scroll.add_child(list)
		box.add_child(scroll)
	else:
		box.add_child(list)
	box.add_child(Ui.button(Lang.t("Takaisin"), open.bind("saloon")))


func _pal_row(pal: Dictionary, buttons: Array) -> HBoxContainer:
	var words := Ui.label(Lang.f("Taso %d, HP %d / %d. %s", [int(pal.get("level", 1)), int(pal["hp"]), Pals.max_hp(pal), Lang.join(", ", perk_names(pal["perks"], "perks"))]), 16, Ui.PAPER, 560)
	return Ui.row([Ui.label(Campaign.name_of(pal), 19, Ui.GOLD.lightened(0.3), 200), words] + buttons, 10)


## Koulutus: pelaaja valitsee toverin uudet perkit.
func _train(index: int, tree: String, picked := "") -> void:
	var pal: Dictionary = Campaign.state["pals"][index]
	close()
	var box := _begin(Lang.f("%s: koulutus", Campaign.name_of(pal)), 1240)
	box.add_theme_constant_override("separation", 7)
	var buttons: Array = []
	for id: String in TREES:
		buttons.append(Ui.button(Lang.f("%s (%d)", [TREES[id], int(pal.get("kill_points" if id == "kill" else "points", 0))]), _train.bind(index, id), id != tree, 18))
	box.add_child(Ui.row(buttons))
	var view := PerkTree.new(tree, picked, pal["perks"], true)
	view.picked.connect(func(id: String) -> void: _train(index, tree, id))
	box.add_child(view)
	var text := Ui.label(Lang.t("Klikkaa perkkiä, jonka toveri oppii.") if picked == "" else Lang.f("%s: %s", [Rules.section("perks")[picked]["name"], Rules.section("perks")[picked]["text"]]), 17, Ui.PAPER, 1160)
	text.custom_minimum_size.y = 74
	box.add_child(text)
	var useful: bool = picked == "" or picked in pal["perks"] or Foes.usable(picked, pal["gun"] if pal["gun"] != "" else "revolver")
	box.add_child(Ui.row([Ui.button(Lang.t("Opi") if useful else Lang.t("Toveri ei hyödy tästä perkistä"), _do.bind("pals", Pals.learn.bind(index, picked), Lang.t("Toveri oppi perkin")), picked != "" and Pals.can_learn(pal, picked)),
			Ui.button(Lang.t("Perkit on jo vaihdettu") if pal.get("trained", false) else Lang.t("Vaihda kaikki perkit"), _retrain.bind(index, tree, "", true), not pal.get("trained", false)), Ui.button(Lang.t("Takaisin"), open.bind("pals"))]))


## Kaikkien perkkien vaihto kerran. Määrä pysyy samana.
func _retrain(index: int, tree: String, picked := "", fresh := false) -> void:
	var pal: Dictionary = Campaign.state["pals"][index]
	if fresh:
		_draft = pal["perks"].duplicate()
	close()
	var box := _begin(Lang.f("%s: koulutus", Campaign.name_of(pal)), 1240)
	box.add_theme_constant_override("separation", 7)
	var buttons: Array = []
	for id: String in TREES:
		buttons.append(Ui.button(TREES[id], _retrain.bind(index, id), id != tree, 18))
	buttons.append(Ui.label(Lang.f("Perkkejä %d / %d", [_draft.size(), pal["perks"].size()]), 20, Ui.GOLD))
	box.add_child(Ui.row(buttons))
	var view := PerkTree.new(tree, picked, _draft, true)
	view.picked.connect(func(id: String) -> void:
		if Campaign.is_open(id, _draft):
			if not Foes.usable(id, pal["gun"] if pal["gun"] != "" else "revolver"):
				_say(Lang.t("Toveri ei hyödy tästä perkistä"))
			elif _draft.size() >= pal["perks"].size():
				_say(Lang.t("Poista ensin jokin perkki klikkaamalla sitä"))
			else:
				_draft = _draft + [id]
		elif id in _draft:
			_draft = Campaign.forget(id, _draft)
		_retrain(index, tree, id))
	box.add_child(view)
	var text := Ui.label(Lang.t("Klikkaa perkkiä lisätäksesi tai poistaaksesi sen. Koulutuksen voi tehdä vain kerran.") if picked == "" else Lang.f("%s: %s", [Rules.section("perks")[picked]["name"], Rules.section("perks")[picked]["text"]]), 17, Ui.PAPER, 1160)
	text.custom_minimum_size.y = 74
	box.add_child(text)
	box.add_child(Ui.row([Ui.button(Lang.t("Vahvista koulutus"), _do.bind("pals", Pals.train.bind(index, _draft), Lang.t("Koulutus on valmis")), _draft.size() == pal["perks"].size()), Ui.button(Lang.t("Peru"), _train.bind(index, tree))]))


## Harvinaiset varusteet ja yksi parannettu ase.
func _black_market() -> void:
	var box := _shop_window("black", Lang.t("Pimeä kauppa"), 1040)
	for id: String in Rules.section("gear"):
		if Rules.section("gear")[id].get("rare", false) and (not Rules.section("gear")[id].has("scarce") or Campaign.state.get("armour_sale", false) or id in Campaign.state["gear"]):
			_gear_row(box, id, "black")
	var shelf: Array = Campaign.state["guns"].get("black", [])
	for i in shelf.size():
		box.add_child(_gun_row(shelf[i], [_add_button("black", "black", shelf[i], i, 15)]))
	box.add_child(Ui.label(Lang.t("Varasto vaihtuu joka vuorokausi."), 16, Ui.FADED.lightened(0.25)))
	box.add_child(Ui.button(Lang.t("Takaisin"), open.bind("store")))


func _gear_row(box: Control, id: String, place: String) -> void:
	var item: Dictionary = Rules.section("gear")[id]
	box.add_child(Ui.offer(item["name"], item["text"], Ui.row([_sell_button(place, "sell_gear", id), _add_button(place, "gear", id)], 10), Pictures.of(id)))


## Kaupan tai lääkärin tarvikkeet: määrä mukana, varasto ja sen täydennys.
func _goods(box: Control, shop: String) -> void:
	for id: String in Rules.section("shop"):
		var item: Dictionary = Rules.section("shop")[id]
		if item.get("place", "store") != shop:
			continue
		var wait := Campaign.refill_in(id)
		box.add_child(Ui.offer(Campaign.carried(id, item["name"]), Lang.t(item["text"]) + Lang.f(" Varastossa %d.", Campaign.in_stock(id)) + (Lang.f(" Lisää %d päivän päästä.", wait) if wait > 0 else ""),
				Ui.row([_sell_button(shop, "sell_item", id), _add_button(shop, "item", id)], 10), Pictures.of(id)))


func _store() -> void:
	var box := _shop_window("store", Lang.t("Kauppa"), 860)
	_goods(box, "store")
	for id: String in Rules.section("gear"):
		if not Rules.section("gear")[id].get("rare", false):
			_gear_row(box, id, "store")
	var doors: Array = []
	if not Rules.section("farm").keys().all(Campaign.has_room):
		doors.append(Ui.button(Lang.t("Rakennustarvikkeet"), open.bind("materials")))
	if Campaign.effects().has("black"):
		doors.append(Ui.button(Lang.t("Takahuone"), open.bind("black")))
	if not doors.is_empty():
		box.add_child(Ui.row(doors))


## Tarvikkeet farmin huoneisiin. Ne viedään suoraan farmille.
func _materials() -> void:
	var box := _begin(Lang.t("Rakennustarvikkeet"), 820)
	box.add_child(_money())
	box.add_child(Ui.label(Lang.t("Tarvikkeet viedään suoraan farmillesi."), 18))
	var batch := int(Rules.section("supplies")["batch"])
	for id: String in Rules.section("building"):
		box.add_child(Ui.offer(Lang.f("%s %d", [Rules.section("building")[id]["name"], batch]), Lang.f("Farmilla %d", Campaign.material(id)),
				Ui.deal(Campaign.material_price(id), Campaign.number("money"), Lang.t("Osta"), _do.bind("materials", Campaign.buy_material.bind(id), Lang.t("Tarvikkeet lähtivät farmille")))))
	for id: String in Rules.section("farm"):
		if not Campaign.has_room(id):
			box.add_child(Ui.label(Lang.f("%s: %s", [Rules.section("farm")[id]["name"], _needs(id)]), 16, Ui.FADED.lightened(0.25), 760))
	box.add_child(Ui.button(Lang.t("Takaisin"), open.bind("store")))


## "lankkuja 4 / 10, nauloja 5 / 5"
static func _needs(id: String) -> String:
	var needs: Dictionary = Rules.section("farm")[id]["needs"]
	return Lang.join(", ", needs.keys().map(func(what: String) -> String: return Lang.f("%s %d / %d", [Rules.section("building")[what]["name"].to_lower(), mini(Campaign.material(what), int(needs[what])), int(needs[what])])))


## Lääkärin kauppa: tarvikkeet ja vammat samaan kärryyn. Vamma paranee, kun kärry maksetaan.
func _doctor() -> void:
	_cart("doctor").tidy()
	var window := _shop_window("doctor", Lang.t("Lääkäri"), 900)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 7)
	_goods(box, "doctor")
	var hurt: Array = Campaign.state["injuries"]
	if hurt.is_empty():
		box.add_child(Ui.label(Lang.t("Olet terve."), 20))
	for i in hurt.size():
		_wound_row(box, hurt, i, "wound", -1)
	var pals: Array = Campaign.state["pals"]
	if not pals.is_empty():
		box.add_child(Ui.label(Lang.t("Toverit"), 20, Ui.GOLD))
	for i in pals.size():
		var pal: Dictionary = pals[i]
		box.add_child(Ui.offer(Campaign.name_of(pal), Lang.f("HP %d / %d", [int(pal["hp"]), Pals.max_hp(pal)]), _add_button("doctor", "care", "care", i)))
		for k in pal["injuries"].size():
			_wound_row(box, pal["injuries"], k, "pal_wound", i)
	if box.get_child_count() <= 9:
		window.add_child(box)
		return
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size.y = 560
	scroll.add_child(box)
	window.add_child(scroll)
	scroll.get_v_scroll_bar().value_changed.connect(func(at: float) -> void: _doctor_at = int(at))
	var back := _doctor_at
	await get_tree().process_frame
	if is_instance_valid(scroll):
		scroll.scroll_vertical = back


## Vamma kuin tavara. Sama vamma kahdesti on kaksi riviä, ja kumpikin menee kärryyn kerran.
func _wound_row(box: Control, all: Array, at: int, kind: String, pal: int) -> void:
	var id: String = all[at]
	var injury: Dictionary = Rules.section("injuries")[id]
	if injury.get("only", "") == "limb":
		var whose: String = injury["name"] if pal < 0 else Lang.f("%s: %s", [Campaign.name_of(Campaign.state["pals"][pal]), injury["name"].to_lower()])
		var fit: Control = Control.new()
		if id in ["kasi_pois", "jalka_pois"]:
			var credit := Campaign.on_credit(pal)
			fit = Ui.deal(Campaign.limb_price(), Campaign.limb_price() if credit else _cart("doctor").left(), Lang.t("Velaksi") if credit else Lang.t("Puukäsi") if id == "kasi_pois" else Lang.t("Puujalka"), _do.bind("doctor", Campaign.fit_limb.bind(id, pal), Lang.t("Uusi raaja on paikallaan")))
		box.add_child(Ui.offer(whose, Rules.injury_text(id, all), fit, Pictures.of(id)))
		return
	var add := _add_button("doctor", kind, id, pal)
	if _cart("doctor").count(kind, id, pal) > all.slice(0, at).count(id):
		add = Ui.deal(Campaign.doctor_price(), _cart("doctor").left(), "", func() -> void: pass, Lang.t("Kärryssä"))
	var buttons: Array = [add]
	if kind == "wound" and Campaign.number("kits") > 0:
		buttons.push_front(Ui.button(Lang.t("Hoida itse"), _do.bind("doctor", Campaign.use_kit.bind(id), Lang.f("Parani: %s", injury["name"])), true, 16))
	var title: String = injury["name"] if pal < 0 else Lang.f("%s: %s", [Campaign.name_of(Campaign.state["pals"][pal]), injury["name"].to_lower()])
	box.add_child(Ui.offer(title, Rules.injury_text(id, all), Ui.row(buttons, 10), Pictures.of(id)))


static func weapon_text(id: String) -> String:
	return Notebook.weapon_text(id)


## Aseen nimi, luvut ja parannukset sekä napit oikealla.
func _gun_row(id: String, buttons: Array) -> HBoxContainer:
	var numbers := Ui.label(weapon_text(id) + ("\n" + Rules.mod_text(id) if Rules.tier(id) > 0 else ""), 15, Ui.FADED.lightened(0.25))
	numbers.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return Ui.row([Pictures.of(id, 32.0), Ui.label(Rules.title(id), 18, Ui.GOLD.lightened(0.3) if Rules.tier(id) > 0 else Ui.PAPER, 215), numbers] + buttons, 8)


## Panosten rivi: myynti ja osto lipas kerrallaan tai kerralla täyteen.
func _rounds_row(box: Control, kind: String) -> void:
	var data: Dictionary = Rules.section("rounds")[kind]
	var cart := _cart("guns")
	var clip := int(data["clip"])
	var price := Cart.price_of({"kind": "rounds", "id": kind})
	var room := Campaign.rounds_max(kind) - Campaign.rounds(kind) - cart.count("rounds", kind)
	var why := cart.why_not("rounds", kind)
	var buttons: Array = []
	var own := mini(clip, Campaign.rounds(kind) - cart.count("sell_rounds", kind))
	buttons.append(Ui.button(Lang.f("Myy %d kpl, %d $", [maxi(own, 1), maxi(own, 1) * Campaign.resale("rounds", kind)]), func() -> void:
		cart.add_rounds("sell_rounds", kind, clip)
		open("guns"), own > 0, 15))
	for amount: int in [mini(clip, maxi(room, 1)), clampi(cart.left() / maxi(price, 1), 1, maxi(room, 1))]:
		buttons.append(Ui.deal(price * amount, cart.left(), Lang.f("+%d kpl", amount), func() -> void:
			cart.add_rounds("rounds", kind, amount)
			open("guns"), "" if why == Lang.t("Ei varaa") else why, 15))
	var words := Ui.label(Lang.f("%d / %d, %d $ kappale", [Campaign.rounds(kind), Campaign.rounds_max(kind), price]), 15, Ui.FADED.lightened(0.25))
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(Ui.row([Ui.label(data["name"], 18, Ui.PAPER, 250), words] + buttons, 8))


## Asekaupan arvottu hylly.
func _gun_shelf() -> void:
	var box := _shop_window("guns", Lang.t("Asekauppa"), 1100)
	var goods := VBoxContainer.new()
	goods.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	goods.add_child(Ui.label(Lang.t("Panokset"), 18, Ui.GOLD))
	for kind: String in Campaign.round_kinds():
		_rounds_row(goods, kind)
	if Campaign.round_kinds().has("arrow"):
		_goods(goods, "guns")
	for part: Array in [[Lang.t("Ampuma-aseet"), "guns"], [Lang.t("Lähitaistelu"), "blades"]]:
		goods.add_child(Ui.label(part[0], 18, Ui.GOLD))
		var shelf: Array = Campaign.state["guns"][part[1]]
		for i in shelf.size():
			goods.add_child(_gun_row(shelf[i], [_add_button("guns", part[1], shelf[i], i, 15)]))
		if shelf.is_empty():
			goods.add_child(Ui.label(Lang.t("Loppuunmyyty"), 16, Ui.FADED))
	goods.add_child(_gun_row("knife", [_add_button("guns", "knife", "knife", -1, 15)]))
	if goods.get_child_count() > 10:   # myydyt aseet pidentävät hyllyä
		var scroll := ScrollContainer.new()
		scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
		scroll.custom_minimum_size.y = 500
		scroll.add_child(goods)
		box.add_child(scroll)
	else:
		box.add_child(goods)
	box.add_child(Ui.label(Lang.t("Hylly vaihtuu joka vuorokausi."), 16, Ui.FADED.lightened(0.25)))
	box.add_child(Ui.button(Lang.t("Omat aseet: myy ja paranna"), open.bind("smith")))


## Omat aseet: myynti, tierin nosto, parannuksen arpominen uudelleen ja haulikon sahaaminen.
func _smith() -> void:
	var box := _shop_window("guns", Lang.t("Aseseppä"), 1180, "smith")
	var smith := int(Campaign.effects().get("smith", 0))
	box.add_child(Ui.label([Lang.t("Perkillä Asemuutokset aseen voi nostaa tasolle I ja perkillä Mestariase tasolle II."), Lang.t("Voit nostaa aseen tasolle I."), Lang.t("Voit nostaa aseen tasolle II.")][mini(2, smith)]
			+ Lang.f(" Yhden parannuksen arpominen uudelleen maksaa %d $.", Campaign.reroll_price()), 16, Ui.FADED.lightened(0.25)))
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
	box.add_child(Ui.button(Lang.t("Hyllylle"), open.bind("guns")))


func _smith_row(list: Control, where: Array) -> void:
	var id := Campaign.gun_at(where)
	var cart := _cart("guns")
	var money := cart.left()
	var why := Lang.t("Kärryssä") if cart.busy(where) else ""
	var buttons: Array = []
	if Rules.broken(id):
		buttons.append(Ui.deal(Campaign.repair_price(id), money, Lang.t("Korjaa"), _add_job.bind("fix", where), why, 15))
	if Campaign.can_upgrade(id):
		buttons.append(Ui.deal(Campaign.upgrade_price(id), money, Lang.t("Nosta tasoa"), _add_job.bind("up", where), why, 15))
	if where[0] == "stash" and Rules.base(id) == "shotgun" and not Rules.broken(id) and Campaign.effects().has("smith"):
		buttons.append(Ui.button(Lang.t("Sahaa"), _add_job.bind("saw", where), why == "", 15))
	if where[0] == "stash" or (where[0] == "knives" and Rules.tier(id) > 0):
		buttons.append(Ui.button(Lang.f("Myy %d $", Campaign.sell_price(id)) if why == "" else why, _add_job.bind("sell", where), why == "", 15))
	elif where[0] == "arms":
		buttons.append(Ui.label("mukana", 16, PerkTree.LEARNED))
	list.add_child(_gun_row(id, buttons))
	var mods := Rules.mods(id)
	if not mods.is_empty() and not Rules.broken(id):
		var row: Array = [Ui.label(Lang.t("Arvo uudelleen:"), 15, Ui.FADED.lightened(0.25), 140), Ui.label(Lang.f("%d $", Campaign.reroll_price()), 15, Ui.GOLD if money >= Campaign.reroll_price() else Ui.SHORT, 60)]
		for mod: String in mods:
			row.append(Ui.button(Rules.section("mods")[mod]["name"], _add_job.bind("reroll", where, mod), why == "" and money >= Campaign.reroll_price(), 14))
		list.add_child(Ui.row(row, 8))


func _add_job(kind: String, where: Array, mod := "") -> void:
	_cart("guns").add_job(kind, where, mod)
	open("smith")

## Farmin huone: raunion voi rakentaa uudelleen, ja omassa sängyssä voi nukkua.
func _room(id: String) -> void:
	var room: Dictionary = Rules.section("farm")[id]
	var done := Campaign.has_room(id)
	var box := _begin(room["name"], 640)
	box.add_child(_money())
	box.add_child(Ui.label(room["text"], 20, Ui.PAPER, 580))
	if not done:
		box.add_child(Ui.label(Lang.f("Tarvikkeet: %s", _needs(id)), 18, Ui.PAPER, 580))
		box.add_child(Ui.deal(int(room["price"]), Campaign.number("money"), Lang.t("Rakenna uudelleen"), _build_room.bind(id), "" if Campaign.lacking(id).is_empty() else Lang.t("Tarvikkeita puuttuu")))
	elif id == "bed":
		box.add_child(Ui.label(Lang.f("HP %d / %d", [Campaign.number("hp"), Campaign.max_hp()]), 20))
		box.add_child(Ui.button(Lang.t("Nuku") if Campaign.can_sleep() else Lang.t("Et ole väsynyt"), _sleep.bind("bed", _rest.bind(true), Lang.t("Nukuit hyvin")), Campaign.can_sleep()))


func _build_room(id: String) -> void:
	if Campaign.build(id):
		_sounds.play("cash", _player.position)
		Campaign.tell("Valmistui: %s", [Rules.section("farm")[id]["name"].to_lower()])
		_travel_to({"place": "farm", "door": id})


## Kaupungin ja farmin välillä. door: paikka, jonka edestä kävely alkaa.
func _travel_to(where: Dictionary) -> void:
	next = where
	get_tree().change_scene_to_file("res://town.tscn")


## Nimet ilman toistoa. Monitasoisen perkin tasot näkyvät numerona, tuntemattomat ohitetaan.
static func perk_names(ids: Array, section: String) -> Array:
	return Rules.names(ids, section)


