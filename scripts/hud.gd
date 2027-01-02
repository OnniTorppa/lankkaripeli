extends CanvasLayer
## Käyttöliittymä. Napit lähettävät komennon, jonka battle.gd toteuttaa.
## Aseet näkyvät pelaajan omina malleina ja ammukset yksitellen, ilman laatikoita.

const Lang := preload("res://scripts/lang.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Unit := preload("res://scripts/unit.gd")
const Ui := preload("res://scripts/ui.gd")
const Rules := preload("res://scripts/rules.gd")
const Pictures := preload("res://scripts/pictures.gd")

signal command(id: String)

## Näppäinohje palstoittain: [[otsikko, [[näppäin, selitys, vain tehtävässä / vain harjoituksessa], ...]], ...]
const HELP: Array = [
	[["Taistelu", [["Vasen hiiri", "liiku tai ammu"], ["Oikea hiiri", "vihollisen tiedot tai peru"], ["1 ja 2", "yhden käden aseet"], ["3", "kahden käden ase"],
		["4", "lähitaistelu, uudelleen: seuraava puukko"], ["5", "dynamiitti ja muut heitettävät"], ["R", "lataa ase"], ["H", "vaihda tapaa tai viivettä"],
		["6", "side"], ["7", "lääkärinlaukku"], ["B", "sammuta itsesi, kun palat"], ["G", "tee tehtävän teko tai pakene"], ["M", "vihellä hevonen, kerran", true], ["U", "raahaa ruumista tai päästä irti"], ["Esc", "valikko: asetukset ja lopetus"], ["Välilyönti", "päätä vuoro"], ["", "pohjassa vihollisen vuorolla: 3x nopeus"]]]],
	[["Perkit", [["O", "Vartio"], ["V", "Hiipiminen päälle tai pois"], ["X", "Maihinmeno"], ["P", "Torjunta päälle tai pois"], ["K", "Heittokoukku"], ["Y", "Kädet ylös!"], ["J", "Kaksintaistelu"], ["L", "Läpäisevät luodit"]]],
		["Kamera ja näkymä", [["WASD, nuolet", "siirrä kameraa"], ["Q ja E", "käännä kameraa"], ["Rulla", "zoomaa"], ["C", "takaisin pelaajaan"], ["F", "katot näkyviin tai piiloon"], ["T", "kello +3 h, vain valaistus"], ["Nuoli ylhäällä", "suunta kohteeseen. Ilman matkaa: vihollinen on piilossa"]]],
		["Peli", [["F1", "tämä ohje"], ["Tab", "muistikirja", true], ["F2", "äänet päälle tai pois"], ["F8", "tallenna vikaraportti"], ["F5", "sama kenttä alusta", false], ["N", "uusi kenttä", false], ["F10", "päävalikko"], ["F11", "koko näyttö tai ikkuna"]]]],
]

const LOG_LINES := 7
const GOAL_TOP := 82.0
const HOME_TOP := 90.0
const INK := Color("20140c")
const Sundial := preload("res://scripts/sundial.gd")
const PAPER := Color("ffeccc")
const GOLD := Color("ffc861")

var _turn := Label.new()
var dial := Sundial.new()
var _status := Status.new()
var _shown_status: Array = []   # viimeksi piirretyt luvut, samoja ei piirretä uudelleen
var _hint := Label.new()
var _log := Label.new()
var _lines: Array[String] = []
var history: Array[String] = []   # pidempi loki vikaraporttia varten
var _slots: Dictionary = {}
var _guns := HBoxContainer.new()
var _buttons: Dictionary = {}
var _goal := Label.new()
var _arrow := Arrow.new()
var _root: Control
var _choice: Control
var _help: Control
var _end: Control
var _end_page := Callable()
var _guide := Label.new()
var _turn_words: Array = ["", -1]   # kielen vaihtoa varten
var in_mission := false   # tehtävässä ei voi arpoa uutta kenttää


## Kiinteät tekstit valitulla kielellä.
func relabel() -> void:
	_guide.text = Lang.t("Vasen hiiri: liiku / ammu   Oikea hiiri: peru\nEsc: valikko   F1: kaikki näppäimet")
	for id: String in _buttons:
		_buttons[id].text = Lang.again(_buttons[id].text)
	_buttons["end"].text = Lang.t("[Space] Päätä vuoro")
	_turn.text = _turn_text()
	_hint.text = Lang.again(_hint.text)
	for i in _lines.size():
		_lines[i] = Lang.again(_lines[i])
	_log.text = "\n".join(_lines)
	if _end != null:
		_draw_end()


func _ready() -> void:
	var root := Control.new()
	root.set_anchors_preset(Control.PRESET_FULL_RECT)
	root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(root)
	_root = root

	var help := _guide
	var top := HBoxContainer.new()
	top.add_theme_constant_override("separation", 16)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dial.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	top.add_child(dial)
	_add_label(top, _turn, 34, Control.PRESET_CENTER_TOP)
	root.add_child(top)
	top.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 8)
	top.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_add_label(root, _goal, 20, Control.PRESET_CENTER_TOP)
	_goal.offset_top = GOAL_TOP
	root.add_child(_arrow)
	_add_label(root, help, 17, Control.PRESET_TOP_LEFT)
	_add_label(root, _log, 17, Control.PRESET_TOP_RIGHT)
	_add_label(root, _hint, 22, Control.PRESET_CENTER_BOTTOM)
	_hint.offset_top -= 110
	_hint.offset_bottom -= 110
	root.add_child(_status)
	_status.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT, Control.PRESET_MODE_MINSIZE, 24)
	_status.grow_vertical = Control.GROW_DIRECTION_BEGIN

	_guns.add_theme_constant_override("separation", 18)
	_guns.alignment = BoxContainer.ALIGNMENT_END
	# Rivittyy, jos perkkejä on monta.
	var bar := HFlowContainer.new()
	bar.custom_minimum_size.x = 1120
	bar.add_theme_constant_override("h_separation", 24)
	bar.alignment = FlowContainer.ALIGNMENT_END
	for id: String in ["act", "swap", "horse", "drag", "douse", "kit", "sneak", "prone", "parry", "hook", "hands", "duel", "ap", "watch", "alt", "reload", "end"]:
		var button := Button.new()
		button.pressed.connect(func() -> void: command.emit(id))
		Style.free_style(button)
		bar.add_child(button)
		_buttons[id] = button
	relabel()
	_buttons["act"].hide()
	_buttons["act"].add_theme_color_override("font_color", GOLD)

	var corner := VBoxContainer.new()
	corner.add_theme_constant_override("separation", 8)
	for row: Control in [_guns, bar, corner]:
		row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# Näkyy kellon alla, kun tehtävä on suoritettu (kohdat 127 ja 156).
	var home := Ui.button("Palaa kaupunkiin", func() -> void: command.emit("return"), true, 22)
	home.add_theme_color_override("font_color", GOLD)
	root.add_child(home)
	home.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	home.offset_top = HOME_TOP
	home.offset_bottom = HOME_TOP
	home.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_buttons["return"] = home
	home.visibility_changed.connect(_place_goal)
	home.hide()
	corner.add_child(_guns)
	corner.add_child(bar)
	root.add_child(corner)
	corner.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_MINSIZE, 24)
	corner.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	corner.grow_vertical = Control.GROW_DIRECTION_BEGIN


## Pelaajan aseet: [[näppäin, tunnus], ...]. Mallit kuvataan kerran. guns: tunnus -> voxelit.
func set_slots(arsenal: Array, guns: Dictionary) -> void:
	for old: Node in _slots.values():   # hahmo vaihtui: edellisen aseet pois
		_guns.remove_child(old)
		old.queue_free()
	_slots.clear()
	for slot: Array in arsenal:
		var id: String = slot[1]
		var wide: bool = Rules.weapon(id)["class"] == "two"
		var node := WeaponSlot.new(id, slot[0], 135 if wide else (112 if Rules.base(id) == "pistol" else 96))
		node.pressed.connect(func() -> void: command.emit(id))
		_guns.add_child(node)
		_slots[id] = node
		if DisplayServer.get_name() != "headless":
			node.show_model(guns[Rules.base(id)])


## Eliittikentän nimi ja veriset pääkallot taistelun alussa.
func show_elite(skulls: int) -> void:
	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var title := Label.new()
	_add_label(box, title, 40, Control.PRESET_CENTER_TOP)
	title.text = Lang.t("Eliittikenttä")
	title.modulate = Color("ff6a5a")
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var row := preload("res://scripts/ui.gd").Skulls.new(skulls, 7.0, true)
	row.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(row)
	_root.add_child(box)
	box.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE)
	box.offset_top += 170
	box.offset_bottom += 170
	var fade := box.create_tween()
	fade.tween_interval(3.0)
	fade.tween_property(box, "modulate:a", 0.0, 0.8)
	fade.tween_callback(box.queue_free)


## who: kahden pelaajan pelissä vuorossa olevan hahmon nimi.
func show_turn(title: String, color: Color, number := -1, who := "") -> void:
	_turn_words = [title, number] if who == "" else [title, number, who]
	_turn.text = _turn_text()
	_turn.modulate = color


## ammo: tunnus -> [jäljellä, enintään].
func show_guns(ammo: Dictionary, enabled: Dictionary, selected: String) -> void:
	for id: String in _slots:
		_slots[id].show_state(ammo.get(id, []), enabled.get(id, false), id == selected)


func show_buttons(texts: Dictionary, enabled: Dictionary) -> void:
	for id: String in _buttons:
		if texts.has(id):
			_buttons[id].text = Lang.t(texts[id])
			_buttons[id].visible = texts[id] != ""
		_buttons[id].disabled = not enabled.get(id, false)


func _turn_text() -> String:
	if _turn_words.size() > 2:
		return Lang.f(_turn_words[0], _turn_words.slice(1))
	return Lang.f(_turn_words[0], _turn_words[1]) if _turn_words[1] >= 0 else Lang.t(_turn_words[0])


## Tyhjä teksti piilottaa napin.
func show_action(text: String) -> void:
	_buttons["act"].text = Lang.t(text)
	_buttons["act"].visible = text != ""


## angle: suunta kohteeseen ruudulla, null = ei nuolta.
func show_goal(text: String, angle: Variant = null) -> void:
	_goal.text = Lang.t(text)
	_arrow.visible = angle != null
	if angle != null:
		_arrow.rotation = angle
	_place_goal()


## Tavoite ja nuoli väistävät Palaa kaupunkiin -nappia sen alle.
func _place_goal() -> void:
	var home: Button = _buttons["return"]
	_goal.offset_top = HOME_TOP + home.get_combined_minimum_size().y + 6.0 if home.visible else GOAL_TOP
	_arrow.position = Vector2(_root.size.x / 2.0, _goal.offset_top + 46 + 27 * _goal.text.split("\n").size())


## Taistelun loppu. page palauttaa [otsikko, teksti, [[teksti, toiminto], ...]] valitulla kielellä.
func show_end(page: Callable) -> void:
	_goal.hide()
	_arrow.hide()
	close_choice()
	if help_open():
		toggle_help()
	_end_page = page
	_draw_end()


func _draw_end() -> void:
	if _end != null:
		_end.queue_free()
	var words: Array = _end_page.call()
	var made := Ui.panel(_root, words[0], 560)
	_end = made[0]
	made[1].add_child(Ui.label(words[1], 22, PAPER, 500))
	for b: Array in words[2]:
		made[1].add_child(Ui.button(b[0], b[1], true, 22))


## Ikkuna, jonka voi sulkea klikkaamalla sen viereen, Escillä tai raksista.
func show_choice(title: String, text: String, buttons: Array) -> void:
	close_choice()
	var made := Ui.panel(_root, title, 520, close_choice)
	_choice = made[0]
	_choice.gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			close_choice())
	made[1].add_child(Ui.label(text, 20, PAPER, 470))
	for b: Array in buttons:
		made[1].add_child(Ui.button(b[0], b[1], true, 20))


func close_choice() -> bool:
	if _choice == null:
		return false
	_choice.queue_free()
	_choice = null
	return true


func help_open() -> bool:
	return _help != null


func add_window(window: Control) -> void:
	_root.add_child(window)


## F1: kaikki näppäimet yhdellä ruudulla. Uusi painallus, Esc tai klikkaus piilottaa.
func toggle_help() -> void:
	if _help != null:
		_help.queue_free()
		_help = null
		return
	_help = guide(_root, in_mission, toggle_help)


## Näppäinohjeen ikkuna, myös Esc-valikossa. shut = mitä sulkeminen tekee.
static func guide(root: Control, mission: bool, shut: Callable) -> Control:
	var made := Ui.panel(root, Lang.t("Näppäimet"), 1080, shut)
	made[0].gui_input.connect(func(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed:
			shut.call())
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 44)
	made[1].add_child(columns)
	for part: Array in HELP:
		var column := VBoxContainer.new()
		column.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		columns.add_child(column)
		for group: Array in part:
			column.add_child(Ui.label(group[0], 21, GOLD))
			var table := GridContainer.new()
			table.columns = 2
			table.add_theme_constant_override("h_separation", 16)
			table.add_theme_constant_override("v_separation", 1)
			column.add_child(table)
			for row: Array in group[1]:
				if row.size() > 2 and mission != row[2]:
					continue
				table.add_child(Ui.label(row[0], 17, Color("e0b878")))
				table.add_child(Ui.label(row[1], 17, PAPER))
	made[1].add_child(Ui.label(Lang.t("F1 tai Esc sulkee ohjeen. Perkkien näppäimet toimivat, kun sinulla on perkki."), 17, PAPER))
	return made[0]


func show_status(unit: Unit, max_actions: int) -> void:
	var now := [unit.display_name, unit.hp, unit.max_hp, unit.actions, max_actions, Lang.current]
	if now == _shown_status:
		return
	_shown_status = now
	_status.unit_name = unit.display_name
	_status.hp = unit.hp
	_status.max_hp = unit.max_hp
	_status.actions = maxi(unit.actions, 0)
	_status.max_actions = max_actions
	_status.queue_redraw()


func show_hint(text: String) -> void:
	_hint.text = Lang.t(text)


func add_log(line: String) -> void:
	_lines.append(line)
	history.append(line)
	if history.size() > 30:
		history.pop_front()
	if _lines.size() > LOG_LINES:
		_lines.pop_front()
	_log.text = Lang.join("\n", _lines)


func _add_label(root: Control, label: Label, font_size: int, preset: Control.LayoutPreset) -> void:
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_outline_color", INK)
	label.add_theme_constant_override("outline_size", 8)
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(label)
	label.set_anchors_and_offsets_preset(preset, Control.PRESET_MODE_MINSIZE, 24)
	if preset in [Control.PRESET_CENTER_TOP, Control.PRESET_CENTER_BOTTOM]:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	if preset == Control.PRESET_TOP_RIGHT:
		label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		label.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	if preset == Control.PRESET_CENTER_BOTTOM:
		label.grow_vertical = Control.GROW_DIRECTION_BEGIN


## Yhteiset piirtoapurit.
class Style:
	static func free_style(button: Button) -> void:
		button.focus_mode = Control.FOCUS_NONE
		for state: String in ["normal", "hover", "pressed", "disabled", "hover_pressed", "focus"]:
			button.add_theme_stylebox_override(state, StyleBoxEmpty.new())
		button.add_theme_font_size_override("font_size", 20)
		button.add_theme_constant_override("outline_size", 8)
		button.add_theme_color_override("font_outline_color", INK)
		button.add_theme_color_override("font_color", PAPER)
		button.add_theme_color_override("font_hover_color", GOLD)
		button.add_theme_color_override("font_pressed_color", GOLD)
		button.add_theme_color_override("font_disabled_color", Color("94826c"))


	static func write(on: Control, at: Vector2, words: String, size: int, color: Color) -> void:
		var text := Lang.t(words)
		var font := on.get_theme_default_font()
		on.draw_string_outline(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, 8, INK)
		on.draw_string(font, at, text, HORIZONTAL_ALIGNMENT_LEFT, -1, size, color)


## Pelaajan nimi, HP-palkki ja jäljellä olevat toiminnot.
class Status extends Control:
	var unit_name := ""
	var hp := 0
	var max_hp := 1
	var actions := 0
	var max_actions := 2

	func _init() -> void:
		custom_minimum_size = Vector2(340, 96)
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var part := float(hp) / max_hp
		Style.write(self, Vector2(0, 24), Lang.f("%s   %d / %d", [unit_name, hp, max_hp]), 24, PAPER)
		draw_rect(Rect2(0, 36, 320, 20), INK)
		draw_rect(Rect2(3, 39, 314, 14), Color("4a382a"))
		draw_rect(Rect2(3, 39, 314 * part, 14), Unit.hp_color(part))
		draw_rect(Rect2(3, 39, 314 * part, 4), Unit.hp_color(part).lightened(0.3))
		for i in range(1, 4):
			draw_rect(Rect2(3 + 314 * i / 4.0, 39, 2, 14), INK)
		Style.write(self, Vector2(0, 88), Lang.t("Toiminnot"), 20, PAPER)
		for i in max_actions:
			var center := Vector2(122 + i * 32, 81)
			draw_circle(center, 12, INK)
			draw_circle(center, 9, GOLD if i < actions else Color("4a382a"))


## Nuoli kohti tehtävän kohdetta.
class Arrow extends Control:
	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_colored_polygon(PackedVector2Array([Vector2(17, 0), Vector2(-11, -12), Vector2(-5, 0), Vector2(-11, 12)]), INK)
		draw_colored_polygon(PackedVector2Array([Vector2(13, 0), Vector2(-7, -8), Vector2(-2, 0), Vector2(-7, 8)]), GOLD)


## Yksi ase: malli, näppäin ja ammukset.
class WeaponSlot extends Button:
	const PICTURE_HEIGHT := 36

	var id: String
	var _key: String
	var _picture := TextureRect.new()
	var _ammo: Array = []
	var _selected := false

	func _init(weapon: String, key: String, width: float) -> void:
		id = weapon
		_key = key
		custom_minimum_size = Vector2(width, PICTURE_HEIGHT + 28)
		Style.free_style(self)
		_picture.size = Vector2(width, PICTURE_HEIGHT)
		_picture.pivot_offset = _picture.size / 2.0
		_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		_picture.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(_picture)
		mouse_entered.connect(_refresh)
		mouse_exited.connect(_refresh)

	func show_model(voxels: Dictionary) -> void:
		var view := SubViewport.new()
		view.size = Vector2i(_picture.size) * 4
		add_child(view)
		Pictures.fill(view, voxels, Pictures.CORNER if id == "bandage" else Pictures.SIDE)
		_picture.texture = view.get_texture()

	func show_state(ammo: Array, enabled: bool, selected: bool) -> void:
		if not ammo.is_empty():
			_ammo = ammo
		disabled = not enabled
		_selected = selected
		_refresh()

	func _refresh() -> void:
		var bright := _selected or (is_hovered() and not disabled)
		_picture.scale = Vector2.ONE * (1.12 if bright else 1.0)
		_picture.modulate = Color(1.3, 1.25, 1.15) if bright else (Color(0.5, 0.47, 0.45, 0.75) if disabled else Color.WHITE)
		queue_redraw()

	func _draw() -> void:
		var y := PICTURE_HEIGHT + 7.0
		Style.write(self, Vector2(0, y + 15), _key, 16, GOLD if _selected else Color("c9ab84"))
		if _ammo.is_empty():
			return
		var step: float = _look()[0].x + (4.0 if _ammo[1] < 7 else 2.0)
		for i: int in _ammo[1]:
			_draw_round(Vector2(16 + i * step, y), i < _ammo[0])
		Style.write(self, Vector2(20 + _ammo[1] * step, y + 15), str(_ammo[0]) if _ammo.size() < 3 else "%d/%d" % [_ammo[0], _ammo[2]], 16, PAPER if _ammo[0] > 0 else Color("e0604a"))

	## Panoksen kuva: koko, väri, päädyn väri ja päädyn korkeus (negatiivinen = alareuna).
	func _look() -> Array:
		match Rules.base(id):
			"shotgun", "sawnoff": return [Vector2(8, 14), Color("b83a2a"), Color("d9a83c"), -4.0]
			"trap": return [Vector2(6, 14), Color("8a5c34"), Color("efe6cf"), 3.0]
			"bandage": return [Vector2(8, 13), Color("efe6cf"), Color("c0392b"), 4.0]
			"tnt": return [Vector2(6, 14), Color("b8321f"), Color("efe6cf"), 3.0]
			"pistol": return [Vector2(4, 11), Color("d9a83c"), Color("a5683c"), 4.0]
			"rifle": return [Vector2(5, 17), Color("d9a83c"), Color("a5683c"), 6.0]
			"elephant": return [Vector2(10, 17), Color("d9a83c"), Color("8d939c"), 7.0]
			"bow": return [Vector2(3, 17), Color("c9a66a"), Color("8d939c"), 4.0]
			"knife": return [Vector2(5, 15), Color("b4bac2"), Color("6b3f22"), -5.0]
		return [Vector2(5, 14), Color("d9a83c"), Color("a5683c"), 5.0]

	## Käytetystä panoksesta jää tumma paikka.
	func _draw_round(at: Vector2, full: bool) -> void:
		var look := _look()
		var size: Vector2 = look[0]
		draw_rect(Rect2(at - Vector2(1.5, 1.5), size + Vector2(3, 3)), INK if full else Color(INK, 0.55))
		if not full:
			return
		draw_rect(Rect2(at, size), look[1])
		# Luodin kärki, hylsyn kanta tai sytytyslangan pää.
		var part: float = look[3]
		draw_rect(Rect2(at if part > 0.0 else at + Vector2(0, size.y + part), Vector2(size.x, absf(part))), look[2])
		draw_rect(Rect2(at, Vector2(1, size.y)), Color(1, 1, 1, 0.25))
