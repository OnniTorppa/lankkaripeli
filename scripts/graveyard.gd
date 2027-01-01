extends Node3D
## Hautausmaa: jokaisella kuolleella hahmolla on kivi. Nimi näkyy hiirellä, ja klikkaus avaa hahmon tarinan ja perkit.

const Lang := preload("res://scripts/lang.gd")
const Rules := preload("res://scripts/rules.gd")
const Grid := preload("res://scripts/grid.gd")
const Maps := preload("res://scripts/maps.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Pause := preload("res://scripts/pause.gd")
const Town := preload("res://scripts/town.gd")
const PerkTree := preload("res://scripts/perk_tree.gd")
const Ui := preload("res://scripts/ui.gd")
const Unit := preload("res://scripts/unit.gd")
const VoxelProps := preload("res://scripts/voxel_props.gd")
const Battle := preload("res://scripts/battle.gd")
const Scenario := preload("res://scripts/scenario.gd")

const PER_PAGE := 18
const PORCH := 5            # näin monta eläkeläistä mahtuu kuistille
const COLUMNS: Array[float] = [6.5, 9.5, 12.5, 18.5, 21.5, 24.5]
const CAUSES := {"fall": "putoaminen", "debris": "romahdus", "herd": "karjalauma", "cart": "kaivosvaunu"}
## Hautakirjoitus kuolintavan mukaan. "" = muu syy.
const EPITAPHS := {
	"fall": ["Etsi lyhintä tietä alas", "Katto loppui kesken", "Unohti tikkaat"],
	"debris": ["Seisoi siellä, missä talo ei enää seissyt", "Koko talo tuli hautajaisiin"],
	"herd": ["Karja ei väistänyt", "Seisoi väärällä puolella aitaa"],
	"cart": ["Jäi vaunun alle kiskoilla", "Kuuli kiskojen laulun liian myöhään"],
	"tnt": ["Luuli sytytyslankaa pidemmäksi", "Laski kolmeen, lanka kahteen"],
	"keg": ["Nojasi väärään tynnyriin", "Haistoi ruudin liian läheltä"],
	"revolver": ["Veti toisena", "Puhui, vaikka piti ampua"],
	"pistol": ["Hävisi tarkemmalle", "Laski luodit väärin"],
	"shotgun": ["Seisoi liian lähellä oikeaa miestä", "Molemmat piiput, yksi virhe"],
	"sawnoff": ["Oven takana oli joku", "Lyhyt piippu, lyhyt tarina"],
	"rifle": ["Ei kuullut laukausta", "Kurkisti kerran liikaa"],
	"elephant": ["Luultiin norsuksi", "Hautaan mahtui, mitä löytyi"],
	"bow": ["Ei kuullut mitään", "Osui nuolen eteen"],
	"knife": ["Toi pyssyn puukkotappeluun ja hävisi", "Päästi liian lähelle"],
	"melee": ["Jäi käsirysyssä toiseksi", "Kysyi, onko tuo terävä"],
	"": ["Kuoli saappaat jalassa", "Aavikko otti omansa", "Oli matkalla kotiin"],
}

static var _scene := Scenario.fresh()

var _graves: Array = Campaign.graves()
var _dead: Array[int] = []        # hautojen numerot, vanhin ensin
var _retired: Array[int] = []     # eläkeläisten numerot
var _page := 0
var _root := Control.new()
var _camera := Camera3D.new()
var _stones: Array[Node3D] = []
var _spots: Array = []      # {number, node, box}: haudat ja kuistin eläkeläiset
var _sitting: Array = []    # kuistin osuus samoista
var _hovered := {}
var _name := Ui.label("", 26)
var _title := Ui.label("", 34, Ui.GOLD)
var _count := Ui.label("", 20)
var _glow := StandardMaterial3D.new()
var _mouse := Vector2(-1, -1)
var _panel: Control
var _bar: Control


func _ready() -> void:
	var map := Maps.graveyard()
	var grid := Grid.new()
	Maps.fill(map, grid)
	Town._build(self, map, grid, 18.6)
	for i in _graves.size():
		(_retired if _graves[i].get("retired", false) else _dead).append(i)
	for i in mini(PORCH, _retired.size()):
		var person := _figure(_graves[_retired[-1 - i]])
		person.position = Unit.cell_to_world(Vector3i(12 + i + int(i > 1), 6, 0))
		add_child(person)
		_sitting.append({"number": _retired[-1 - i], "node": person, "box": AABB(person.position + Vector3(-0.45, 0, -0.45), Vector3(0.9, 1.9, 0.9))})
	# Farmin talon rakentaneille on hienompi kuisti.
	if _retired.any(func(i: int) -> bool: return "house" in _graves[i].get("farm", [])):
		for spot: Array in [["rocker", 11.2, 7.9], ["rocker", 18.0, 7.9], ["flowers", 9.4, 7.6], ["flowers", 13.0, 7.9], ["flowers", 16.4, 7.9], ["flowers", 19.6, 7.6]]:
			var extra := Voxels.build(VoxelProps.thing(spot[0]))
			extra.position = Vector3(spot[1], 0.05, spot[2])
			extra.rotation.y = PI if spot[0] == "rocker" else 0.0
			add_child(extra)
	_camera.position = Vector3(15.5, 11.5, 27)
	_camera.rotation.x = deg_to_rad(-36)
	_camera.fov = 45
	add_child(_camera)
	var layer := CanvasLayer.new()
	add_child(layer)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_root)
	_title.position = Vector2(24, 18)
	_root.add_child(_title)
	_count.position = Vector2(24, 66)
	_root.add_child(_count)
	_name.add_theme_constant_override("outline_size", 9)
	_name.hide()
	_root.add_child(_name)
	_glow.albedo_color = Color(1.0, 0.95, 0.8, 0.16)
	_glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_glow.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_translate()


## Tekstit valitulla kielellä.
func _translate() -> void:
	_title.text = Lang.t("Hautausmaa")
	_count.text = Lang.t("Kukaan ei ole vielä kuollut.") if _dead.is_empty() else Lang.f("Haudattuja pyssymiehiä %d", _dead.size())
	show_page(_page)


func _process(_delta: float) -> void:
	if not is_inside_tree():
		return
	_point_at({} if _panel != null or get_viewport().gui_get_hovered_control() != null else _spot_at(_mouse))


## Hauta tai eläkeläinen ruudun kohdassa, {} = ei mitään.
func _spot_at(at: Vector2) -> Dictionary:
	var from := _camera.project_ray_origin(at)
	var along := _camera.project_ray_normal(at)
	var best := {}
	var nearest := INF
	for spot: Dictionary in _spots:
		var hit: Variant = (spot["box"] as AABB).intersects_ray(from, along)
		if hit != null and from.distance_to(hit) < nearest:
			nearest = from.distance_to(hit)
			best = spot
	return best


## Nimi näkyviin ja kivi vaaleammaksi.
func _point_at(spot: Dictionary) -> void:
	if spot.get("node") == _hovered.get("node"):
		return
	_light(_hovered, null)
	_hovered = spot
	_light(_hovered, _glow)
	_name.visible = not spot.is_empty()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW if spot.is_empty() else Input.CURSOR_POINTING_HAND)
	if spot.is_empty():
		return
	_name.text = name_at(spot["number"], _graves[spot["number"]])
	_name.reset_size()
	var box: AABB = spot["box"]
	var at := _camera.unproject_position(Vector3(spot["node"].position.x, box.end.y, spot["node"].position.z))
	_name.position = (at - Vector2(_name.size.x / 2.0, _name.size.y)).clamp(Vector2(8, 8), _root.size - _name.size - Vector2(8, 8))


func _light(spot: Dictionary, with: Material) -> void:
	if spot.is_empty() or not is_instance_valid(spot["node"]):
		return
	for part: Node in [spot["node"]] + spot["node"].find_children("*", "MeshInstance3D", true, false):
		if part is MeshInstance3D:
			part.material_overlay = with


func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse = event.position


func _unhandled_input(event: InputEvent) -> void:
	if Pause.asked(event):
		get_viewport().set_input_as_handled()
		if _panel != null:
			close()
		else:
			add_child(Pause.new(null, _translate, "Päävalikko", func() -> void: get_tree().change_scene_to_file("res://main.tscn")))
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and _panel == null:
		var spot := _spot_at(event.position)
		if not spot.is_empty():
			open_grave(spot["number"])


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


static func name_at(number: int, grave: Dictionary) -> String:
	var words := Campaign.name_of(grave)
	return words if words != "" else Lang.f("Pyssymies %d", (number + 1))


## Sama hauta saa aina saman tekstin.
static func epitaph(number: int, grave: Dictionary) -> String:
	var cause: String = grave.get("cause", "")
	if not EPITAPHS.has(cause):
		cause = "melee" if Rules.section("weapons").get(cause, {}).get("class", "") == "melee" else ""
	return EPITAPHS[cause][number % EPITAPHS[cause].size()]


## Uusin hauta on ensimmäisenä.
func show_page(page: int) -> void:
	_page = page
	_point_at({})
	for stone in _stones:
		stone.queue_free()
	_stones.clear()
	_spots = _sitting.duplicate()
	for i in mini(PER_PAGE, _dead.size() - page * PER_PAGE):
		var number := _dead[_dead.size() - 1 - page * PER_PAGE - i]
		var grave: Dictionary = _graves[number]
		var stone := Voxels.build(Voxels.gravestone(int(grave.get("level", 1))))
		stone.position = Vector3(COLUMNS[i % 6], 0.0, 9.0 + 4.0 * (i / 6))
		add_child(stone)
		if int(grave.get("helped", 0)) >= int(Rules.section("deeds")["flowers"]):
			for side: float in [-0.55, 0.55]:
				var flowers := Voxels.build(VoxelProps.thing("flowers"))
				flowers.position = Vector3(side, 0.0, 0.45)
				stone.add_child(flowers)
		_stones.append(stone)
		_spots.append({"number": number, "node": stone, "box": AABB(stone.position + Vector3(-0.55, 0, -0.45), Vector3(1.1, 1.7, 1.9))})
	if _bar != null:
		_bar.queue_free()
	var buttons: Array = [Ui.button(Lang.t("Takaisin"), _leave)]
	if page > 0:
		buttons.append(Ui.button(Lang.t("Uudemmat haudat"), show_page.bind(page - 1)))
	if (page + 1) * PER_PAGE < _dead.size():
		buttons.append(Ui.button(Lang.t("Vanhemmat haudat"), show_page.bind(page + 1)))
	if _retired.size() > PORCH:
		buttons.append(Ui.button(Lang.f("Eläkkeellä (%d)", _retired.size()), open_porch))
	_bar = Ui.row(buttons)
	_root.add_child(_bar)
	_bar.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	_bar.grow_vertical = Control.GROW_DIRECTION_BEGIN


func _figure(grave: Dictionary) -> Unit:
	var unit := Unit.new()
	unit.setup("player", Vector3i.ZERO, Voxels.person(Battle.player_look(grave.get("person", {}))), Color.WHITE)
	unit.hide_marker()
	return unit


## Seikkailun voittaneet istuvat kuistilla.
func open_porch(page := 0) -> void:
	var box := _begin(Lang.t("Eläkkeellä"), 820)
	for i in mini(6, _retired.size() - page * 6):
		var number := _retired[_retired.size() - 1 - page * 6 - i]
		var grave: Dictionary = _graves[number]
		box.add_child(Ui.offer(name_at(number, grave), Lang.f("Taso %d, %d tappoa, %d päivää", [int(grave.get("level", 1)), int(grave.get("kills", 0)), int(grave.get("day", 1))]), Ui.button(Lang.t("Avaa"), open_grave.bind(number))))
	if (page + 1) * 6 < _retired.size():
		box.add_child(Ui.button(Lang.t("Vanhemmat"), open_porch.bind(page + 1)))


## Muistelu: hahmo pelaa oman seikkailun. Mitään ei tallennu.
func remember(number: int) -> void:
	var box := _begin(Lang.f("%s muistelee", name_at(number, _graves[number])), 860)
	Scenario.rows(box, _scene, remember.bind(number))
	box.add_child(Ui.label(Lang.t("Täydet HP:t, ei vammoja, tavarat kuten lopussa. Mitään ei tallennu hahmolle."), 17, Ui.FADED.lightened(0.25), 780))
	box.add_child(Ui.row([Ui.button(Lang.t("Aloita"), start_memory.bind(number)), Ui.button(Lang.t("Takaisin"), open_grave.bind(number))]))


func start_memory(number: int) -> void:
	Battle.mission = {}
	Battle.practice = Campaign.memory_of(_graves[number]).merged(Scenario.options(_scene))
	Battle.map_seed = 0
	Battle.map_kind = _scene["kind"]
	get_tree().change_scene_to_file("res://battle.tscn")


func _leave() -> void:
	Town.next = {"door": "graveyard"}
	get_tree().change_scene_to_file("res://town.tscn" if Campaign.active else "res://main.tscn")


func close() -> void:
	if _panel != null:
		_panel.queue_free()
		_panel = null


func _begin(title: String, width: float) -> VBoxContainer:
	close()
	var made := Ui.panel(_root, title, width, close)
	_panel = made[0]
	return made[1]


static func cause_name(id: String) -> String:
	return CAUSES.get(id, Rules.section("weapons").get(id, {"name": id})["name"].to_lower())


## Ase, jolla on eniten tappoja.
static func favourite(grave: Dictionary) -> String:
	var by: Dictionary = grave.get("tally", {}).get("by", {})
	var best := ""
	for id: String in by:
		if best == "" or by[id] > by[best]:
			best = id
	return Lang.t("ei ehtinyt valita") if best == "" else Lang.f("%s, %d tappoa", [cause_name(best), int(by[best])])


static func story(grave: Dictionary) -> String:
	var tally: Dictionary = grave.get("tally", {})
	var n := func(key: String) -> int: return int(tally.get(key, 0))
	var shots: int = n.call("shots")
	var lines: Array[String] = [
		Lang.t("Kosti farminsa ja jäi eläkkeelle") if grave.get("retired", false) else Lang.f("Kuolinsyy: %s", (grave["killer"] if grave.get("killer", "") != "" else Lang.t("ei tiedossa"))),
		Lang.f("Selvisi %d päivää, tapot %d, voitetut tehtävät %d", [int(grave.get("day", 1)), int(grave.get("kills", 0)), int(grave.get("wins", 0))]),
		Lang.f("Ansaitsi %d $, taskussa %d $", [int(grave.get("earned", 0)), int(grave.get("money", 0))]),
		Lang.f("Lempiase: %s", favourite(grave)),
		Lang.f("Osumatarkkuus: %s", (Lang.t("ei yhtään yritystä") if shots == 0 else Lang.f("%d %% (%d / %d), päähän %d", [roundi(100.0 * n.call("hits") / shots), n.call("hits"), shots, n.call("heads")]))),
		Lang.f("Kovin osuma %d vauriota, pisin osuma %d ruutua", [n.call("hardest"), n.call("longest")]),
		Lang.f("Vammoja %d, paossa kadonneita puukkoja %d, osui omaan dynamiittiin %d kertaa", [n.call("injuries"), n.call("knives_lost"), n.call("own_tnt")]),
	]
	return Lang.join("\n", lines)


func open_grave(number: int) -> void:
	var grave: Dictionary = _graves[number]
	var box := _begin(Lang.f("%s, taso %d", [name_at(number, grave), int(grave.get("level", 1))]), 820)
	box.add_child(Ui.label(Lang.f("\"%s\"", (Lang.t("Ripusti pyssyt naulaan") if grave.get("retired", false) else epitaph(number, grave))), 23, Ui.PAPER, 760))
	box.add_child(Ui.label(Lang.f("%s %s%s", [Lang.t("Eläkkeellä") if grave.get("retired", false) else Lang.t("Haudattu"), grave.get("date", ""), Lang.t(", yksi elämä") if grave.get("ironman", false) else ""]), 17, Ui.FADED.lightened(0.25)))
	box.add_child(Ui.label(story(grave), 20, Ui.PAPER, 760))
	var arms: Array = grave.get("arms", {}).values().filter(func(id: String) -> bool: return id != "" and Rules.section("weapons").has(Rules.base(id)))
	box.add_child(Ui.label(Lang.f("Aseet: %s, puukkoja %d%s", [Lang.join(", ", arms.map(func(id: String) -> String: return Rules.weapon(id)["name"].to_lower())), grave.get("knives", []).size(), Lang.t(" varastossa") if grave.get("arms", {}).get("melee", "") != "" else ""]), 19, Ui.PAPER, 760))
	var gear := Town.perk_names(grave.get("gear", []), "gear")
	box.add_child(Ui.label(Lang.f("Varusteet: %s", (Lang.join(", ", gear) if not gear.is_empty() else Lang.t("ei ollut"))), 19, Ui.PAPER, 760))
	box.add_child(Ui.button(Lang.t("Muistele"), remember.bind(number)))
	box.add_child(Ui.row([Ui.button(Lang.t("Selviytymisen perkit"), open_perks.bind(number, "survival")), Ui.button(Lang.t("Valmistuksen perkit"), open_perks.bind(number, "craft")), Ui.button(Lang.t("Sosiaaliset perkit"), open_perks.bind(number, "social")), Ui.button(Lang.t("Tappopuun perkit"), open_perks.bind(number, "kill"))]))


func open_perks(number: int, tree: String, picked := "") -> void:
	var perks: Array = _graves[number].get("perks", [])
	var box := _begin(Lang.f("%s: %s", [name_at(number, _graves[number]), Town.TREES[tree]]), 1240)
	var view := PerkTree.new(tree, picked, perks)
	view.picked.connect(func(id: String) -> void: open_perks(number, tree, id))
	box.add_child(view)
	var text := Ui.label("" if picked == "" else Lang.f("%s: %s", [Rules.section("perks")[picked]["name"], Rules.section("perks")[picked]["text"]]), 17, Ui.PAPER, 1160)
	text.custom_minimum_size.y = 50
	box.add_child(text)
	box.add_child(Ui.button(Lang.t("Takaisin"), open_grave.bind(number)))
