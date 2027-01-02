extends Control
## Pelaajan muistikirja: hahmo, perkit, aseet, valmistus, tiedot ja asetukset. Taistelussa sitä voi vain lukea.

signal closed
signal acted(said: String)
signal asked(what: String)       # "wardrobe" tai "quit"

const Lang := preload("res://scripts/lang.gd")
const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Ui := preload("res://scripts/ui.gd")
const Carving := preload("res://scripts/carving.gd")
const PerkTree := preload("res://scripts/perk_tree.gd")
const Pictures := preload("res://scripts/pictures.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Options := preload("res://scripts/options.gd")
const Facts := preload("res://scripts/facts.gd")

const TREES := {"survival": "Selviytyminen", "craft": "Valmistus", "social": "Sosiaalinen", "kill": "Tappopuu"}
const MARKS := [["person", "Hahmo", "a8452e"], ["perks", "Perkit", "4f7a3a"], ["arms", "Aseet", "4a6480"], ["craft", "Valmistus", "a87a2e"], ["info", "Tiedot", "6e4a80"], ["last", "Asetukset", "5a5048"], ["quit", "Lopeta", "b01c18"]]
const GRID := Vector2i(288, 176)
const PAGE := Vector2i(140, 168)
const EYE := Vector3(0, 3, 30)    # suoraan edestä, jotta sivujen rivit ovat vaakasuorassa
const WIDE := 1330.0
const INK := Color("2a1a10")
const FAINT := Color("6a5440")
const RED := Color("8a2414")
const LETTERS := 19   # oppaan teksti
const LINE := 560.0
const GAP := 9

static var page := "person"
static var _before := "person"   # Lopeta-sivulta kirja aukeaa seuraavaksi tälle sivulle
static var tree := "survival"
static var topic := "alku"         # oppaan avoin aihe
static var shown := {"survival": "sitkea", "craft": "paja", "social": "maine", "kill": "taito"}
static var _base: Array = []

var sounds: Sounds
var _read_only: bool
var _sheet: Control
var _content: Control
var _marks: Control
var _place: String
var _leaf := 0        # avoimen aiheen sivu


func _init(read_only := false, open_at := "", place := Lang.t("Pölylaakso")) -> void:
	_read_only = read_only
	_place = place
	if page == "quit":
		page = _before
	if open_at != "":
		page = open_at
	if read_only and not page in ["person", "perks", "info"]:
		page = "person"
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	if _base.is_empty():
		_base = _make_book()
	_sheet = Carving.picture([_base[1]], GRID, WIDE, EYE)
	_sheet.set_anchors_and_offsets_preset(Control.PRESET_CENTER, Control.PRESET_MODE_MINSIZE)
	_sheet.position.x -= 50.0   # tilaa kirjanmerkeille
	add_child(_sheet)
	var cross := Ui.Cross.new(func() -> void: closed.emit())
	cross.position = Vector2(_area(1).end.x + 102.0, -2.0)   # kirjanmerkkien yläpuolella
	_sheet.add_child(cross)
	_fill()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0, 0, 0, 0.45))


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		if event.physical_keycode in [KEY_TAB, KEY_ESCAPE]:
			get_viewport().set_input_as_handled()
			closed.emit()
		elif not event.physical_keycode in [KEY_F2, KEY_F8, KEY_F11]:
			get_viewport().set_input_as_handled()   # taistelu ei saa liikkua kirjan takana


func turn_to(id: String) -> void:
	if id == "quit" and page != "quit":
		_before = page
	page = id
	_fill()


func show_tree(id: String) -> void:
	tree = id
	turn_to("perks")


func show_perk(id: String) -> void:
	tree = Rules.section("perks")[id]["tree"]
	shown[tree] = id
	turn_to("perks")


## Tekee toiminnon ja piirtää sivun uudelleen, jotta määrät päivittyvät.
func _do(_place: String, action: Callable, said: String) -> void:
	if action.call() != false:
		acted.emit(said)
	_fill()


func _fill() -> void:
	for old: Control in [_content, _marks]:
		if old != null:
			old.queue_free()
	_content = Control.new()
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sheet.add_child(_content)
	match page:
		"person": _person()
		"perks": _perks()
		"arms": _arms()
		"craft": _craft()
		"info": _info()
		"last": _last()
		"quit": _quit()
	on_paper(_content)
	_marks = Control.new()
	_sheet.add_child(_marks)
	var right := _area(1).end.x + 14.0
	if not _read_only and page == "perks":
		Campaign.clear_sun("perks")
		if tree == "kill":
			Campaign.clear_sun("dusk_tree")
	if not _read_only and Campaign.has_sun("perks"):
		var sun := Sun.new(56.0, 118.0)
		sun.position = Vector2(right + 56.0, 46.0 + 62.0 + 25.0)
		_marks.add_child(sun)   # ensimmäisenä, joten se jää merkkien taakse
	var i := 0
	for mark: Array in MARKS:
		if _read_only and not mark[0] in ["person", "perks", "info"]:
			continue
		var here: bool = mark[0] == page
		var button := Ui.button(mark[1], turn_to.bind(mark[0]), true, 17)
		var color := Color(mark[2])
		for look: Array in [["normal", color if here else color.darkened(0.3)], ["hover", color.lightened(0.12)], ["pressed", color]]:
			button.add_theme_stylebox_override(look[0], Ui.box(look[1], color.darkened(0.45), 2, 8))
		button.position = Vector2(right, 46.0 + i * 62.0 + (40.0 if mark[0] == "quit" else 0.0))
		button.size = Vector2(132 if here else 112, 50)
		_marks.add_child(button)
		i += 1
	if Campaign.number("points") + Campaign.number("kill_points") > 0 and page != "perks":
		var spot := ColorRect.new()   # uusi perkki odottaa: nauha pilkottaa sivujen välistä
		spot.color = Color("d8b030")
		spot.position = Vector2(right - 24.0, 46.0 + 62.0 + 10.0)
		spot.size = Vector2(24, 30)
		_marks.add_child(spot)


## Sivun alue kuvassa. 0 = vasen, 1 = oikea.
func _area(side: int) -> Rect2:
	var a := Carving.spot(Vector3(4 + side * PAGE.x, 4 + PAGE.y, 10), GRID, WIDE, EYE)
	var b := Carving.spot(Vector3(4 + (side + 1) * PAGE.x, 4, 10), GRID, WIDE, EYE)
	return Rect2(a, b - a)


## Vieritettävä palsta yhdelle sivulle.
func _column(side: int, title := "") -> VBoxContainer:
	var area := _area(side).grow_individual(-30 if side == 0 else -44, -24, -44 if side == 0 else -30, -20)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.position = area.position
	scroll.size = area.size
	_content.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)
	if title != "":
		box.add_child(Ui.label(title, 28, Ui.GOLD))
	return box


## Vaaleat tekstit ja tummat napit musteeksi paperille.
static func on_paper(node: Node) -> void:
	if node is PerkTree:
		return
	if node is Label:
		var was: Color = node.get_theme_color("font_color")
		var color := INK
		if was.is_equal_approx(Ui.FADED) or was.is_equal_approx(Ui.FADED.lightened(0.25)):
			color = FAINT
		elif was.is_equal_approx(PerkTree.LEARNED):
			color = Color("3f6420")
		elif was.is_equal_approx(Ui.GOLD) or was.is_equal_approx(Ui.GOLD.lightened(0.3)):
			color = RED
		node.add_theme_color_override("font_color", color)
		node.add_theme_constant_override("outline_size", 0)
	elif node is Button:
		for look: Array in [["normal", 0.05, INK], ["hover", 0.16, RED], ["pressed", 0.26, RED], ["disabled", 0.0, Color(INK, 0.3)]]:
			node.add_theme_stylebox_override(look[0], Ui.box(Color(INK, look[1]), look[2], 2, 7))
		node.add_theme_color_override("font_color", INK)
		node.add_theme_color_override("font_hover_color", RED)
		node.add_theme_color_override("font_pressed_color", RED)
		node.add_theme_color_override("font_disabled_color", Color(INK, 0.5))
	for child in node.get_children():
		on_paper(child)


# --- Sivut ---

func _person() -> void:
	var left := _column(0, Campaign.name_of(Campaign.state) if Campaign.name_of(Campaign.state) != "" else Lang.t("Pyssymies"))
	left.add_child(Ui.label(Lang.f("Taso %d, %d / %d XP", [Campaign.number("level"), Campaign.number("xp"), Campaign.xp_needed()]), 20))
	if not _read_only:
		left.add_child(Ui.label(Lang.f("HP %d / %d", [Campaign.number("hp"), Campaign.max_hp()]), 20))
	left.add_child(Ui.label(Lang.f("Voitettuja tehtäviä %d\nTappoja %d\nParantuneita vammoja %d", ["wins", "kills", "healed"].map(Campaign.number)), 20))
	left.add_child(Ui.label(Lang.t("Tarvikkeet"), 21, Ui.GOLD))
	left.add_child(Ui.label(Lang.f("Kangas %d   Ruuti %d   Rauta %d   Viski %d\nLääkärinlaukkuja %d", ["cloth", "powder", "iron", "alcohol", "kits"].map(Campaign.number)), 19))
	if not _read_only:
		left.add_child(Ui.row([Ui.button(Lang.t("Vaihda hiukset ja vaatteet") if Campaign.state.get("person", {}).has("look") else Lang.t("Muokkaa koko ulkonäköä (vain kerran)"), asked.emit.bind("wardrobe"), true, 18)]))
	var right := _column(1)
	var fame := Campaign.number("reputation")
	right.add_child(Ui.label(Lang.f("Maine: %s", Campaign.reputation()["name"].to_lower()), 21, Ui.GOLD))
	right.add_child(Meter.new((fame + 100) / 200.0, true))
	var trust := Campaign.trust()
	right.add_child(Ui.label(Lang.f("Luotettavuus: %s", (Lang.t("ei vielä tunneta") if trust < 0.0 else "%d %%" % roundi(trust * 100.0))), 21, Ui.GOLD))
	right.add_child(Meter.new(trust, false))
	for part: Array in [[Lang.t("Vammat"), "injuries"], [Lang.t("Varusteet"), "gear"], [Lang.t("Perkit"), "perks"]]:
		var names := Rules.names(Campaign.state[part[1]], part[1])
		right.add_child(Ui.label(part[0], 21, Ui.GOLD))
		right.add_child(Ui.label(Lang.join(", ", names) if not names.is_empty() else Lang.t("ei vielä"), 19, Ui.PAPER, 560))


func _perks() -> void:
	var area := _area(0).merge(_area(1)).grow_individual(-28, -14, -28, -12)
	var box := VBoxContainer.new()
	box.position = area.position
	box.size = area.size
	box.add_theme_constant_override("separation", 8)
	_content.add_child(box)
	var kill := tree == "kill"
	var id: String = shown[tree]
	var per_point := int(Rules.section("campaign")["kills_per_point"])
	var tabs: Array = []
	for one: String in TREES:
		tabs.append(Ui.button(Lang.f("%s (%d)", [TREES[one], Campaign.number("kill_points" if one == "kill" else "points")]), show_tree.bind(one), tree != one, 17))
	if not _read_only and tree != "kill" and Campaign.has_sun("dusk_tree"):
		var dusk := Sun.new(20.0, 44.0, true)
		dusk.show_behind_parent = true
		tabs[-1].add_child(dusk)   # tappopuun välilehden yläreunasta nouseva puolikas
		dusk.set_anchors_preset(Control.PRESET_CENTER_TOP)
	tabs.append(Ui.label(Lang.f("Pisteitä %d. Yksi piste %d taposta, nyt %d / %d.", [Campaign.number("kill_points"), per_point, Campaign.number("kills") % per_point, per_point]) if kill
			else Lang.f("Pisteitä %d, yksi jokaisesta tasosta.", Campaign.number("points")), 19, Ui.GOLD))
	box.add_child(Ui.row(tabs))
	var view := PerkTree.new(tree, id)
	view.on_page = true
	view.picked.connect(show_perk)
	view.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	view.size_flags_vertical = Control.SIZE_EXPAND
	box.add_child(view)
	var perk: Dictionary = Rules.section("perks")[id]
	var levels := int(perk.get("levels", 1))
	var word := Lang.t("Opettele")
	if Campaign.level_of(id) >= levels:
		word = Lang.t("Opittu")
	elif perk.get("soon", false):
		word = Lang.t("Tulossa")
	var words := VBoxContainer.new()
	words.add_child(Ui.label(Lang.t(perk["name"]) + (Lang.f("   taso %d / %d", [Campaign.level_of(id), levels]) if levels > 1 else "") + (Lang.t("   (valitse yksi samasta ryhmästä)") if perk.has("group") else ""), 21, Ui.GOLD))
	var text := Ui.label(perk["text"], 17, Ui.PAPER, 960)
	text.custom_minimum_size.y = 72
	words.add_child(text)
	var parts: Array = [words]
	if not _read_only:
		var learn := Ui.button(word, _do.bind("perks", Campaign.learn.bind(id), Lang.f("Opit: %s", perk["name"])), Campaign.can_learn(id))
		learn.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		learn.custom_minimum_size.x = 170
		parts.append(learn)
	box.add_child(Ui.row(parts, 40))


## Mitkä aseet otetaan mukaan. Ostaminen ja parantaminen ovat asekaupassa.
func _arms() -> void:
	var dual: bool = Campaign.effects().has("dual")
	var columns := [_column(0, Lang.t("Ampuma-aseet")), _column(1, Lang.t("Lähitaistelu"))]
	for group: Array in [[Lang.t("Yhden käden"), "one", 0], [Lang.t("Kahden käden"), "two", 0], ["", "melee", 1]]:
		var box: VBoxContainer = columns[group[2]]
		if group[0] != "":
			box.add_child(Ui.label(group[0], 19, Ui.GOLD))
		for slot: String in Campaign.state["arms"]:
			var id: String = Campaign.state["arms"][slot]
			if id != "" and slot.trim_suffix("2") == group[1]:
				box.add_child(_gun(id, [Ui.label("mukana" if slot != "one2" else (Lang.t("toisessa kädessä") if dual else Lang.t("odottaa perkkiä")), 16, PerkTree.LEARNED)]))
		var seen: Array = []
		for id: String in Campaign.state["stash"]:
			if id in seen or Rules.weapon(id)["class"] != group[1]:
				continue
			seen.append(id)
			if Rules.broken(id):   # aseseppä korjaa
				box.add_child(_gun(id, []))
				continue
			var buttons: Array = [Ui.button(Lang.t("Ota mukaan"), _do.bind("arms", Campaign.carry.bind(id, group[1]), Lang.f("Mukana: %s", Rules.weapon(id)["name"])), true, 15)]
			if group[1] == "one" and dual:
				buttons.append(Ui.button(Lang.t("Toiseen käteen"), _do.bind("arms", Campaign.carry.bind(id, "one2"), Lang.f("Toisessa kädessä: %s", Rules.weapon(id)["name"])), true, 15))
			box.add_child(_gun(id, buttons))
	var packed: bool = Campaign.state["arms"]["melee"] == ""
	for i in Campaign.state["knives"].size():
		var side: Array = []
		if not packed and i == 0:
			side.append(Ui.button(Lang.t("Ota puukot mukaan"), _do.bind("arms", Campaign.carry_knives, Lang.t("Mukana: puukot")), true, 15))
		else:
			side.append(Ui.label("mukana" if packed else "varastossa", 16, PerkTree.LEARNED if packed else Ui.FADED.lightened(0.25)))
		columns[1].add_child(_gun(Rules.knife_id(Campaign.state["knives"][i]), side))

	columns[1].add_child(Ui.label(Lang.f("Heitettävät  %d / %d", [Campaign.throw_slot() - Campaign.throw_room(), Campaign.throw_slot()]), 19, Ui.GOLD))
	for id: String in Campaign.THROWN:
		var kept := int(Campaign.state["chest"].get(id, 0))
		if Campaign.number(id) + kept > 0:
			columns[1].add_child(Ui.row([Pictures.of(id, 30.0), Ui.label(Lang.f("%s  %d, varastossa %d", [Campaign.item_name(id), Campaign.number(id), kept]), 17, Ui.PAPER, 250),
					Ui.button(Lang.t("Ota mukaan"), _do.bind("arms", Campaign.unstow.bind(id), Lang.f("Mukana: %s", Campaign.item_name(id))), kept > 0 and Campaign.throw_room() > 0, 15),
					Ui.button(Lang.t("Varastoon"), _do.bind("arms", Campaign.stow.bind(id), Lang.f("Varastoon: %s", Campaign.item_name(id))), Campaign.number(id) > 0, 15)], 8))
	columns[0].add_child(Ui.label(Lang.t("Panokset"), 19, Ui.GOLD))
	columns[0].add_child(Ui.label(Lang.join("   ", Campaign.round_kinds().map(func(kind: String) -> String: return Lang.f("%s %d / %d", [Rules.section("rounds")[kind]["name"], Campaign.rounds(kind), Campaign.rounds_max(kind)]))), 16, Ui.PAPER, 560))


## Kaksi riviä: kuva, nimi ja napit sekä niiden alla luvut.
func _gun(id: String, buttons: Array) -> VBoxContainer:
	var name_label := Ui.label(Rules.title(id), 19)
	name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var out := VBoxContainer.new()
	out.add_theme_constant_override("separation", 1)
	out.add_child(Ui.row([Pictures.of(id, 30.0), name_label] + buttons, 8))
	out.add_child(Ui.label(weapon_text(id) + (". " + Rules.mod_text(id) if Rules.tier(id) > 0 else ""), 15, Ui.FADED, 560))
	return out


func _craft() -> void:
	var columns := [_column(0, Lang.t("Valmistus")), _column(1)]
	columns[0].add_child(Ui.label(Lang.f("Kangas %d   Ruuti %d   Rauta %d   Viski %d", ["cloth", "powder", "iron", "alcohol"].map(Campaign.number)), 19))
	if "haarniska" in Campaign.state["gear"]:
		var most := int(Rules.section("supplies")["armour"])
		columns[1].add_child(Ui.row([Ui.label(Lang.f("Levyhaarniska: kestävyys %d / %d", [Campaign.number("armour"), most]), 17, Ui.FADED, 300),
				Ui.button(Lang.t("Korjaa: 1 rauta"), _do.bind("craft", Campaign.mend_armour, Lang.t("Korjasit haarniskaa")), Campaign.can_mend_armour(), 16)], 10))
	var recipes: Array = Rules.section("recipes").keys()
	for i in recipes.size():
		var id: String = recipes[i]
		var recipe: Dictionary = Rules.section("recipes")[id]
		var parts := Campaign.parts_of(id)
		var need := Lang.join(", ", parts.keys().map(func(part: String) -> String: return Lang.f("%s %d", [Campaign.item_name(part).to_lower(), parts[part]])))
		var known: bool = recipe["perk"] in Campaign.state["perks"]
		var full := Campaign.number(id) >= Campaign.max_of(id) and not Campaign.swaps(id)
		var words := VBoxContainer.new()
		words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		words.add_theme_constant_override("separation", 0)
		words.add_child(Ui.label(Campaign.carried(id, recipe["name"]), 19))
		words.add_child(Ui.label(need, 15, Ui.GOLD, 300))
		words.add_child(Ui.label(recipe["text"], 15, Ui.FADED, 300))
		var make := Ui.button(Lang.t("Vaatii perkin") if not known else (Lang.t("Täynnä") if full else Lang.t("Valmista")), _do.bind("craft", Campaign.craft.bind(id), Lang.f("Valmistit: %s", recipe["name"])), Campaign.can_craft(id), 16)
		make.custom_minimum_size.x = 130
		make.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		columns[int(i >= ceili(recipes.size() / 2.0))].add_child(Ui.row([Pictures.of(id), words, make], 10))


## Opas: aiheet vasemmalla, valitun aiheen teksti oikealla. Pitkä aihe jatkuu seuraavalle sivulle.
func _info() -> void:
	var facts := Facts.all()
	var left := _column(0, Lang.t("Tiedot"))
	var list := GridContainer.new()
	list.columns = 2
	list.add_theme_constant_override("h_separation", 10)
	list.add_theme_constant_override("v_separation", 6)
	left.add_child(list)
	var chosen: Array = facts[0]
	for fact: Array in facts:
		if fact[0] == topic:
			chosen = fact
	for fact: Array in facts:
		var pick := Ui.button(fact[1], show_topic.bind(fact[0]), fact != chosen, 17)
		pick.custom_minimum_size = Vector2(255, 38)
		list.add_child(pick)
	var sheets := _sheets(chosen[2])
	_leaf = clampi(_leaf, 0, sheets.size() - 1)
	var right := _column(1, chosen[1])
	right.add_theme_constant_override("separation", GAP)
	for line: String in sheets[_leaf]:
		right.add_child(Ui.label(line.trim_prefix("# "), LETTERS, Ui.GOLD if line.begins_with("# ") else Ui.PAPER, LINE))
	if sheets.size() > 1:
		right.add_child(Ui.row([Ui.button(Lang.t("Edellinen sivu"), _turn_leaf.bind(-1), _leaf > 0, 17), Ui.label("%d / %d" % [_leaf + 1, sheets.size()], 18),
				Ui.button(Lang.t("Seuraava sivu"), _turn_leaf.bind(1), _leaf < sheets.size() - 1, 17)], 14))


## Kappaleet sivuiksi sen mukaan, mitä sivulle mahtuu.
func _sheets(lines: Array) -> Array:
	var room := _area(1).size.y - 44.0 - 46.0 - 72.0   # reunat, otsikko, sivunapit ja vähän väljyyttä
	var font := get_theme_default_font()
	var out: Array = [[]]
	var used := 0.0
	for line: String in lines:
		var tall := font.get_multiline_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, LINE, LETTERS).y + GAP
		if used + tall > room and not out[-1].is_empty():
			out.append([])
			used = 0.0
		out[-1].append(line)
		used += tall
	return out


func show_topic(id: String) -> void:
	topic = id
	_leaf = 0
	turn_to("info")


func _turn_leaf(step: int) -> void:
	_leaf += step
	_fill()



func _last() -> void:
	var left := _column(0, Lang.t("Asetukset"))
	for one: Button in Options.buttons(sounds, _fill):
		left.add_child(Ui.row([one]))


func _quit() -> void:
	var left := _column(0, Lang.t("Lopeta"))
	left.add_child(Ui.label(Lang.f("Päivä %d, %s", [Campaign.number("day"), _place]), 20))
	left.add_child(Ui.row([Ui.button(Lang.t("Tallenna ja lopeta"), asked.emit.bind("quit"))]))



## Aseiden luvut yhdellä rivillä.
static func weapon_text(id: String) -> String:
	var data := Rules.weapon(id)
	var parts: Array[String] = [Lang.f("vaurio %d-%d", [data["damage"][0], data["damage"][1]])]
	if data.has("capacity"):
		parts.append(Lang.f("lipas %d", int(data["capacity"])))
	if data.has("optimal_range"):
		parts.append(Lang.f("etäisyys %s%d", ["4-" if data.has("optimal_min") else "", int(data["optimal_range"])]))
	if data.has("cone_deg"):
		parts.append(Lang.f("kartio %d°", int(data["cone_deg"])))
	if int(data.get("hit", 0)) != 0:
		parts.append(Lang.f("%+d osumiin", int(data["hit"])))
	parts.append({"elephant": Lang.t("2 toimintoa, 3x suojiin"), "bow": Lang.t("äänetön, 1 laukaus vuorossa"), "knife": Lang.t("voi heittää 4 ruutua"),
			"axe": Lang.t("isku kolmeen ruutuun"), "pick": Lang.t("5x suojiin"), "machete": Lang.f("kaksi iskua, kumpikin %d", int(data.get("double_hit", 0)))}.get(Rules.base(id), ""))
	return Lang.join(", ", parts.filter(func(p: String) -> bool: return p != ""))


## Nahkakannet, sivupino ja taitteeseen kaartuvat sivut.
static func _make_book() -> Array:
	var out := Carving.new(GRID)
	for x in GRID.x:
		var far := absf(x + 0.5 - GRID.x / 2.0)
		var bend := exp(-far / 3.0)
		for y in GRID.y:
			var inside := far < PAGE.x and y >= 4 and y < 4 + PAGE.y
			if inside and far >= PAGE.x - 3 and (x + y / 40) % 2 == 0:
				out.lay(x, y, 8, Color("cbb98e"))      # alempien sivujen reunat
			elif inside:
				var c := Color("f2e8cf").darkened(0.38 * bend + 0.012 * float(absi(hash(Vector2i(x / 3, y / 3))) % 3))
				out.lay(x, y, 3 + roundi(7.0 * (1.0 - bend)), c)
			else:
				var stitch := (x in [1, GRID.x - 2] and y % 4 < 2) or (y in [1, GRID.y - 2] and x % 4 < 2)
				out.lay(x, y, 0, Color("d0a868") if stitch else Color("5e3820").darkened(0.05 * float((x * 7 + y * 13) % 5)))
	return [out, out.mesh()]


## Viivamittari musteella. Miinusmerkkinen arvo = ei vielä osoitinta. both: nolla on keskellä.
class Meter extends Control:
	var _value: float
	var _both: bool

	func _init(value: float, both: bool) -> void:
		_value = value
		_both = both
		custom_minimum_size = Vector2(420, 30)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var wide := 400.0
		draw_line(Vector2(8, 15), Vector2(8 + wide, 15), INK, 3.0)
		for i in 11:
			var high := 9.0 if i in [0, 5, 10] else 5.0
			draw_line(Vector2(8 + wide * i / 10.0, 15 - high), Vector2(8 + wide * i / 10.0, 15 + high), INK, 2.0)
		if _value < 0.0:
			return
		var x := 8 + wide * clampf(_value, 0.0, 1.0)
		var from := 8 + wide / 2.0 if _both else 8.0
		draw_line(Vector2(from, 15), Vector2(x, 15), RED, 7.0)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 4), Vector2(x + 8, 15), Vector2(x, 26), Vector2(x - 8, 15)]), RED)


## Pieni suljettu kirja ruudun kulmassa. Nauha pilkottaa, kun perkin voi valita.
## Uuden tason aurinko: 12 pikselisädettä kiertää hitaasti ja sykkii kevyesti.
## dusk = tappopisteen laskeva aurinko: tummanpunainen yläpuolikas, joka ei kierrä.
class Sun extends Control:
	const DOT := 5.0
	const ROUND := 20.0   # sekuntia kierrokselle
	var _inner: float
	var _outer: float
	var _time := 0.0
	var _wait := 0.0

	var _dusk: bool

	func _init(inner: float, outer: float, dusk := false) -> void:
		_dusk = dusk
		_inner = inner
		_outer = outer
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_time += delta
		_wait -= delta
		if _wait <= 0.0 and is_visible_in_tree():
			_wait = 0.08
			queue_redraw()

	func _draw() -> void:
		var beat := 0.5 + 0.5 * sin(_time * (0.9 if _dusk else 1.6))
		var dots := {}
		for i in 12:
			var way := Vector2.from_angle(TAU * (i / 12.0 + (1.0 / 24.0 if _dusk else _time / ROUND)))
			var reach := (_outer if i % 2 == 0 else lerpf(_inner, _outer, 0.72)) + beat * DOT
			var r := 0.0
			while r < reach:
				var part := r / _outer
				var side := way.orthogonal() * lerpf(1.6, 0.3, part) * DOT
				for at: Vector2 in [way * r, way * r + side, way * r - side]:
					var dot := Vector2i((at / DOT).round())
					dots[dot] = minf(dots.get(dot, 1.0), part)
				r += DOT * 0.7
		for x in range(-int(_inner / DOT), int(_inner / DOT) + 1):
			for y in range(-int(_inner / DOT), int(_inner / DOT) + 1):
				if Vector2(x, y).length() * DOT <= _inner:
					dots[Vector2i(x, y)] = 0.0
		for dot: Vector2i in dots:
			if _dusk and dot.y > 0:
				continue
			var color := Color("a8281c").lerp(Color("6e1410"), dots[dot]) if _dusk else Color("f6cf5a").lerp(Color("d99a2c"), dots[dot])
			color.a = lerpf(0.8, 0.45, dots[dot]) + 0.12 * beat
			draw_rect(Rect2((Vector2(dot) - Vector2(0.5, 0.5)) * DOT, Vector2(DOT, DOT)), color)


class Icon extends Control:
	signal pressed
	const DOT := 5.0
	var ribbon := false:
		set(value):
			ribbon = value
			queue_redraw()
	var sun := Sun.new(44.0, 84.0)
	var dusk := Sun.new(52.0, 92.0, true)
	var _over := false

	func _init() -> void:
		sun.show_behind_parent = true
		sun.position = Vector2(6.5, 7.5) * DOT
		sun.hide()
		add_child(sun)
		dusk.show_behind_parent = true
		dusk.position = Vector2(6.5, 14.0) * DOT
		dusk.hide()
		add_child(dusk)
		custom_minimum_size = Vector2(13, 16) * DOT
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func() -> void:
			_over = true
			queue_redraw())
		mouse_exited.connect(func() -> void:
			_over = false
			queue_redraw())

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			accept_event()
			pressed.emit()

	func _bit(x: int, y: int, wide: int, high: int, color: Color) -> void:
		draw_rect(Rect2(Vector2(x, y) * DOT, Vector2(wide, high) * DOT), color.lightened(0.18) if _over else color)

	func _draw() -> void:
		_bit(1, 1, 11, 13, Color("2c180c"))
		_bit(1, 0, 10, 13, Color("6e4224"))
		_bit(1, 0, 2, 13, Color("4e2c16"))
		_bit(11, 1, 1, 12, Color("e8dcba"))
		_bit(3, 12, 8, 1, Color("e8dcba"))
		for x: int in [4, 9]:
			_bit(x, 2, 1, 1, Color("c89a50"))
			_bit(x, 9, 1, 1, Color("c89a50"))
		_bit(5, 5, 4, 2, Color("8a5a34"))
		if ribbon:
			_bit(8, 12, 2, 4, Color("d8b030"))
			_bit(8, 15, 1, 1, Color("f0d060"))