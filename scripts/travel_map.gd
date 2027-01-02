extends Control
## Kartta (kohta 188): voxelimaailma, jossa ratsastetaan. Klikkaus maastoon tai paikkaan lähettää matkaan, aika kuluu vain liikkuessa.
## Säännöt ovat tiedostossa world.gd.

const Lang := preload("res://scripts/lang.gd")
const Ui := preload("res://scripts/ui.gd")
const Biomes := preload("res://scripts/biomes.gd")
const Maps := preload("res://scripts/maps.gd")
const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")
const World := preload("res://scripts/world.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Pals := preload("res://scripts/pals.gd")

signal chosen(mission: Dictionary)
signal to_board
signal closed
signal retired
signal to_farm

const LINE := Color("5a3a22")
const HOURS := {6: "aamu", 9: "päivä", 17: "ilta", 21: "yö"}
const SIDE := 390.0
const RATE := 2.4              # tuntia sekunnissa
const STEP := 0.2              # tuntia kerralla: ryhmät ja pelaaja liikkuvat vuorotellen
const COLORS := {"bandits": Color("8a2f22"), "traders": Color("d8c48a"), "law": Color("3c5f8a"), "boss": Color("1c1a1e"), "gang": Color("5a1420")}
const NAMES := {"bandits": "Rosvojoukko", "traders": "Kauppiaat", "law": "Seriffin miehet", "boss": "Etsityn pomon jengi", "gang": "Jengi perässäsi"}
const PLACES := {"kaivos": "Hylätty kaivos", "asema": "Hylätty asema", "kappeli": "Vanha kappeli", "karavaani": "Karavaanin jäänteet", "linnake": "Linnakkeen rauniot",
		"mylly": "Palanut mylly", "leiri": "Hylätty leiri", "majatalo": "Autio majatalo"}

static var _mesh: ArrayMesh            # maailma on aina sama, joten malli tehdään kerran
static var _models: Dictionary = {}

var fast := false
var paused := true                     # kartta aukeaa pysäytettynä, välilyönti jatkaa (kohta 197)
var _halt: Button
var leads := false                     # lähdettiin itse liikkeelle
var watch := false                     # verkkopeli: kaveri ohjaa matkaa
var _cover: Control
var _missions: Array
var _selected := -1
var _details := VBoxContainer.new()
var _frame := SubViewportContainer.new()
var _view := SubViewport.new()
var _camera := Camera3D.new()
var _sun := DirectionalLight3D.new()
var _lamps: Array[OmniLight3D] = []
var _over := Control.new()
var _pins: Array = []                  # [ohjain, paikka maailmassa, siirto ruudulla]
var _rider: Node3D
var _figures: Dictionary = {}          # ryhmän tunnus -> [malli, pääkallot]
var _ruins: Dictionary = {}
var _clock := Ui.label("", 24)
var _pace: Button
var _camp: Button
var _spot: Vector2                     # pelaajan paikka ruutuina
var _path: Array[Vector2i] = []
var _preview: Array[Vector2i] = []
var _goal: Dictionary = {}             # tehtävä, johon ollaan matkalla
var _place := ""                       # "town" tai "farm", kun matka päättyy sinne
var _until := 0.0                      # leiriytyminen: mihin tuntiin asti
var _met := false                      # kohtaaminen odottaa vastausta


func _init(missions: Array) -> void:
	_missions = missions
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	World.build()
	World.settle(_missions)
	World.fill_bands()
	World.seen()
	_spot = Vector2(World.here())
	get_tree().root.disable_3d = true   # kaupunkia ei piirretä kartan alla
	_frame.stretch = true
	_frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_frame.offset_right = -SIDE
	add_child(_frame)
	_view.own_world_3d = true
	_view.handle_input_locally = false
	_view.msaa_3d = Viewport.MSAA_2X
	_frame.add_child(_view)
	_build_land()
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.offset_right = -SIDE
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.clip_contents = true
	_over.draw.connect(_draw_route)
	add_child(_over)
	_pin(Ui.button(Lang.t("Pölylaakso"), go_home, true, 19), Vector2(World.TOWN), Vector2(0, 30))
	_pin(Ui.button(Lang.t("Farmi"), go_farm, true, 16), Vector2(World.FARM), Vector2(0, 22))
	for i in _missions.size():
		if not _missions[i].get("taken", false):
			continue   # vain hyväksytyt tehtävät näkyvät kartalla (kohta 202)
		var at := Vector2(World.cell_of(_missions[i]))
		_add_model("flag", at)
		_pin(Ui.button(_missions[i]["place"], select.bind(i), true, 17), at, Vector2(0, 24))
		_pin(_plate(int(_missions[i]["difficulty"]), Campaign.elite_of(_missions[i])), at, Vector2(0, -38))
	for id: String in World.seen():
		_show_ruin(id)
	_rider = _add_model("rider", _spot)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Ui.box(Color(0.16, 0.1, 0.06, 0.95), Color("a87a44"), 4, 22))
	side.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	side.offset_left = -SIDE
	add_child(side)
	_details.add_theme_constant_override("separation", 10)
	side.add_child(_details)
	_clock.add_theme_constant_override("outline_size", 9)
	_pace = Ui.button("", func() -> void: fast = not fast, true, 17)
	_halt = Ui.button("", func() -> void: set_paused(not paused), true, 17)
	_camp = Ui.button(Lang.t("Leiriydy aamuun"), camp, true, 17)
	var bar := Ui.row([_clock, _halt, _pace, _camp], 16)
	bar.position = Vector2(20, 14)
	add_child(bar)
	select(-1)


func _exit_tree() -> void:
	get_tree().root.disable_3d = false


# --- Näkymä ---

static func _high(c: Vector2i) -> float:
	return 0.0 if World._road.has(c) or World._river.has(c) else {"vuoristo": 0.8, "punakallio": 0.6}.get(World.biome(c), 0.0)


static func _on_land(at: Vector2) -> Vector3:
	return Vector3(at.x + 0.5, 0.5 + _high(Vector2i(at.round())), at.y + 0.5)


func _build_land() -> void:
	if _mesh == null:
		_mesh = Voxels.build_mesh(_land_voxels(), 0.5, Vector3.ZERO)
	var ground := MeshInstance3D.new()
	ground.mesh = _mesh
	_view.add_child(ground)
	_view.add_child(_sun)
	for at: Vector2i in [World.TOWN, World.FARM]:
		var lamp := OmniLight3D.new()   # ikkunoiden valo illalla
		lamp.light_color = Color("ffb04a")
		lamp.omni_range = 6.0 if at == World.TOWN else 3.5
		lamp.position = _on_land(Vector2(at)) + Vector3(0, 2.2, 0.6)
		_view.add_child(lamp)
		_lamps.append(lamp)
	var around := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color("2a1d13")
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color("c8c4d8")
	air.ambient_light_energy = 0.55
	around.environment = air
	_view.add_child(around)
	_camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	_camera.rotation_degrees.x = -60.0
	_camera.position = Vector3(World.SIZE.x / 2.0, 0, World.SIZE.y / 2.0 + 0.5) + _camera.basis.z * 80.0
	_camera.far = 200.0
	_view.add_child(_camera)
	_camera.current = true
	for i in 9:
		_add_model("house", Vector2(World.TOWN) + Vector2([-2.6, -1.3, 0, 1.3, 2.6, -2.0, -0.7, 0.7, 2.0][i], -0.9 if i < 5 else 1.0), i)
	_add_model("house", Vector2(World.FARM), 3)
	_add_model("field", Vector2(World.FARM) + Vector2(-1.9, 0.2))


## Yksi ruutu on 2 x 2 voxelia.
static func _land_voxels() -> Dictionary:
	var v := {}
	var luck := RandomNumberGenerator.new()
	luck.seed = 88
	var wood := Color("7a5230")
	for x in World.SIZE.x * 2:
		for z in World.SIZE.y * 2:
			var c := Vector2i(x / 2, z / 2)
			var id := World.biome(c)
			var look: Dictionary = Biomes.of(id)
			var ground: Color = (look["low"] as Color).lerp(look["high"], luck.randf())
			var road: bool = World._road.has(c)
			if World._river.has(c):
				var kind: String = World._cross.get(c, "")
				v[Vector3i(x, -1, z)] = Color("3f7f9c").lerp(Color("5a9db4"), luck.randf())
				if kind == "bridge":
					v[Vector3i(x, 0, z)] = wood.lightened(0.12 * float(x % 2))
				elif kind == "ford" and (x + z) % 2 == 0:
					v[Vector3i(x, -1, z)] = Color("b3a58a")
				continue
			if World._rail.has(c) and z % 2 == 0:
				ground = Color("3a322c") if x % 2 == 0 else Color("8a8d92")
			elif road:
				ground = Color("8a5f38").lerp(Color("7a5230"), luck.randf())
			v[Vector3i(x, 0, z)] = ground
			if road or World._rail.has(c) or Vector2(c - World.TOWN).length() < 5.0 or Vector2(c - World.FARM).length() < 3.0:
				continue
			match id:
				"metsa":
					if luck.randf() < 0.42:
						var leaf := Color("3f5a2c").lerp(Color("5f7a38"), luck.randf())
						v[Vector3i(x, 1, z)] = leaf.darkened(0.25)
						v[Vector3i(x, 2, z)] = leaf
						if luck.randf() < 0.5:
							v[Vector3i(x, 3, z)] = leaf.lightened(0.1)
				"vuoristo":
					var peak := clampi(1 + int((World.height(x / 2.0, z / 2.0) - 0.17) * 14.0 + luck.randf() * 0.9), 1, 5)
					for y in range(1, peak + 1):
						v[Vector3i(x, y, z)] = Color("e8ecf0") if y >= 4 else (look["strata"] as Array)[y % 4]
				"punakallio":
					for y in range(1, 2 + int(luck.randf() < 0.7)):
						v[Vector3i(x, y, z)] = (look["strata"] as Array)[y % 4]
				"preeria":
					if luck.randf() < 0.03:
						v[Vector3i(x, 1, z)] = Color("6f8a3c")
				"aavikko":
					if luck.randf() < 0.012:
						v[Vector3i(x, 1, z)] = Color("5f8a4c")
						v[Vector3i(x, 2, z)] = Color("6f9a58")
	return v


## Pienet mallit kartalle. Väri tai muunnelma on tone.
static func _shape(kind: String, tone: int) -> Dictionary:
	var v := {}
	match kind:
		"house":
			var wall: Color = [Color("a86a42"), Color("c8a878"), Color("8a5a3a"), Color("b8b0a0")][tone % 4]
			Voxels.box(v, Vector3i(-2, 0, -2), Vector3i(5, 4, 4), wall)
			Voxels.box(v, Vector3i(-3, 4, -2), Vector3i(7, 1, 4), Color("5a3a28"))
			Voxels.box(v, Vector3i(-2, 5, -2), Vector3i(5, 1, 4), Color("6a4630"))
			Voxels.box(v, Vector3i(0, 0, 2), Vector3i(1, 2, 1), Color("3a2418"))
		"field":
			for x in 9:
				for z in 7:
					v[Vector3i(x - 4, int(x % 2 == 0), z - 3)] = Color("d8b848") if x % 2 == 0 else Color("7a5a34")
		"ruin":
			for at: Vector3i in [Vector3i(-2, 0, -2), Vector3i(-2, 1, -2), Vector3i(-2, 2, -2), Vector3i(-1, 0, -2), Vector3i(0, 0, -2), Vector3i(0, 1, -2), Vector3i(2, 0, -2), Vector3i(-2, 0, 0), Vector3i(-2, 1, 0), Vector3i(2, 0, 1), Vector3i(2, 1, 1), Vector3i(0, 0, 1)]:
				v[at] = Color("6a5f54")
		"flag":
			Voxels.box(v, Vector3i(0, 0, 0), Vector3i(1, 9, 1), Color("4a3220"))
			Voxels.box(v, Vector3i(1, 5, 0), Vector3i(4, 3, 1), Color("c83a24"))
		"wagon":
			Voxels.box(v, Vector3i(-3, 1, -1), Vector3i(6, 1, 3), Color("7a5230"))
			Voxels.box(v, Vector3i(-3, 2, -1), Vector3i(6, 3, 3), Color("ece4d0"))
			Voxels.box(v, Vector3i(4, 1, 0), Vector3i(3, 2, 1), Color("6a4426"))
			for x: int in [-2, 2]:
				Voxels.box(v, Vector3i(x, 0, 2), Vector3i(1, 2, 1), Color("3a2a1c"))
		_:   # ratsastaja: "rider" = pelaaja, muut ryhmän väreillä
			var coat: Color = COLORS.get(kind, Color("e8b83c"))
			for shift: int in [0] if kind == "rider" else [-4, 3]:
				var horse := Color("6a4426") if shift <= 0 else Color("4a3a30")
				var z := 0 if shift == 0 else shift / 2
				Voxels.box(v, Vector3i(shift - 2, 2, z), Vector3i(5, 2, 1), horse)
				Voxels.box(v, Vector3i(shift + 3, 3, z), Vector3i(1, 3, 1), horse)
				v[Vector3i(shift + 4, 5, z)] = horse
				for x: int in [-2, 2]:
					Voxels.box(v, Vector3i(shift + x, 0, z), Vector3i(1, 2, 1), horse.darkened(0.2))
				Voxels.box(v, Vector3i(shift, 4, z), Vector3i(1, 3, 1), coat)
				v[Vector3i(shift, 7, z)] = Color("d9a077")
				Voxels.box(v, Vector3i(shift - 1, 8, z), Vector3i(3, 1, 1), Color("3a2a1c") if kind != "rider" else Color("f0dca0"))
	return v


func _add_model(kind: String, at: Vector2, tone := 0) -> MeshInstance3D:
	var key := "%s%d" % [kind, tone % 4]
	if not _models.has(key):
		_models[key] = Voxels.build_mesh(_shape(kind, tone), 0.2 if kind in ["house", "field", "ruin", "flag"] else 0.32, Vector3(-0.5, 0, -0.5))
	var node := MeshInstance3D.new()
	node.mesh = _models[key]
	node.position = _on_land(at)
	_view.add_child(node)
	return node


## Ohjain kiinni kartan paikkaan.
func _pin(node: Control, at: Vector2, shift: Vector2) -> void:
	_over.add_child(node)
	_pins.append([node, at, shift])


func _plate(skulls: int, elite := false) -> PanelContainer:
	var plate := PanelContainer.new()   # tumma pohja, jotta kallot erottuvat maastosta
	plate.add_theme_stylebox_override("panel", Ui.box(Color(0.16, 0.1, 0.06, 0.9), LINE, 1, 4))
	plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
	plate.add_child(Ui.Skulls.new(skulls, 1.6, elite))
	return plate


func _on_screen(at: Vector2) -> Vector2:
	return _camera.unproject_position(_on_land(at))


func _show_ruin(id: String) -> void:
	if _ruins.has(id):
		return
	var at := Vector2(World.RUINS[id])
	_ruins[id] = _add_model("ruin", at)
	_pin(Ui.button(PLACES[id], go.bind(World.RUINS[id]), true, 14), at, Vector2(0, 18))


func _update_view() -> void:
	var aspect := maxf(0.5, _frame.size.x / maxf(1.0, _frame.size.y))
	_camera.size = maxf(World.SIZE.y * sin(deg_to_rad(60.0)) + 4.0, (World.SIZE.x + 2.0) / aspect)
	for pin: Array in _pins:
		var node: Control = pin[0]
		node.position = (_on_screen(pin[1]) + pin[2] - node.size * Vector2(0.5, 0.5)).clamp(Vector2(4, 54), (_over.size - node.size - Vector2(4, 4)).max(Vector2(4, 54)))
	var before := _rider.position
	_rider.position = _on_land(_spot)
	if absf(_rider.position.x - before.x) > 0.001:
		_rider.scale.x = signf(_rider.position.x - before.x)
	_rider.position.y += absf(sin(Time.get_ticks_msec() * 0.012)) * 0.14 if is_moving() else 0.0
	var left := _figures.keys()
	for band: Dictionary in World.bands():
		var id := int(band["id"])
		var at := Vector2(float(band["x"]), float(band["y"]))
		if not _figures.has(id):
			var skulls: Control = _plate(int(band["skulls"]), band["kind"] in ["boss", "gang"]) if int(band["skulls"]) > 0 else null
			if skulls != null:
				_over.add_child(skulls)
			_figures[id] = [_add_model("wagon" if band["kind"] == "traders" else band["kind"], at), skulls]
		left.erase(id)
		var seen := World.is_seen(band, _spot)
		_figures[id][0].visible = seen
		_figures[id][0].position = _on_land(at)
		if _figures[id][1] != null:
			_figures[id][1].visible = seen
			_figures[id][1].position = _on_screen(at) + Vector2(-_figures[id][1].size.x / 2.0, -38)
	for id: int in left:
		for node: Variant in _figures[id]:
			if node != null:
				node.queue_free()
		_figures.erase(id)
	var hour := World.clock()
	_light(hour)
	_clock.text = Lang.f("Päivä %d, klo %02d:%02d", [Campaign.number("day"), int(hour), int(fmod(hour, 1.0) * 60.0)])
	_pace.text = Lang.t("Nopeus 3x") if fast else Lang.t("Nopeus 1x")
	_halt.visible = World.is_away() and not watch
	_halt.disabled = _met
	_halt.text = Lang.t("[Space] Käynnistä aika") if paused else Lang.t("[Space] Pysäytä aika")
	_camp.visible = World.is_away()
	_camp.disabled = is_moving() or _met
	_over.queue_redraw()



## Aurinko kiertää idästä länteen: aamu ja ilta ovat oransseja, yö sininen (kohta 198).
func _light(hour: float) -> void:
	var day := (fposmod(hour, 24.0) - 5.0) / 16.0   # aurinko on ylhäällä klo 5-21
	var high := sin(PI * day) if day > 0.0 and day < 1.0 else 0.0
	var light := smoothstep(0.0, 0.3, high)
	_sun.rotation_degrees = Vector3(-22.0 - 38.0 * high, lerpf(75.0, -75.0, day), 0) if high > 0.0 else Vector3(-52, -38, 0)
	_sun.light_color = Color("8fa4e0").lerp(Color("ff9650"), smoothstep(0.0, 0.16, high)).lerp(Color("fff6e6"), smoothstep(0.2, 0.7, high))
	_sun.light_energy = lerpf(0.5, 1.15, light)
	_frame.modulate = Color(0.68, 0.74, 1.0).lerp(Color.WHITE, light)
	for lamp: OmniLight3D in _lamps:
		lamp.light_energy = 3.0 * (1.0 - light)


func _draw_route() -> void:
	var way := _preview if _path.is_empty() else _path   # valitun tehtävän reitti näkyy jo ennen lähtöä
	if way.is_empty():
		return
	var from := _on_screen(_spot)
	for i in way.size():
		var to := _on_screen(Vector2(way[i]))
		if i % 2 == 0:
			_over.draw_line(from, to, LINE, 7.0)
			_over.draw_line(from, to, Color("ffe08a"), 3.0)
		from = to
	_over.draw_circle(from, 6.0, Color("ffe08a"))


# --- Liikkuminen ---

func is_moving() -> bool:
	return not _path.is_empty() or _until > 0.0


func _gui_input(event: InputEvent) -> void:
	if watch:
		return
	var click := event as InputEventMouseButton
	if click == null or not click.pressed or _met or click.position.x > size.x - SIDE:
		return
	if click.button_index == MOUSE_BUTTON_RIGHT:
		stop()
	elif click.button_index == MOUSE_BUTTON_LEFT:
		var from := _camera.project_ray_origin(click.position)
		var way := _camera.project_ray_normal(click.position)
		var hit := from + way * ((0.5 - from.y) / way.y)
		var c := Vector2i(floori(hit.x), floori(hit.z)).clamp(Vector2i.ZERO, World.SIZE - Vector2i.ONE)
		go(c if World.is_open(c) else World.nearest(c))


func set_paused(yes: bool) -> void:
	if _met or watch:
		return
	paused = yes
	if yes and World.is_away():
		Campaign.save()


func _unhandled_key_input(event: InputEvent) -> void:
	if event.pressed and not event.echo and event.physical_keycode == KEY_SPACE and World.is_away():
		set_paused(not paused)
		get_viewport().set_input_as_handled()


func stop() -> void:
	_path.clear()
	_goal = {}
	_place = ""
	_until = 0.0


## Ratsastaa ruutuun. Palauttaa false, jos sinne ei pääse.
func go(to: Vector2i) -> bool:
	if _met:
		return false
	stop()
	_path = World.route(Vector2i(_spot.round()), to)
	paused = false
	if to == World.TOWN:
		_place = "town"
	elif to == World.FARM:
		_place = "farm"
	return not _path.is_empty()


func go_home() -> void:
	if not World.is_away():
		closed.emit()
	elif not go(World.TOWN) and not _met:
		_arrive_home("town")


func go_farm() -> void:
	if not go(World.FARM) and not _met:
		_arrive_home("farm")


func ride(mission: Dictionary) -> void:
	if _met:
		return
	_start()
	World.send_gang(mission)
	if go(World.cell_of(mission)):
		_goal = mission
	elif Vector2i(_spot.round()) == World.cell_of(mission):
		_reach(mission)


func camp() -> void:
	if is_moving() or _met or not World.is_away():
		return
	var morning := float(Rules.section("world")["morning"]) - 1.0
	paused = false
	_until = World.now() + fposmod(morning - World.clock(), 24.0)


func _start() -> void:
	leads = true
	if not World.is_away():
		Campaign.state["clock"] = World.clock()
		Campaign.state["at"] = [World.TOWN.x, World.TOWN.y]
		select(_selected)   # ruksi pois matkan ajaksi


## Johdetaanko matkaa juuri nyt. Kun johtaja pysähtyy, kumpikin voi jatkaa.
func is_leading() -> bool:
	return leads and not watch and (not paused or _met) and Campaign.state.has("at")


## Kaveri ratsastaa edellä: tämä näkymä seuraa.
func follow(leader: String) -> void:
	stop()
	_met = false
	watch = true
	_cover = ColorRect.new()
	_cover.color = Color(0, 0, 0, 0.001)
	_cover.set_anchors_preset(Control.PRESET_FULL_RECT)
	_cover.mouse_filter = Control.MOUSE_FILTER_STOP
	add_child(_cover)
	var words := Ui.label(Lang.f("%s ratsastaa edellä", leader), 26, Ui.GOLD)
	words.add_theme_constant_override("outline_size", 9)
	_cover.add_child(words)
	words.position = Vector2(24, 76)


## Matkan johtaja pysähtyi pois kartalta: ohjat ovat taas vapaat.
func free_reins() -> void:
	watch = false
	leads = false
	paused = true
	_spot = Vector2(World.here())
	select(-1)
	if _cover != null:
		_cover.queue_free()
		_cover = null


func _process(delta: float) -> void:
	if watch:
		if is_inside_tree():
			_spot = _spot.lerp(Vector2(World.here()), minf(1.0, delta * 4.0))
			_update_view()
		return
	if not paused and not _met and (is_moving() or World.is_away()):
		if is_moving():
			_start()
		leads = true
		var time := delta * RATE * (3.0 if fast else 1.0) * (2.0 if _until > 0.0 else 1.0)
		while time > 0.0 and not paused and not _met and World.is_away():
			_advance(minf(time, STEP))
			time -= STEP
	if is_inside_tree():
		_update_view()


func _advance(time: float) -> void:
	var left := time
	var rode := not _path.is_empty()
	var busy := is_moving()
	if _until > 0.0 and World.now() + time >= _until:
		_until = 0.0
	while left > 0.0001 and not _path.is_empty():
		var next := Vector2(_path[0])
		var far := _spot.distance_to(next)
		var need := far * float(Rules.section("world")["hours"]) / World.pace(_path[0])
		if need <= left:
			_spot = next
			_path.pop_front()
			left -= need
		else:
			_spot = _spot.move_toward(next, far * left / need)
			left = 0.0
	if not rode:
		left = 0.0   # paikallaan aika kulkee silti
	Campaign.pass_hours(time - left)
	Campaign.state["at"] = [roundi(_spot.x), roundi(_spot.y)]
	var found := World.discover(_spot)
	if found != "":
		_show_ruin(found)
	var id := _ruin_here()
	var band := World.move(time - left, _spot)
	if not band.is_empty():
		_meet(band)
	elif id != "":
		_search(id)
	elif busy and _path.is_empty() and _until <= 0.0:
		if not _goal.is_empty():
			_reach(_goal)
		elif _place != "":
			_arrive_home(_place)
		else:
			Campaign.save()


func _reach(mission: Dictionary) -> void:
	stop()
	mission["hour"] = int(World.clock())
	chosen.emit(mission)


func _arrive_home(place: String) -> void:
	stop()
	Campaign.state.erase("at")
	if place == "town":
		Campaign.deliver()
	Campaign.save()
	if place == "farm":
		to_farm.emit()
	else:
		closed.emit()


# --- Kohtaamiset ---

func _panel(title: String, text: String) -> void:
	_met = true
	_until = 0.0
	_selected = -1
	for child in _details.get_children():
		child.queue_free()
	_details.add_child(Ui.label(title, 28, Ui.GOLD, 330))
	_details.add_child(Ui.label(text, 20, Ui.PAPER, 330))


func _go_on() -> void:
	_met = false
	Campaign.save()
	if _path.is_empty():
		if not _goal.is_empty():
			_reach(_goal)
			return
		if _place != "":
			_arrive_home(_place)
			return
	select(_missions.find(_goal) if not _goal.is_empty() else -1)


func _meet(band: Dictionary) -> void:
	match band["kind"]:
		"traders":
			band["met"] = World.now() + 12.0
			_trade(band)
		"law":
			band["met"] = World.now() + 24.0
			_panel(NAMES["law"], "Seriffin miehet partioivat teillä ja pitävät yllä järjestystä.")
			_details.add_child(Ui.button(Lang.t("Jatka matkaa"), _go_on))
		_:
			var text := "He saivat sinut kiinni."
			if band["kind"] == "gang":
				text = Lang.f("%s ja jengi saivat sinut kiinni.", Rules.section("bosses")[band["gang"]]["name"])
			elif band.has("cargo"):
				text = "He haluavat viedä lastisi."
			elif band.get("mood", "") == "flee":
				text = "Sait heidät kiinni."
			_panel(NAMES[band["kind"]], text)
			_details.add_child(Ui.Skulls.new(int(band["skulls"]), 4.0, band["kind"] == "boss"))
			_details.add_child(Ui.label(Lang.t("Taistelusta voi paeta, mutta silloin ei saa palkkiota."), 18, Ui.FADED.lightened(0.3), 330))
			_details.add_child(Ui.button(Lang.t("Taistele"), fight.bind(band), true, 24))


func fight(band: Dictionary) -> void:
	_met = false
	stop()
	chosen.emit(Campaign.band_mission(band, World.biome(Vector2i(_spot.round()))))


## Kauppiailta saa kahta tarviketta alennuksella.
func _trade(band: Dictionary) -> void:
	_panel(NAMES["traders"], "Kauppiaat myyvät tarvikkeita halvemmalla kuin kaupungin kaupat.")
	var luck := RandomNumberGenerator.new()
	luck.seed = int(band["seed"]) + Campaign.number("day")
	var goods: Array = Rules.section("shop").keys()
	for i in 3:
		var id: String = goods.pop_at(luck.randi_range(0, goods.size() - 1))
		var price := Campaign.cost(float(Rules.section("shop")[id]["price"]) * (1.0 - float(Rules.section("world")["trade_cut"])))
		var full := Campaign.number(id) >= Campaign.max_of(id)
		_details.add_child(Ui.label(Campaign.carried(id, Rules.section("shop")[id]["name"]), 19))
		_details.add_child(Ui.deal(price, Campaign.number("money"), Lang.t("Osta"), func() -> void:
			if Campaign.number(id) < Campaign.max_of(id) and Campaign.pay(price):
				Campaign.state[id] = Campaign.number(id) + 1
			_trade(band), Lang.t("Täynnä") if full else "", 17))
	_details.add_child(Ui.button(Lang.t("Jatka matkaa"), _go_on))


func _ruin_here() -> String:
	for id: String in World.RUINS:
		if not id in Campaign.state.get_or_add("searched", []) and _spot.distance_to(Vector2(World.RUINS[id])) < 1.2:
			return id
	return ""


## Hylätystä paikasta löytyy tarvikkeita kerran.
func _search(id: String) -> void:
	Campaign.state["searched"].append(id)
	var found := Campaign.search_ruin()
	_panel(PLACES[id], Lang.f("Löysit: %s", found) if found != "" else "Et löytänyt mitään.")
	_details.add_child(Ui.button(Lang.t("Jatka matkaa"), _go_on))


static func time_of_day(hour: int) -> String:
	var out := Lang.t("yö")
	for h: int in HOURS:
		if hour >= h:
			out = HOURS[h]
	return out



## Tehtävän tiedot kartan reunaan tai tehtäväkirjaan.
static func describe(box: Control, m: Dictionary) -> void:
	var foe: Dictionary = Campaign.rival(m["boss"]) if m["objective"] == "nemesis" else {}
	box.add_child(Ui.label(m["place"], 28))
	if m.get("series", "") != "":
		var boss: Dictionary = Rules.section("bosses")[m["series"]]
		box.add_child(Ui.label(boss["name"] if m["objective"] == "boss" else Lang.f("%s: tehtävä %d / %d", [boss["name"], int(Campaign.state["story"][m["series"]]["done"]) + 1, Campaign.story_length()]), 19, Color("ff9a70"), 330))
	elif m.has("rival"):
		box.add_child(Ui.label(Lang.f("Pääpomo %s: tehtävä %d / %d", [m["rival"], Campaign.branch_done() + 1, Campaign.branch_length() - 1]), 19, Color("ff9a70"), 330))
	elif not foe.is_empty():
		box.add_child(Ui.label(Lang.f("Hän on %s. Uhrit: %s", [Campaign.rank(foe), Campaign.shorten(foe["victims"], 2)]), 19, Color("ff9a70"), 330))
		box.add_child(Ui.label(Lang.f("Kantaa: %s%s", [Campaign.names_of([foe["gun"]] + ([foe["melee"]] if foe.get("melee", "") != "" else [])), Lang.f(". Karannut %d", int(foe["escapes"])) if int(foe["escapes"]) > 0 else ""]), 19, Ui.PAPER, 330))
		var stored := Campaign.stored_guns(foe)
		if not stored.is_empty():
			box.add_child(Ui.label(Lang.f("Varastossa: %s", Campaign.names_of(stored, 3)), 19, Ui.PAPER, 330))
	else:
		box.add_child(Ui.label(Lang.t("Sivutehtävä"), 19, Ui.FADED.lightened(0.2)))
	box.add_child(Ui.label(Lang.f("%s, %s", [Maps.NAMES[m["kind"]], Biomes.of(m["biome"])["name"].to_lower()]), 20, Ui.FADED.lightened(0.3)))
	box.add_child(Ui.label(Campaign.goal_text(m), 22, Ui.PAPER, 330))
	if Campaign.parts_of_mission(m) > 1:
		box.add_child(Ui.label(Lang.f("%d osaa: %s", [Campaign.parts_of_mission(m), "ensin kanjonin silta" if m["way"] == "canyon" else "ensin luolan suu ja luola"]), 19, Ui.GOLD, 330))
	box.add_child(Ui.Skulls.new(int(m["difficulty"]), 4.0, Campaign.elite_of(m)))
	if Campaign.elite_of(m):
		box.add_child(Ui.label(Lang.t("Eliittikenttä"), 19, Color("ff6a5a")))
	box.add_child(Ui.label(Campaign.enemy_text(m), 20, Color("ff9a70")))
	box.add_child(Ui.label(Lang.f("Kokemus: %d XP", Campaign.mission_xp(int(m["difficulty"]))), 20))
	box.add_child(Ui.label(Lang.f("Palkkio: %d $", Campaign.reward_of(m)), 22, Ui.GOLD))
	var sky := Campaign.weather_of(m)
	if sky != "":
		box.add_child(Ui.label(Lang.f("%s: %s", [Rules.section("weather")[sky]["name"], Rules.section("weather")[sky]["text"]]), 19, Color("9fc8e8"), 330))
	var dare := Campaign.challenge_of(m)
	if dare != "":
		box.add_child(Ui.label(Lang.f("Haaste, +50 %% rahaa: %s", Rules.section("challenges")[dare]["text"].to_lower()), 19, Ui.GOLD, 330))
	if Campaign.needs_tnt(m):
		box.add_child(Ui.label(Lang.t("Vaatii dynamiittia") + ("" if Campaign.number("tnt") > 0 else Lang.t(". Sinulla ei ole sitä")), 20, Ui.PAPER if Campaign.number("tnt") > 0 else Color("ff6a5a"), 330))


func select(i: int) -> void:
	if _met:
		return
	_preview = []
	_selected = i
	for child in _details.get_children():
		child.queue_free()
	var head := Ui.label(Lang.t("Kartta"), 32, Ui.GOLD)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details.add_child(Ui.row([head] + ([] if World.is_away() else [Ui.Cross.new(func() -> void: closed.emit())])))
	if i < 0:
		_details.add_child(Ui.label(Lang.t("Klikkaa paikkaa kartalla, niin ratsastat sinne. Oikea nappi pysäyttää."), 18, Ui.FADED.lightened(0.3), 330))
		if Campaign.taken().is_empty():
			_details.add_child(Ui.label(Lang.t("Sinulla ei ole tehtävää. Tehtävät ovat kaupungin ilmoitustaululla."), 20, Ui.PAPER, 330))
			if not World.is_away():
				_details.add_child(Ui.button(Lang.t("Ilmoitustaululle"), func() -> void: to_board.emit(), true, 22))
		if World.is_away():
			_details.add_child(Ui.button(Lang.t("Ratsasta kaupunkiin"), go_home, true, 22))
		for cargo: Dictionary in Campaign.state.get("cargo", []):
			_details.add_child(Ui.label(Lang.f("Vie kaupunkiin: %s, %d $", [Lang.t(Campaign.CARRY[cargo["what"]]), int(cargo["money"])]), 20, Ui.GOLD, 330))
		for id: String in Campaign.state["story"]:
			var step: Dictionary = Campaign.state["story"][id]
			_details.add_child(Ui.label(Lang.f("%s: %s", [Rules.section("bosses")[id]["name"], "kuollut" if step["won"] else (Lang.t("leiri löytyi") if int(step["done"]) >= Campaign.story_length() else "%d / %d" % [int(step["done"]), Campaign.story_length()])]),
					19, Ui.FADED.lightened(0.2) if step["won"] else Ui.PAPER))
		var chief := Campaign.major()
		if not chief.is_empty():
			_details.add_child(Ui.label(Lang.f("%s (pääpomo): %s", [chief["name"], Lang.t("leiri löytyi") if Campaign.branch_done() == Campaign.branch_length() - 1 else "%d / %d" % [Campaign.branch_done(), Campaign.branch_length() - 1]]), 19, Color("ff9a70"), 330))
		if Campaign.beaten() == Campaign.state["story"].size():
			_details.add_child(Ui.label(Lang.t("Kaikki viisi gangsteria ovat kuolleet. Hahmo voi jäädä eläkkeelle hautausmaan kuistille, tai voit jatkaa sivutehtäviä."), 18, Ui.PAPER, 330))
			_details.add_child(Ui.button(Lang.t("Jää eläkkeelle"), func() -> void: retired.emit()))
	else:
		var m: Dictionary = _missions[i]
		describe(_details, m)
		var way := World.route(Vector2i(_spot.round()), World.cell_of(m))
		_preview = way
		var long := World.hours(Vector2i(_spot.round()), way)
		var then := fmod(World.clock() + long, 24.0)
		_details.add_child(Ui.label(Lang.f("Matka %d h, perillä klo %d, %s%s", [roundi(long), int(then), time_of_day(int(then)), Lang.f(". Näkyvyys %d ruutua", int(Rules.section("alert")["night_sight"])) if Campaign.is_night(then) else ""]), 19, Ui.PAPER, 330))
		if not World.is_away() and not Pals.weak().is_empty():
			_details.add_child(Ui.label(Lang.t("Toveri on haavoittunut"), 19, Color("ff9a70")))
		_details.add_child(Ui.button(Lang.t("Matkusta"), ride.bind(m), true, 24))
