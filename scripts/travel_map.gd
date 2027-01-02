extends Control
## Kartta: tehtävät kaupungin ympärillä. Klikkaus valitsee, "Matkusta" lähtee.

const Lang := preload("res://scripts/lang.gd")
const Ui := preload("res://scripts/ui.gd")
const Biomes := preload("res://scripts/biomes.gd")
const Maps := preload("res://scripts/maps.gd")
const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")

signal chosen(mission: Dictionary)
signal closed
signal retired

const LINE := Color("5a3a22")
const HOURS := {6: "aamu", 9: "päivä", 17: "ilta", 21: "yö"}

var _missions: Array
var _selected := -1
var _details := VBoxContainer.new()


func _init(missions: Array) -> void:
	_missions = missions
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	for i in _missions.size():
		var button := Ui.button(_missions[i]["place"], select.bind(i), true, 19)
		add_child(button)
		var at := _spot(_missions[i])
		button.position = at + Vector2(-70, 26)
		var skulls := Ui.Skulls.new(int(_missions[i]["difficulty"]), 2.0, Campaign.elite_of(_missions[i]))
		var plate := PanelContainer.new()   # tumma pohja, jotta kallot erottuvat paperista
		plate.add_theme_stylebox_override("panel", Ui.box(Color(0.16, 0.1, 0.06, 0.9), LINE, 1, 4))
		plate.mouse_filter = Control.MOUSE_FILTER_IGNORE
		plate.add_child(skulls)
		add_child(plate)
		plate.position = at + Vector2(-47, -44)
	var side := PanelContainer.new()
	side.add_theme_stylebox_override("panel", Ui.box(Color(0.16, 0.1, 0.06, 0.95), Color("a87a44"), 4, 22))
	side.set_anchors_and_offsets_preset(Control.PRESET_RIGHT_WIDE)
	side.offset_left = -390
	add_child(side)
	_details.add_theme_constant_override("separation", 12)
	side.add_child(_details)
	select(-1)


func _area() -> Rect2:
	return Rect2(40, 40, get_viewport_rect().size.x - 470, get_viewport_rect().size.y - 80)


func _spot(mission: Dictionary) -> Vector2:
	return _area().position + _area().size * Vector2(mission["x"], mission["y"])


static func time_of_day(hour: int) -> String:
	var out := Lang.t("yö")
	for h: int in HOURS:
		if hour >= h:
			out = HOURS[h]
	return out


func select(i: int) -> void:
	_selected = i
	for child in _details.get_children():
		child.queue_free()
	var head := Ui.label(Lang.t("Kartta"), 32, Ui.GOLD)
	head.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_details.add_child(Ui.row([head, Ui.Cross.new(func() -> void: closed.emit())]))
	if i < 0:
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
		var foe: Dictionary = Campaign.rival(m["boss"]) if m["objective"] == "nemesis" else {}
		_details.add_child(Ui.label(m["place"], 28))
		if m.get("series", "") != "":
			var boss: Dictionary = Rules.section("bosses")[m["series"]]
			_details.add_child(Ui.label(boss["name"] if m["objective"] == "boss" else Lang.f("%s: tehtävä %d / %d", [boss["name"], int(Campaign.state["story"][m["series"]]["done"]) + 1, Campaign.story_length()]), 19, Color("ff9a70"), 330))
		elif m.has("rival"):
			_details.add_child(Ui.label(Lang.f("Pääpomo %s: tehtävä %d / %d", [m["rival"], Campaign.branch_done() + 1, Campaign.branch_length() - 1]), 19, Color("ff9a70"), 330))
		elif not foe.is_empty():
			_details.add_child(Ui.label(Lang.f("Hän on %s. Uhrit: %s", [Campaign.rank(foe), Campaign.shorten(foe["victims"], 2)]), 19, Color("ff9a70"), 330))
			_details.add_child(Ui.label(Lang.f("Kantaa: %s%s", [Campaign.names_of([foe["gun"]] + ([foe["melee"]] if foe.get("melee", "") != "" else [])), Lang.f(". Karannut %d", int(foe["escapes"])) if int(foe["escapes"]) > 0 else ""]), 19, Ui.PAPER, 330))
			var stored := Campaign.stored_guns(foe)
			if not stored.is_empty():
				_details.add_child(Ui.label(Lang.f("Varastossa: %s", Campaign.names_of(stored, 3)), 19, Ui.PAPER, 330))
		else:
			_details.add_child(Ui.label(Lang.t("Sivutehtävä"), 19, Ui.FADED.lightened(0.2)))
		_details.add_child(Ui.label(Lang.f("%s, %s", [Maps.NAMES[m["kind"]], Biomes.of(m["biome"])["name"].to_lower()]), 20, Ui.FADED.lightened(0.3)))
		_details.add_child(Ui.label(Campaign.goal_text(m), 22, Ui.PAPER, 330))
		if Campaign.parts_of_mission(m) > 1:
			_details.add_child(Ui.label(Lang.f("%d osaa: %s", [Campaign.parts_of_mission(m), "ensin kanjonin silta" if m["way"] == "canyon" else "ensin luolan suu ja luola"]), 19, Ui.GOLD, 330))
		_details.add_child(Ui.Skulls.new(int(m["difficulty"]), 4.0, Campaign.elite_of(m)))
		if Campaign.elite_of(m):
			_details.add_child(Ui.label(Lang.t("Eliittikenttä"), 19, Color("ff6a5a")))
		_details.add_child(Ui.label(Campaign.enemy_text(m), 20, Color("ff9a70")))
		_details.add_child(Ui.label(Lang.f("Kokemus: %d XP", Campaign.mission_xp(int(m["difficulty"]))), 20))
		_details.add_child(Ui.label(Lang.f("Palkkio: %d $", Campaign.reward_of(m)), 22, Ui.GOLD))
		var dark := Campaign.is_night(float(m["hour"]))
		_details.add_child(Ui.label(Lang.f("Aika: %s, klo %d%s", [time_of_day(int(m["hour"])), int(m["hour"]), Lang.f(". Näkyvyys %d ruutua", int(Rules.section("alert")["night_sight"])) if dark else ""]), 20))
		var sky := Campaign.weather_of(m)
		if sky != "":
			_details.add_child(Ui.label(Lang.f("%s: %s", [Rules.section("weather")[sky]["name"], Rules.section("weather")[sky]["text"]]), 19, Color("9fc8e8"), 330))
		var dare := Campaign.challenge_of(m)
		if dare != "":
			_details.add_child(Ui.label(Lang.f("Haaste, +50 %% rahaa: %s", Rules.section("challenges")[dare]["text"].to_lower()), 19, Ui.GOLD, 330))
		_details.add_child(Ui.button(Lang.t("Matkusta"), func() -> void: chosen.emit(m), true, 24))

	queue_redraw()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color("3a2a1c"))
	var area := _area()
	draw_rect(area.grow(10), LINE)
	draw_rect(area, Color("dcc292"))
	var rng := RandomNumberGenerator.new()
	rng.seed = 4
	for i in 160:   # paperin läikät
		draw_rect(Rect2(area.position + area.size * Vector2(rng.randf() * 0.97, rng.randf() * 0.97), Vector2(12, 12) * rng.randi_range(1, 3)),
				Color(0.55, 0.38, 0.2, 0.07))
	var town := area.position + area.size * Vector2(0.5, 0.47)
	for i in _missions.size():
		var at := _spot(_missions[i])
		var steps := 22
		for s in range(1, steps - 1, 2):   # katkoviiva
			var a := town.lerp(at, float(s) / steps) + Vector2(0, sin(s * 0.5 + i) * 7)
			var b := town.lerp(at, float(s + 1) / steps) + Vector2(0, sin((s + 1) * 0.5 + i) * 7)
			draw_line(a, b, Color("b8432e") if i == _selected else LINE, 5 if i == _selected else 3)
		_draw_land(at, _missions[i]["biome"], i)
		draw_circle(at, 15, Color("ffc861") if i == _selected else Color("b8432e"))
		draw_arc(at, 15, 0, TAU, 24, LINE, 3)
	for i in 5:   # kaupungin talot
		var at := town + Vector2((i - 2) * 27, 8 if i % 2 else -6)
		draw_rect(Rect2(at - Vector2(11, 14), Vector2(22, 24)), Color("9c5f3c"))
		draw_colored_polygon(PackedVector2Array([at + Vector2(-14, -14), at + Vector2(14, -14), at + Vector2(0, -28)]), LINE)
	draw_string(get_theme_default_font(), town + Vector2(-62, 50), Lang.t("Pölylaakso"), HORIZONTAL_ALIGNMENT_LEFT, -1, 26, LINE)


## Maaston merkit tehtävän ympärillä.
func _draw_land(at: Vector2, biome: String, salt: int) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = salt + 9
	for i in 9:
		var p := at + Vector2.from_angle(i * TAU / 9.0) * rng.randf_range(52, 96) * Vector2(1.35, 0.75)
		match biome:
			"vuoristo", "punakallio":
				var color := Color("8f8574") if biome == "vuoristo" else Color("b06a44")
				draw_colored_polygon(PackedVector2Array([p + Vector2(-20, 13), p + Vector2(20, 13), p + Vector2(2, -20)]), color)
				draw_colored_polygon(PackedVector2Array([p + Vector2(-5, -8), p + Vector2(8, -8), p + Vector2(2, -20)]), color.lightened(0.45))
			"preeria":
				draw_rect(Rect2(p + Vector2(-2, 0), Vector2(5, 11)), LINE)
				draw_circle(p + Vector2(0, -6), 11, Color("7f8f45"))
			_:
				draw_rect(Rect2(p + Vector2(-3, -14), Vector2(7, 28)), Color("6f8f4c"))
				draw_rect(Rect2(p + Vector2(-11, -6), Vector2(8, 5)), Color("6f8f4c"))
				draw_rect(Rect2(p + Vector2(4, -2), Vector2(8, 5)), Color("6f8f4c"))
