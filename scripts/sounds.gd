extends Node3D
## Äänet: tests/make_sounds.gd tekee tiedostot koodilla, tämä vain toistaa ne.
## Paikalliset äänet kuuluvat siitä suunnasta, jossa ne syntyvät, myös sumusta.

const Rules := preload("res://scripts/rules.gd")
const LOUD := {"step": -20.0, "turn": -16.0, "miss": -10.0, "swing": -8.0, "reload": -8.0, "hit": -4.0, "quiet": -8.0, "explosion": 4.0, "wind": -26.0, "train": -18.0, "music": -18.0, "whistle": -4.0}

static var path := "user://asetukset.json"
static var sounds := true
static var music := true
static var _known := false
static var _files := {}

var _loop: AudioStreamPlayer
var _loop_id := ""


func _init() -> void:
	recall()


## Testeissä ja ilman ikkunaa ollaan hiljaa.
static func silent() -> bool:
	return DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--script")


static func recall() -> void:
	if _known:
		return
	_known = true
	if silent() or not FileAccess.file_exists(path):
		return
	var data: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
	if data is Dictionary:
		sounds = _setting(data, "sounds")
		music = _setting(data, "music")


## Vain totuusarvo kelpaa. Käsin muokattu outo arvo tarkoittaa oletusta.
static func _setting(data: Dictionary, key: String) -> bool:
	var value: Variant = data.get(key, true)
	return value if value is bool else true


static func store() -> void:
	if silent():
		return
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify({"sounds": sounds, "music": music}))


static func file(id: String) -> AudioStream:
	if not _files.has(id):
		_files[id] = load("res://data/sounds/%s.res" % id)
	return _files[id]


## Mikä ääni aseesta kuuluu.
static func of_weapon(id: String) -> String:
	if Rules.mods(id).has("quiet"):
		return "quiet"
	for pair: Array in [["bow", "bow"], ["norsu", "elephant"], ["haulikko", "shotgun"], ["rifle", "rifle"], ["pistooli", "pistol"]]:
		if Rules.has_tag(id, pair[0]):
			return pair[1]
	return "shotgun" if Rules.weapon(id).has("cone_deg") else ("rifle" if Rules.weapon(id).get("class", "") == "two" else "revolver")


func play(id: String, at: Vector3) -> void:
	if silent() or not sounds or not is_inside_tree():
		return
	var node := AudioStreamPlayer3D.new()
	node.stream = file(id)
	node.volume_db = LOUD.get(id, 0.0)
	node.unit_size = 22.0
	node.max_db = 6.0
	node.panning_strength = 1.6
	node.pitch_scale = randf_range(0.94, 1.06)
	add_child(node)
	node.global_position = at
	node.finished.connect(node.queue_free)
	node.play()


## Taustalla jatkuva ääni: "wind", "train", "music" tai "" = hiljaisuus.
func loop(id: String, extra := 0.0) -> void:
	_loop_id = id
	if _loop != null:
		_loop.queue_free()
		_loop = null
	if id == "" or silent() or not (music if id == "music" else sounds):
		return
	_loop = AudioStreamPlayer.new()
	_loop.stream = file(id)
	_loop.volume_db = float(LOUD.get(id, 0.0)) + extra
	add_child(_loop)
	_loop.play()


## Asetus vaihtui: taustaääni alkaa tai loppuu heti.
func refresh() -> void:
	store()
	loop(_loop_id)
