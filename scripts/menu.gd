extends Node3D
## Päävalikko: kaupunki taustalla, uusi seikkailu, jatkaminen ja harjoitus.

const Lang := preload("res://scripts/lang.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Battle := preload("res://scripts/battle.gd")
const Ui := preload("res://scripts/ui.gd")
const Town := preload("res://scripts/town.gd")
const Rules := preload("res://scripts/rules.gd")
const Maps := preload("res://scripts/maps.gd")
const Pals := preload("res://scripts/pals.gd")
const Scenario := preload("res://scripts/scenario.gd")
const PerkTree := preload("res://scripts/perk_tree.gd")
const Options := preload("res://scripts/options.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Daily := preload("res://scripts/daily.gd")
const Creator := preload("res://scripts/creator.gd")
const License := preload("res://scripts/license.gd")

static var _choice := {"one": "revolver", "one2": "revolver", "two": "shotgun", "melee": "", "tier": 0, "perks": [], "who": "aloittelija", "supplies": false, "pals": 0, "scene": Scenario.fresh(), "setting": "normal"}

var _root := Control.new()
var _panel: Control
var _setting := "normal"
var _net_open := false
static var _address := ""
var _spin: Node3D
var _sounds := Sounds.new()


func _ready() -> void:
	get_node("/root/Net").at_menu()
	Campaign.active = false
	Town.next = {}
	Battle.mission = {}
	Battle.map_kind = ""
	Battle.map_seed = 0
	add_child(_sounds)
	_sounds.loop("music")
	_spin = Town.add_town_view(self, 18.3)
	var layer := CanvasLayer.new()
	add_child(layer)
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(_root)
	show_main()


func _process(delta: float) -> void:
	_spin.rotation.y += delta * 0.04


func _open(title: String, width: float, shut := show_main) -> VBoxContainer:
	if _panel != null:
		_panel.queue_free()
	var made := Ui.panel(_root, title, width, shut)
	_panel = made[0]
	return made[1]


func show_main() -> void:
	var box := _open("One Last Bounty", 520, Callable())
	if Campaign.has_save():
		box.add_child(Ui.button(Lang.t("Jatka seikkailua"), resume))
	box.add_child(Ui.button(Lang.t("Uusi seikkailu"), choose_mode))
	box.add_child(Ui.button(Lang.t("Päivän haaste"), choose_daily))
	box.add_child(Ui.button(Lang.t("Harjoitus"), choose_practice))
	box.add_child(Ui.button(Lang.t("Verkkopeli"), choose_net))
	box.add_child(Ui.button(Lang.t("Hautausmaa"), func() -> void: get_tree().change_scene_to_file("res://graveyard.tscn")))
	var rows := Options.buttons(_sounds, show_main)
	box.add_child(Ui.row(rows.slice(0, 2)))
	for one: Button in rows.slice(2):
		box.add_child(one)
	box.add_child(Ui.button(Lang.t("Lopeta"), func() -> void: get_tree().quit()))
	box.add_child(Ui.label(Lang.t("Näitkö jotain outoa? F8 tallentaa vikaraportin."), 16, Ui.FADED))


## Sama hahmo, aseet, kenttä ja viholliset kaikille samana päivänä. Ei vaikuta omaan seikkailuun.
func choose_daily() -> void:
	var date := Daily.today()
	var plan := Daily.setup(date)
	var day := date.split("-")
	var box := _open(Lang.f("Päivän haaste %d.%d.", [int(day[2]), int(day[1])]), 760)
	box.add_child(Ui.label(Lang.t("Kaikilla on tänään sama hahmo, aseet, kenttä ja viholliset. Oma seikkailusi ei muutu."), 18, Ui.PAPER, 700))
	box.add_child(Ui.label(Lang.f("%s\n%s, %s, %d pääkalloa\n%s", [Campaign.name_of(plan), Maps.NAMES[plan["kind"]], Maps.Biomes.of(plan["biome"])["name"].to_lower(), plan["difficulty"], Rules.section("objectives")[plan["objective"]]["text"]]), 20, Ui.GOLD, 700))
	box.add_child(Ui.label(Lang.t("Aseet: ") + Lang.join(", ", (plan["weapons"] + [plan["melee"] if plan["melee"] != "" else "knife"]).map(func(id: String) -> String: return Rules.weapon(id)["name"])), 18, Ui.PAPER, 700))
	var names: Array[String] = []
	for id: String in plan["perks"]:
		var title: String = Rules.section("perks")[id]["name"]
		if not title in names:
			names.append(title)
	box.add_child(Ui.label(Lang.t("Perkit: ") + Lang.join(", ", names), 18, Ui.PAPER, 700))
	box.add_child(Ui.button(Lang.t("Aloita"), play_daily.bind(date)))


func play_daily(date: String) -> void:
	Battle.mission = {}
	Battle.practice = Daily.setup(date)
	Battle.map_kind = Battle.practice["kind"]
	Battle.map_seed = Battle.practice["seed"]
	get_tree().change_scene_to_file("res://battle.tscn")


func choose_mode() -> void:
	var box := _open(Lang.t("Uusi seikkailu"), 800)
	if Campaign.has_save():
		box.add_child(Ui.label(Lang.t("Uusi seikkailu korvaa nykyisen tallennuksen."), 18, Color("ff9a70"), 720))
	var settings: Dictionary = Rules.section("settings")
	var names: Array = settings.keys()
	box.add_child(Ui.offer(Lang.f("Vaikeus: %s", settings[_setting]["name"]), settings[_setting]["text"], Ui.button(Lang.t("Vaihda"), func() -> void:
		_setting = names[(names.find(_setting) + 1) % names.size()]
		choose_mode())))
	box.add_child(Ui.label("Mitä tapahtuu, kun kuolet?", 24, Ui.GOLD))
	box.add_child(_way("Vapaa tallennus", "Voit ladata tallennuksen ja yrittää uudelleen.", "Pelaa vapaasti", false))
	box.add_child(_way("Yksi elämä", "Hahmo kuolee lopullisesti, ja tallennus poistetaan. Kesken jätetty taistelu on pako.", "Pelaa yhdellä elämällä", true))


## Tallennustapa omassa kehyksessään: vapaa vihreä ja muistikirja, yksi elämä punainen ja hautakivi (kohta 157).
func _way(title: String, text: String, start: String, ironman: bool) -> PanelContainer:
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.add_child(Ui.label(title, 23))
	words.add_child(Ui.label(text, 16, Ui.FADED.lightened(0.25), 330))
	var button := Ui.button(start, name_hero.bind(ironman))
	button.custom_minimum_size.x = 250
	button.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Ui.box(Color("3a1a14") if ironman else Color("22301a"), Color("c8402f") if ironman else Color("6fa044"), 3, 14))
	frame.add_child(Ui.row([Ui.Pixels.new("stone" if ironman else "book"), words, button], 18))
	return frame


## Lupa ja ulkonäkö ennen prologia. Kesken jäänyt hahmo on valmiina. Vanha tallennus säilyy, kunnes seikkailu alkaa.
func name_hero(ironman: bool) -> void:
	license(choose_count.bind(ironman), Campaign.draft)


## Verkkopeli: isännöi tai liity. Näkymä päivittyy, kun yhteyden tila muuttuu.
func choose_net() -> void:
	var net := get_node("/root/Net")
	if not net.changed.is_connected(_net_changed):
		net.changed.connect(_net_changed)
	var box := _open(Lang.t("Verkkopeli"), 680, func() -> void:
		_net_open = false
		show_main())
	_net_open = true
	if net.role == net.Role.HOST:
		box.add_child(Ui.label(Lang.f("Osoite kotiverkossa: %s", net.home_address()), 22))
		if net.public_address != "":
			box.add_child(Ui.label(Lang.f("Osoite netissä: %s", net.public_address), 22))
		box.add_child(Ui.label(Lang.f("Liittymiskoodi: %s", net.code), 28, Ui.GOLD))
		box.add_child(Ui.label(net.status, 20))
		if net.public_address == "":
			box.add_child(Ui.offer(Lang.t("Pelaa netin yli"), Lang.t("Avaa reitittimestä portin pelin ajaksi."), Ui.button(Lang.t("Avaa"), net.open_router)))
		if Campaign.has_save():
			box.add_child(Ui.button(Lang.t("Jatka seikkailua"), resume))
		box.add_child(Ui.button(Lang.t("Uusi seikkailu"), choose_mode))
		box.add_child(Ui.label(Lang.t("Valitse uudessa seikkailussa Kaksi pelaajaa. Kaveri ohjaa toista hahmoa."), 16, Ui.FADED, 620))
		box.add_child(Ui.button(Lang.t("Lopeta isännöinti"), func() -> void:
			net.stop()
			net.status = ""
			choose_net()))
		return
	box.add_child(Ui.offer(Lang.t("Isännöi"), Lang.t("Seikkailu tallentuu sinun koneellesi."), Ui.button(Lang.t("Isännöi"), net.host)))
	var fields := []
	for hint: String in [Lang.t("Isännän osoite"), Lang.t("Liittymiskoodi")]:
		var edit := LineEdit.new()
		edit.placeholder_text = hint
		edit.max_length = 60
		edit.custom_minimum_size.y = 44
		edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		edit.add_theme_font_size_override("font_size", 20)
		fields.append(edit)
	fields[0].text = _address
	box.add_child(Ui.row(fields))
	box.add_child(Ui.button(Lang.t("Liity"), func() -> void:
		_address = fields[0].text
		net.join(_address, fields[1].text)))
	if net.status != "":
		box.add_child(Ui.label(net.status, 20, Ui.GOLD, 620))
	box.add_child(Ui.button(Lang.t("Takaisin"), func() -> void:
		_net_open = false
		if net.role == net.Role.GUEST:
			net.stop()
		show_main()))


func _net_changed() -> void:
	if _net_open and is_inside_tree():
		choose_net.call_deferred()


## Kohta 187: yksi pelaaja voi ohjata kahta hahmoa.
func choose_count(person: Dictionary, ironman: bool) -> void:
	person.erase("second")
	person.erase("coop")
	var box := _open(Lang.t("Montako hahmoa?"), 640, Callable())
	box.add_child(Ui.offer(Lang.t("Yksi hahmo"), Lang.t("Seikkailet yksin tai palkattujen tovereiden kanssa."), Ui.button(Lang.t("Valitse"), choose_prologue.bind(person, ironman))))
	box.add_child(Ui.offer(Lang.t("Kaksi hahmoa"), Lang.t("Ohjaat molempia. Raha, varasto ja farmi ovat yhteisiä, ja vihollisia on puolet enemmän."), Ui.button(Lang.t("Valitse"), license.bind(_second.bind(person, ironman, false)))))
	box.add_child(Ui.offer(Lang.t("Kaksi pelaajaa"), Lang.t("Kumpikin ohjaa omaa hahmoaan samalla koneella tai verkkopelissä. Pelaatte vuorotellen ennen vihollisten vuoroa."), Ui.button(Lang.t("Valitse"), license.bind(_second.bind(person, ironman, true)))))
	box.add_child(Ui.button(Lang.t("Takaisin"), create.bind(person, choose_count.bind(ironman))))


func _second(other: Dictionary, person: Dictionary, ironman: bool, coop: bool) -> void:
	person["second"] = other
	person["coop"] = coop
	choose_prologue(person, ironman)


## Ensimmäinen hahmo pelaa aina prologin. Seuraavat voivat ohittaa sen.
func choose_prologue(person: Dictionary, ironman: bool) -> void:
	Campaign.draft = person
	if not Campaign.prologue_seen():
		play_prologue(person, ironman)
		return
	var box := _open(Lang.t("Prologi"), 640, Callable())
	box.add_child(Ui.offer(Lang.t("Farmin palo"), Lang.t("Opettaa liikkeen, suojan, ampumisen ja dynamiitin noin viidessä minuutissa."), Ui.button(Lang.t("Pelaa"), play_prologue.bind(person, ironman))))
	box.add_child(Ui.offer(Lang.t("Ohita prologi"), Lang.t("Suoraan kaupunkiin."), Ui.button(Lang.t("Ohita"), begin.bind(person, ironman))))
	box.add_child(Ui.button(Lang.t("Takaisin"), choose_count.bind(person, ironman)))


func play_prologue(person: Dictionary, ironman: bool) -> void:
	Battle.mission = {}
	Battle.practice = {"objective": "prologue", "kind": "farm", "weapons": ["revolver"], "melee": "", "perks": [], "knives": 0, "tnt": 0, "bandages": 1, "healed": 0,
			"hour": 22.0, "plain": true, "ironman": ironman, "setting": _setting, "person": person}
	Battle.map_kind = "farm"
	Battle.map_seed = 1
	get_tree().change_scene_to_file("res://battle.tscn")


## Aseenkantolupa: hahmon nimi ja sukupuoli. Yksi täytetty nimi riittää. Sitten valitaan ulkonäkö.
## done saa henkilön tiedot viimeisenä. known: jo täytetyt tiedot, kun ulkonäöstä palataan takaisin.
func license(done: Callable, known := {}) -> void:
	if _panel != null:
		_panel.queue_free()
	var paper := License.new(known)
	_panel = paper
	paper.signed.connect(create.bind(done))
	paper.cancelled.connect(show_main)
	_root.add_child(paper)


## Ulkonäkö luvan jälkeen. Valmiin hahmon voi hyväksyä heti.
func create(person: Dictionary, done: Callable) -> void:
	if _panel != null:
		_panel.queue_free()
	var creator := Creator.new(person)
	_panel = creator
	creator.done.connect(func(look: Dictionary) -> void:
		person["look"] = look
		done.call(person))
	creator.cancelled.connect(func() -> void:
		person["look"] = creator.look
		license(done, person))
	_root.add_child(creator)


## person tulee ensin, koska bind lisää omat arvonsa loppuun.
func begin(person: Dictionary, ironman: bool) -> void:
	Campaign.start(ironman, person, _setting)
	get_tree().change_scene_to_file("res://town.tscn")


func resume() -> void:
	if not Campaign.resume():
		var box := _open(Lang.t("Tallennus ei avautunut"), 560)
		box.add_child(Ui.label(Lang.t("Tallennustiedosto on rikki. Voit aloittaa uuden seikkailun."), 20, Ui.PAPER, 500))
		box.add_child(Ui.button(Lang.t("Uusi seikkailu"), choose_mode))
		return
	if Campaign.name_of(Campaign.state) == "":
		license(func(person: Dictionary) -> void:
			Campaign.sign_license(person)
			Campaign.save()
			_continue())
		return
	_continue()


func _continue() -> void:
	if Campaign.leaving_counts():
		Campaign.abandon()
	if Campaign.state["mission"].is_empty():
		get_tree().change_scene_to_file("res://town.tscn")
	else:
		# Peli suljettiin kesken tehtävän: se alkaa alusta. Ironmanissa näin käy vain ennen päivitystä jääneelle tehtävälle.
		Campaign.state["counted"] = true
		Campaign.save()
		var net := get_node("/root/Net")
		if net.active():
			net.launch(Campaign.state["mission"])
			return
		Battle.mission = Campaign.state["mission"]
		get_tree().change_scene_to_file("res://battle.tscn")


## Harjoitus: testihahmo, aseet, perkit, tarvikkeet, vaikeus ja kenttä. Mitään ei tallennu.
func choose_practice() -> void:
	var box := _open(Lang.t("Harjoitus"), 860)
	box.add_theme_constant_override("separation", 5)
	var dual: bool = Campaign.effects_of(_choice["perks"]).has("dual")
	var who: String = Rules.section("testers")[_choice["who"]]["name"] if _choice["who"] != "" else Lang.t("Oma")
	box.add_child(Ui.offer(Lang.f("Hahmo: %s", who), Lang.t("Valmis testihahmo. Perkkien muuttaminen tekee siitä oman."), Ui.button(Lang.t("Vaihda"), _next_tester)))
	box.add_child(Ui.offer(Lang.t("Perkit"), Lang.t("Valitse vapaasti ilman pisterajaa."),
			Ui.row([Ui.button(Lang.f("%s (%d)", ["Selviytyminen", _perk_count("survival")]), edit_perks.bind("survival")), Ui.button(Lang.f("%s (%d)", ["Valmistus", _perk_count("craft")]), edit_perks.bind("craft")), Ui.button(Lang.f("%s (%d)", ["Sosiaalinen", _perk_count("social")]), edit_perks.bind("social")), Ui.button(Lang.f("%s (%d)", ["Tappopuu", _perk_count("kill")]), edit_perks.bind("kill"))])))
	for part: Array in [[Lang.t("Yhden käden ase"), "one"], [Lang.t("Toinen käsi"), "one2"], [Lang.t("Kahden käden ase"), "two"], [Lang.t("Lähitaisteluase"), "melee"]]:
		if part[1] == "one2" and not dual:
			continue
		var id: String = _choice[part[1]]
		box.add_child(Ui.offer(Lang.f("%s: %s", [part[0], Rules.title(id) if id != "" else Lang.t("Puukko")]), Town.weapon_text(id if id != "" else "knife"),
				Ui.button(Lang.t("Vaihda"), _next_weapon.bind(part[1]))))
	box.add_child(Ui.offer(Lang.f("Aseiden taso: %s", [Lang.t("0, ei parannuksia"), Lang.t("I, 1 arvottu parannus"), Lang.t("II, 2 arvottua parannusta"), Lang.t("III, 3 arvottua parannusta")][_choice["tier"]]), "",
			Ui.button(Lang.t("Vaihda"), _set_choice.bind("tier", (_choice["tier"] + 1) % 4))))
	box.add_child(Ui.offer(Lang.f("Tarvikkeet: %s", (Lang.t("täydet") if _choice["supplies"] else "aloitusvarusteet")), Lang.t("Heitettävät, siteet, levy, luodit ja puukot."),
			Ui.button(Lang.t("Vaihda"), _set_choice.bind("supplies", not _choice["supplies"]))))
	box.add_child(Ui.offer(Lang.t("Kenttä ja tehtävä"), Scenario.summary(_choice["scene"]), Ui.button(Lang.t("Vaihda"), choose_scene)))
	box.add_child(Ui.offer(Lang.f("Toverit: %s", [Lang.t("ei ketään"), "yksi", "kaksi"][_choice["pals"]]), "", Ui.button(Lang.t("Vaihda"), _set_choice.bind("pals", (_choice["pals"] + 1) % 3))))
	var levels: Array = Rules.section("settings").keys()
	box.add_child(Ui.offer(Lang.f("Vihollisten perkit: %s", Rules.section("settings")[_choice["setting"]]["name"].to_lower()), "",
			Ui.button(Lang.t("Vaihda"), _set_choice.bind("setting", levels[(levels.find(_choice["setting"]) + 1) % levels.size()]))))
	box.add_child(Ui.button(Lang.t("Aloita"), practice))


## Kenttä, tehtävä, maasto ja vaikeus omassa paneelissaan.
func choose_scene() -> void:
	var box := _open(Lang.t("Kenttä ja tehtävä"), 860)
	Scenario.rows(box, _choice["scene"], choose_scene)
	box.add_child(Ui.button(Lang.t("Valmis"), choose_practice))


func _set_choice(key: String, value: Variant) -> void:
	_choice[key] = value
	choose_practice()


func _perk_count(tree: String) -> int:
	return _choice["perks"].filter(func(id: String) -> bool: return Rules.section("perks")[id]["tree"] == tree).size()


func _next_tester() -> void:
	var all: Array = Rules.section("testers").keys()
	_choice["who"] = all[(all.find(_choice["who"]) + 1) % all.size()]
	_choice["perks"] = Rules.section("testers")[_choice["who"]]["perks"].duplicate()
	_choice["tier"] = int(Rules.section("testers")[_choice["who"]]["tier"])
	_choice["supplies"] = Rules.section("testers")[_choice["who"]]["supplies"]
	choose_practice()


## Klikkaus lisää tason. Täydestä perkistä klikkaus poistaa sen ja siitä riippuvat.
func edit_perks(tree: String, picked := "") -> void:
	var box := _open(Lang.t("Testihahmon perkit"), 1240)
	box.add_theme_constant_override("separation", 7)
	var view := PerkTree.new(tree, picked, _choice["perks"], true)
	view.picked.connect(func(id: String) -> void:
		if Campaign.is_open(id, _choice["perks"]):
			_choice["perks"] = _choice["perks"] + [id]
		elif id in _choice["perks"]:
			_choice["perks"] = Campaign.forget(id, _choice["perks"])
		_choice["who"] = ""
		edit_perks(tree, id))
	box.add_child(view)
	var text := Ui.label(Lang.t("Klikkaus lisää tason. Täyden perkin klikkaus poistaa sen.") if picked == "" else Lang.f("%s: %s", [Rules.section("perks")[picked]["name"], Rules.section("perks")[picked]["text"]]), 17, Ui.PAPER, 1160)
	text.custom_minimum_size.y = 74
	box.add_child(text)
	box.add_child(Ui.button(Lang.t("Takaisin"), choose_practice))


func _next_weapon(slot: String) -> void:
	var options: Array = Rules.section("weapons").keys().filter(func(id: String) -> bool:
			return Rules.weapon(id).get("class", "") == slot.trim_suffix("2") and not id in ["knife", "fists"])
	if slot == "melee":
		options.append("")
	_choice[slot] = options[(options.find(_choice[slot]) + 1) % options.size()]
	choose_practice()


func practice() -> void:
	var dice := RandomNumberGenerator.new()
	dice.randomize()
	var made := func(id: String) -> String: return Rules.roll_weapon(dice, id, _choice["tier"]) if id != "" else ""
	var weapons: Array = [made.call(_choice["one"]), made.call(_choice["two"])]
	if Campaign.effects_of(_choice["perks"]).has("dual"):
		var second: String = made.call(_choice["one2"])
		weapons.insert(1, second + (":2" if second == weapons[0] else ""))
	var full: bool = _choice["supplies"]
	var items := {}
	for id: String in ["smoke", "fire", "nail", "ap", "slug", "plate", "fire_arrow", "poison_arrow"]:
		items[id] = (1 if id in Campaign.THROWN else int(Rules.section("recipes")[id]["max"])) if full else 0
	Battle.practice = {"weapons": weapons, "items": items, "melee": made.call(_choice["melee"]), "perks": _choice["perks"].duplicate(), "setting": _choice["setting"],
			"tnt": 2 if full else int(Rules.unit("player")["tnt"]), "bandages": int(Rules.section("shop")["bandages"]["max"]) if full else 1,
			"kits": 1 if full else 0, "knives": int(Rules.section("melee")["max_knives"]) if full else 1}
	Battle.practice["pals"] = range(_choice["pals"]).map(func(_i: int) -> Dictionary: return Pals.roll(dice))
	Battle.practice.merge(Scenario.options(_choice["scene"]))
	Battle.map_kind = _choice["scene"]["kind"]
	get_tree().change_scene_to_file("res://battle.tscn")