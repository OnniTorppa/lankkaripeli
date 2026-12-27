extends Node3D
## Päävalikko: kaupunki taustalla, uusi seikkailu, jatkaminen ja harjoitus.

const Campaign := preload("res://scripts/campaign.gd")
const Battle := preload("res://scripts/battle.gd")
const Ui := preload("res://scripts/ui.gd")
const Town := preload("res://scripts/town.gd")
const Rules := preload("res://scripts/rules.gd")
const Maps := preload("res://scripts/maps.gd")
const Pals := preload("res://scripts/pals.gd")
const Scenario := preload("res://scripts/scenario.gd")
const PerkTree := preload("res://scripts/perk_tree.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Daily := preload("res://scripts/daily.gd")
const Creator := preload("res://scripts/creator.gd")
const FullScreenMode := preload("res://scripts/screen.gd")

static var _choice := {"one": "revolver", "one2": "revolver", "two": "shotgun", "melee": "", "tier": 0, "perks": [], "who": "aloittelija", "supplies": false, "pals": 0, "scene": Scenario.fresh(), "setting": "normal"}

var _root := Control.new()
var _panel: Control
var _setting := "normal"
var _spin: Node3D
var _sounds := Sounds.new()
var _full: Button


func _ready() -> void:
	Campaign.active = false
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
	if is_instance_valid(_full):   # tila voi vaihtua myös näppäimellä
		_full.text = "Koko näyttö: %s [F11]" % ("päällä" if FullScreenMode.is_full() else "pois")


func _open(title: String, width: float) -> VBoxContainer:
	if _panel != null:
		_panel.queue_free()
	var made := Ui.panel(_root, title, width)
	_panel = made[0]
	return made[1]


func show_main() -> void:
	var box := _open("Länkkäripeli", 520)
	if Campaign.has_save():
		box.add_child(Ui.button("Jatka seikkailua", resume))
	box.add_child(Ui.button("Uusi seikkailu", choose_mode))
	box.add_child(Ui.button("Päivän haaste", choose_daily))
	box.add_child(Ui.button("Harjoitus", choose_practice))
	box.add_child(Ui.button("Hautausmaa", func() -> void: get_tree().change_scene_to_file("res://graveyard.tscn")))
	box.add_child(Ui.row([Ui.button("Äänet: %s" % ("päällä" if Sounds.sounds else "pois"), _switch_sound.bind(false)), Ui.button("Musiikki: %s" % ("päällä" if Sounds.music else "pois"), _switch_sound.bind(true))]))
	_full = Ui.button("Koko näyttö", FullScreenMode.toggle)
	box.add_child(_full)
	box.add_child(Ui.button("Lopeta", func() -> void: get_tree().quit()))
	box.add_child(Ui.label("Näitkö jotain outoa? F8 tallentaa vikaraportin.", 16, Ui.FADED))


func _switch_sound(tune: bool) -> void:
	if tune:
		Sounds.music = not Sounds.music
	else:
		Sounds.sounds = not Sounds.sounds
	_sounds.refresh()
	show_main()


## Sama hahmo, aseet, kenttä ja viholliset kaikille samana päivänä. Ei vaikuta omaan seikkailuun.
func choose_daily() -> void:
	var date := Daily.today()
	var plan := Daily.setup(date)
	var day := date.split("-")
	var box := _open("Päivän haaste %d.%d." % [int(day[2]), int(day[1])], 760)
	box.add_child(Ui.label("Kaikilla on tänään sama hahmo, aseet, kenttä ja viholliset. Oma seikkailusi ei muutu.", 18, Ui.PAPER, 700))
	box.add_child(Ui.label("%s\n%s, %s, %d pääkalloa\n%s" % [Campaign.name_of(plan), Maps.NAMES[plan["kind"]], Maps.Biomes.of(plan["biome"])["name"].to_lower(), plan["difficulty"], Rules.section("objectives")[plan["objective"]]["text"]], 20, Ui.GOLD, 700))
	box.add_child(Ui.label("Aseet: " + ", ".join((plan["weapons"] + [plan["melee"] if plan["melee"] != "" else "knife"]).map(func(id: String) -> String: return Rules.weapon(id)["name"])), 18, Ui.PAPER, 700))
	var names: Array[String] = []
	for id: String in plan["perks"]:
		var title: String = Rules.section("perks")[id]["name"]
		if not title in names:
			names.append(title)
	box.add_child(Ui.label("Perkit: " + ", ".join(names), 18, Ui.PAPER, 700))
	box.add_child(Ui.button("Aloita", play_daily.bind(date)))
	box.add_child(Ui.button("Takaisin", show_main))


func play_daily(date: String) -> void:
	Battle.mission = {}
	Battle.practice = Daily.setup(date)
	Battle.map_kind = Battle.practice["kind"]
	Battle.map_seed = Battle.practice["seed"]
	get_tree().change_scene_to_file("res://battle.tscn")


func choose_mode() -> void:
	var box := _open("Uusi seikkailu", 640)
	if Campaign.has_save():
		box.add_child(Ui.label("Uusi seikkailu korvaa nykyisen tallennuksen.", 18, Color("ff9a70"), 580))
	var settings: Dictionary = Rules.section("settings")
	var names: Array = settings.keys()
	box.add_child(Ui.offer("Vaikeus: %s" % settings[_setting]["name"], settings[_setting]["text"], Ui.button("Vaihda", func() -> void:
		_setting = names[(names.find(_setting) + 1) % names.size()]
		choose_mode())))
	box.add_child(Ui.offer("Ironman", "Kuolema päättää seikkailun ja poistaa tallennuksen. Kesken jätetty taistelu on pako.", Ui.button("Valitse", name_hero.bind(true))))
	box.add_child(Ui.offer("Vapaa tallennus", "Kuoleman jälkeen tehtävän voi yrittää uudelleen.", Ui.button("Valitse", name_hero.bind(false))))
	box.add_child(Ui.button("Takaisin", show_main))


## Lupa ja ulkonäkö ennen prologia. Kesken jäänyt hahmo on valmiina. Vanha tallennus säilyy, kunnes seikkailu alkaa.
func name_hero(ironman: bool) -> void:
	license(choose_prologue.bind(ironman), Campaign.draft)


## Ensimmäinen hahmo pelaa aina prologin. Seuraavat voivat ohittaa sen.
func choose_prologue(person: Dictionary, ironman: bool) -> void:
	Campaign.draft = person
	if not Campaign.prologue_seen():
		play_prologue(person, ironman)
		return
	var box := _open("Prologi", 640)
	box.add_child(Ui.offer("Farmin palo", "Opettaa liikkeen, suojan, ampumisen ja TNT:n noin viidessä minuutissa.", Ui.button("Pelaa", play_prologue.bind(person, ironman))))
	box.add_child(Ui.offer("Ohita prologi", "Suoraan kaupunkiin.", Ui.button("Ohita", begin.bind(person, ironman))))
	box.add_child(Ui.button("Takaisin", create.bind(person, choose_prologue.bind(ironman))))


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
	var box := _open("Aseenkantolupa", 640)
	box.add_child(Ui.label("Pölylaakson sheriffi myöntää tämän luvan kantaa asetta. Yksi nimi riittää.", 18, Ui.FADED.lightened(0.25), 580))
	var person := {"first": "", "last": "", "woman": false}.merged(known, true)
	var signature := Ui.label("", 30, Ui.GOLD)
	var sign_button := Ui.button("Allekirjoita", func() -> void: create(person, done), false)
	var sexes: Array[Button] = []
	var refresh := func() -> void:
		var words := Campaign.name_of({"person": person})
		signature.text = words if words != "" else "................................"
		sign_button.disabled = words == ""
		for i in 2:
			var chosen: bool = person["woman"] == (i == 1)
			sexes[i].text = ("[x] " if chosen else "[  ] ") + ["Mies", "Nainen"][i]
	for field: Array in [["Etunimi", "first"], ["Sukunimi", "last"]]:
		var edit := LineEdit.new()
		edit.name = field[1]
		edit.text = person[field[1]]
		edit.max_length = 20
		edit.custom_minimum_size = Vector2(400, 44)
		edit.add_theme_font_size_override("font_size", 22)
		edit.add_theme_color_override("font_color", Ui.INK)
		edit.add_theme_color_override("caret_color", Ui.INK)
		edit.add_theme_stylebox_override("normal", Ui.box(Color("e8d5ac"), Color("a87a44"), 2, 8))
		edit.text_changed.connect(func(text: String) -> void:
			person[field[1]] = text
			refresh.call())
		edit.text_submitted.connect(func(_text: String) -> void:
			if not sign_button.disabled:
				create(person, done))
		box.add_child(Ui.row([Ui.label(field[0], 20, Ui.PAPER, 150), edit]))
		if field[1] == "first":
			edit.grab_focus.call_deferred()
	for woman: bool in [false, true]:
		sexes.append(Ui.button("Nainen" if woman else "Mies", func() -> void:
			if person["woman"] != woman:
				person.erase("look")
			person["woman"] = woman
			refresh.call()))
	box.add_child(Ui.row([Ui.label("Sukupuoli", 20, Ui.PAPER, 150), sexes[0], sexes[1]]))
	box.add_child(signature)
	box.add_child(sign_button)
	box.add_child(Ui.button("Takaisin", show_main))
	refresh.call()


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
		var box := _open("Tallennus ei avautunut", 560)
		box.add_child(Ui.label("Tallennustiedosto on rikki. Voit aloittaa uuden seikkailun.", 20, Ui.PAPER, 500))
		box.add_child(Ui.button("Uusi seikkailu", choose_mode))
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
		Battle.mission = Campaign.state["mission"]
		get_tree().change_scene_to_file("res://battle.tscn")


## Harjoitus: testihahmo, aseet, perkit, tarvikkeet, vaikeus ja kenttä. Mitään ei tallennu.
func choose_practice() -> void:
	var box := _open("Harjoitus", 860)
	box.add_theme_constant_override("separation", 5)
	var dual: bool = Campaign.effects_of(_choice["perks"]).has("dual")
	var who: String = Rules.section("testers")[_choice["who"]]["name"] if _choice["who"] != "" else "Oma"
	box.add_child(Ui.offer("Hahmo: %s" % who, "Valmis testihahmo. Perkkien muuttaminen tekee siitä oman.", Ui.button("Vaihda", _next_tester)))
	box.add_child(Ui.offer("Perkit: %d Survival, %d Crafting, %d Social, %d tappopuu" % ["survival", "craft", "social", "kill"].map(_perk_count), "Valitse vapaasti ilman pisterajaa.",
			Ui.row([Ui.button("Survival", edit_perks.bind("survival")), Ui.button("Crafting", edit_perks.bind("craft")), Ui.button("Social", edit_perks.bind("social")), Ui.button("Tappopuu", edit_perks.bind("kill"))])))
	for part: Array in [["Yhden käden ase", "one"], ["Toinen käsi", "one2"], ["Kahden käden ase", "two"], ["Lähitaisteluase", "melee"]]:
		if part[1] == "one2" and not dual:
			continue
		var id: String = _choice[part[1]]
		box.add_child(Ui.offer("%s: %s" % [part[0], Rules.weapon(id)["name"] if id != "" else "Puukko"], Town.weapon_text(id if id != "" else "knife"),
				Ui.button("Vaihda", _next_weapon.bind(part[1]))))
	box.add_child(Ui.offer("Aseiden taso: %s" % ["0, ei parannuksia", "I, 1 arvottu parannus", "II, 2 arvottua parannusta", "III, 3 arvottua parannusta"][_choice["tier"]], "",
			Ui.button("Vaihda", _set_choice.bind("tier", (_choice["tier"] + 1) % 4))))
	box.add_child(Ui.offer("Tarvikkeet: %s" % ("täydet" if _choice["supplies"] else "aloitusvarusteet"), "Heitettävät, siteet, levy, luodit ja puukot.",
			Ui.button("Vaihda", _set_choice.bind("supplies", not _choice["supplies"]))))
	box.add_child(Ui.offer("Kenttä ja tehtävä", Scenario.summary(_choice["scene"]), Ui.button("Vaihda", choose_scene)))
	box.add_child(Ui.offer("Toverit: %s" % ["ei ketään", "yksi", "kaksi"][_choice["pals"]], "", Ui.button("Vaihda", _set_choice.bind("pals", (_choice["pals"] + 1) % 3))))
	var levels: Array = Rules.section("settings").keys()
	box.add_child(Ui.offer("Vihollisten perkit: %s" % Rules.section("settings")[_choice["setting"]]["name"].to_lower(), "",
			Ui.button("Vaihda", _set_choice.bind("setting", levels[(levels.find(_choice["setting"]) + 1) % levels.size()]))))
	box.add_child(Ui.button("Aloita", practice))
	box.add_child(Ui.button("Takaisin", show_main))


## Kenttä, tehtävä, maasto ja vaikeus omassa paneelissaan.
func choose_scene() -> void:
	var box := _open("Kenttä ja tehtävä", 860)
	Scenario.rows(box, _choice["scene"], choose_scene)
	box.add_child(Ui.button("Valmis", choose_practice))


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
	var box := _open("Testihahmon perkit", 1240)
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
	var text := Ui.label("Klikkaus lisää tason. Täyden perkin klikkaus poistaa sen." if picked == "" else "%s: %s" % [Rules.section("perks")[picked]["name"], Rules.section("perks")[picked]["text"]], 17, Ui.PAPER, 1160)
	text.custom_minimum_size.y = 74
	box.add_child(text)
	box.add_child(Ui.button("Takaisin", choose_practice))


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
	for id: String in ["smoke", "fire", "nail", "ap", "slug", "plate"]:
		items[id] = int(Rules.section("recipes")[id]["max"]) if full else 0
	Battle.practice = {"weapons": weapons, "items": items, "melee": made.call(_choice["melee"]), "perks": _choice["perks"].duplicate(), "setting": _choice["setting"],
			"tnt": int(Rules.section("shop")["tnt"]["max"]) if full else int(Rules.unit("player")["tnt"]), "bandages": int(Rules.section("shop")["bandages"]["max"]) if full else 1,
			"kits": 1 if full else 0, "knives": int(Rules.section("melee")["max_knives"]) if full else 1}
	Battle.practice["pals"] = range(_choice["pals"]).map(func(_i: int) -> Dictionary: return Pals.roll(dice))
	Battle.practice.merge(Scenario.options(_choice["scene"]))
	Battle.map_kind = _choice["scene"]["kind"]
	get_tree().change_scene_to_file("res://battle.tscn")