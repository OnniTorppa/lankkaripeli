extends CanvasLayer
## Vikaraportti: F8 tallentaa kuvan, kuvauksen ja pelin tilan omalle koneelle, jotta vian voi toistaa.
## Toimii kaikissa näkymissä. Peli pysähtyy kirjoittamisen ajaksi, eikä mikään siinä muutu.
## Ladataan aina pelin mukana (project.godot).

const Lang := preload("res://scripts/lang.gd")
const Battle := preload("res://scripts/battle.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Grid := preload("res://scripts/grid.gd")
const Prop := preload("res://scripts/prop.gd")
const Pause := preload("res://scripts/pause.gd")
const Settings := preload("res://scripts/settings.gd")
const Ui := preload("res://scripts/ui.gd")
const Unit := preload("res://scripts/unit.gd")

const KEEP := 30               # näin monta viimeistä tapahtumaa ja virhettä
const HEAVY: Array[String] = ["_reach", "_move_cost", "_roof_state"]   # lasketaan aina uudelleen

static var folder := "user://viat"

var _errors := Errors.new()
var _root := Control.new()
var _panel: Control
var _words: LineEdit
var _toast: Label
var _shown := 0                # viimeisin ilmoitus, vanhempi ei piilota uudempaa
var _speed := 1.0
var _held := false             # Esc-valikko oli jo pysäyttänyt pelin
var _image: Image
var _facts: Dictionary = {}


## Kerää pelin virheilmoitukset. Niitä voi tulla myös muista säikeistä.
class Errors extends Logger:
	var lines: Array[String] = []
	var _lock := Mutex.new()

	func _log_error(function: String, file: String, line: int, code: String, rationale: String, _editor: bool, _type: int, _traces: Array[ScriptBacktrace]) -> void:
		_lock.lock()
		lines.append(Lang.f("%s:%d %s: %s %s", [file, line, function, code, rationale]))
		if lines.size() > KEEP:
			lines.pop_front()
		_lock.unlock()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)
	OS.add_logger(_errors)
	# Ikkunan oma signaali tulee ennen näkymiä, joten mikään niistä ei ehdi niellä näppäintä.
	get_window().window_input.connect(_on_key)


func _exit_tree() -> void:
	OS.remove_logger(_errors)


func _on_key(event: InputEvent) -> void:
	if not (event is InputEventKey and event.pressed and not event.echo):
		return
	if _panel == null and event.physical_keycode == KEY_F8:
		open()
	elif _panel != null and event.physical_keycode == KEY_ESCAPE:
		Pause.spent = Engine.get_process_frames()   # sama painallus ei avaa tai sulje muuta
		close()


func is_open() -> bool:
	return _panel != null


## Kuva ja tila otetaan heti, ennen kuin mitään näytetään.
func open() -> void:
	var scene := get_tree().current_scene
	if _panel != null or scene == null:
		return
	_image = null
	if DisplayServer.get_name() != "headless":
		_image = get_window().get_texture().get_image()
	_facts = facts(scene)
	_speed = Engine.time_scale
	_held = get_tree().paused
	Pause.writing = true
	Engine.time_scale = 0.0   # pysäyttää myös ajastimet
	get_tree().paused = true
	if _toast != null:
		_toast.hide()
	var made := Ui.panel(_root, Lang.t("Vikaraportti"), 760, close)
	_panel = made[0]
	made[1].add_child(Ui.label(Lang.t("Mitä outoa näit? Kuvauksen voi jättää tyhjäksi. Kuva ja pelin tilanne tallentuvat vain tälle koneelle."), 18, Ui.PAPER, 700))
	_words = LineEdit.new()
	_words.max_length = 1000
	_words.add_theme_font_size_override("font_size", 20)
	_words.text_submitted.connect(func(_text: String) -> void: save())
	made[1].add_child(_words)
	made[1].add_child(Ui.row([Ui.button(Lang.t("Tallenna [Enter]"), save), Ui.button(Lang.t("Peru [Esc]"), close)]))
	_words.grab_focus()


func close() -> void:
	if _panel == null:
		return
	_panel.queue_free()
	_panel = null
	_image = null
	_facts = {}
	get_tree().paused = _held
	Pause.writing = false
	Engine.time_scale = _speed


func save() -> void:
	if _panel == null:
		return
	var words := _words.text.strip_edges()
	var place := _write(words)
	close()
	_say(Lang.f("Vika tallennettu\n%s", ProjectSettings.globalize_path(place)) if place != "" else Lang.t("Vian tallennus epäonnistui. Onko levyllä tilaa?"))


## Palauttaa kansion tai tyhjän, jos tallennus ei onnistunut.
func _write(words: String) -> String:
	var stamp: String = _facts["aika"].replace(":", "-").replace(" ", "_")
	var place := folder.path_join(stamp)
	var number := 2
	while DirAccess.dir_exists_absolute(place):
		place = folder.path_join(Lang.f("%s_%d", [stamp, number]))
		number += 1
	if DirAccess.make_dir_recursive_absolute(place) != OK:
		return ""
	_facts["kuvaus"] = words
	var fine := _store(place.path_join("tila.txt"), var_to_str(_facts)) and _store(place.path_join("kuvaus.txt"), _summary(words))
	if _image != null:
		fine = _image.save_png(place.path_join("kuva.png")) == OK and fine
	for path: String in [Campaign.save_path, Campaign.grave_path, Campaign.nemesis_path()]:
		if FileAccess.file_exists(path):
			fine = DirAccess.copy_absolute(path, place.path_join(path.get_file())) == OK and fine
	return place if fine else ""


func _store(path: String, text: String) -> bool:
	var file := FileAccess.open(path, FileAccess.WRITE)
	return file != null and file.store_string(text)


## Ihmisen luettava yhteenveto.
func _summary(words: String) -> String:
	var lines: Array[String] = [words if words != "" else Lang.t("(ei kuvausta)"), "",
		Lang.f("Aika: %s", _facts["aika"]), Lang.f("Versio: %s", _facts["versio"]), Lang.f("Näkymä: %s", _facts["nakyma"])]
	if _facts.has("taistelu"):
		lines.append(Lang.f("Kenttä: %s %d, vuoro %d", [_facts["map_kind"], _facts["map_seed"], _facts["taistelu"]["turn_number"]]))
		lines.append_array(["", Lang.t("Viimeiset tapahtumat:")])
		lines.append_array(_facts["loki"])
	lines.append_array(["", Lang.t("Virheilmoitukset:")])
	lines.append_array(_facts["virheet"] if not _facts["virheet"].is_empty() else [Lang.t("ei ole")])
	return Lang.join("\n", lines) + "\n"


func _say(text: String) -> void:
	if _toast == null:
		_toast = Ui.label("", 22, Ui.GOLD)
		_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_root.add_child(_toast)
		_toast.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM, Control.PRESET_MODE_MINSIZE, 200)
		_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_toast.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_toast.text = Lang.t(text)
	_toast.show()
	_shown += 1
	var mine := _shown
	await get_tree().create_timer(5.0, true, false, true).timeout
	if mine == _shown:
		_toast.hide()


# --- Tila ---

## Kaikki, mitä vian toistamiseen tarvitaan. Ei muuta peliä eikä käytä arvontoja.
func facts(scene: Node) -> Dictionary:
	var out := {
		"aika": Time.get_datetime_string_from_system(false, true),
		"versio": ProjectSettings.get_setting("application/config/version", "kehitys"),
		"nakyma": scene.scene_file_path,
		"tekstit": _texts(scene),
		"nopeus": Engine.time_scale,
		"asetukset": Settings.read(),
		"practice": plain(Battle.practice), "mission": plain(Battle.mission), "map_kind": Battle.map_kind, "map_seed": Battle.map_seed,
		"seikkailu": plain(Campaign.state),
		"virheet": _errors.lines.duplicate(),
	}
	if scene is Battle:
		var units: Array = _units(scene)
		out["alku"] = plain(scene.begun)
		out["teot"] = plain(scene.deeds)
		out["loki"] = scene._hud.history.duplicate()
		out["taistelu"] = _fields(scene, units)
		out["hahmot"] = units.map(func(unit: Unit) -> Dictionary: return _fields(unit, units))
		out["kentta"] = _ground(scene.grid)
	else:
		out["tila"] = _fields(scene, [])
	return out


## Kaikki hahmot, myös kaatuneet, joihin jokin kohta vielä viittaa. Muualla heihin viitataan järjestysnumerolla.
static func _units(battle: Node) -> Array:
	var out: Array = [battle.player]
	for unit: Unit in battle.enemies + battle.friends + battle._waiting:
		if not unit in out:
			out.append(unit)
	return out


## Skriptin omat muuttujat. Hahmon piilomuuttujat ovat vain ulkonäköä.
static func _fields(of: Object, units: Array) -> Dictionary:
	var out := {}
	for info: Dictionary in of.get_property_list():
		var key: String = info["name"]
		if not info["usage"] & PROPERTY_USAGE_SCRIPT_VARIABLE or key in HEAVY or (of is Unit and key.begins_with("_")):
			continue
		var value: Variant = of.get(key)
		if value is Object and not value is Unit and not value is RandomNumberGenerator:
			continue
		out[key] = plain(value, units)
	return out


## Sama tieto ilman olioita, jotta sen voi kirjoittaa tekstiksi ja lukea takaisin.
static func plain(value: Variant, units: Array = []) -> Variant:
	if value is Array:
		return Array(value).map(func(part: Variant) -> Variant: return plain(part, units))
	if value is Dictionary:
		var out := {}
		for key: Variant in value:
			out[plain(key, units)] = plain(value[key], units)
		return out
	if typeof(value) != TYPE_OBJECT:
		return null if value is Callable or value is Signal else value
	if not is_instance_valid(value):
		return null
	if value is RandomNumberGenerator:
		return {"seed": value.seed, "state": value.state}
	if value is Unit:
		return {"hahmo": units.find(value), "nimi": value.display_name}
	return null


static func _ground(grid: Grid) -> Dictionary:
	var out := {"size": grid.size, "ladders": grid.ladders.duplicate(), "hung": grid.hung.duplicate(), "deck": plain(grid.deck), "crop": plain(grid.crop)}
	for part: Array in [["props", grid.props], ["floors", grid.floors]]:
		var list := {}
		for c: Vector3i in part[1]:
			var prop: Prop = part[1][c]
			list[c] = [prop.kind, prop.level, prop.hp]
		out[part[0]] = list
	return out


## Näkyvät tekstit ja napit kertovat, mikä ikkuna on auki.
static func _texts(scene: Node) -> Array:
	var out := []
	for kind: String in ["Label", "Button"]:
		for part: Node in scene.find_children("*", kind, true, false):
			if part.is_visible_in_tree() and part.text != "":
				out.append(part.text)
	return out
