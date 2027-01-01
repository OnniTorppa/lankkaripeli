extends Node3D
## Äänet: tests/make_sounds.gd tekee tiedostot koodilla, tämä vain toistaa ne.
## Paikalliset äänet kuuluvat siitä suunnasta, jossa ne syntyvät, myös sumusta.

const Rules := preload("res://scripts/rules.gd")
const Settings := preload("res://scripts/settings.gd")
const LOUD := {"step": -20.0, "turn": -16.0, "miss": -10.0, "door": -10.0, "swing": -8.0, "reload": -8.0, "hit": -4.0, "quiet": -8.0, "explosion": 4.0, "wind": -26.0, "train": -18.0, "music": -18.0, "rumble": -14.0, "cash": -12.0,
	"battle1": -22.0, "battle2": -22.0, "battle3": -22.0, "battle_boss": -22.0}
const SONGS := ["battle1", "battle2", "battle3"]   # tavallisen taistelun kappaleet
const FADE := 2.0   # sekuntia
const HUSH := 0.001   # tästä häivytys alkaa ja tähän se päättyy, osuus täydestä

static var sounds := true
static var music := true
static var _known := false
static var _files := {}
static var _last_song := ""   # sama kappale ei soi kahdessa taistelussa peräkkäin
static var heard := false   # testi kuuntelee soittimia, vaikka muuten ollaan hiljaa

var _loop: AudioStreamPlayer
var _loop_id := ""
var _loop_extra := 0.0
var _loop_pitch := 1.0
var _song: AudioStreamPlayer   # taistelumusiikki tuulen tai junan päällä
var _song_id := ""


func _init() -> void:
	recall()


## Testeissä ja ilman ikkunaa ollaan hiljaa.
static func silent() -> bool:
	return Settings.locked() and not heard


static func recall() -> void:
	if _known:
		return
	_known = true
	if silent():
		return
	var data := Settings.read()
	sounds = Settings.flag(data, "sounds", true)
	music = Settings.flag(data, "music", true)


static func store() -> void:
	if not Settings.locked():
		Settings.write({"sounds": sounds, "music": music})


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


func play(id: String, at: Vector3, extra := 0.0) -> void:
	if silent() or not sounds or not is_inside_tree():
		return
	var node := AudioStreamPlayer3D.new()
	node.stream = file(id)
	node.volume_db = float(LOUD.get(id, 0.0)) + extra
	node.unit_size = 22.0
	node.max_db = 6.0
	node.panning_strength = 1.6
	node.pitch_scale = randf_range(0.94, 1.06)
	add_child(node)
	node.global_position = at
	node.finished.connect(node.queue_free)
	node.play()


## Taustalla jatkuva ääni: "wind", "train", "music" tai "" = hiljaisuus.
func loop(id: String, extra := 0.0, pitch := 1.0) -> void:
	_loop_id = id
	_loop_extra = extra
	_loop_pitch = pitch
	if _loop != null:
		_loop.queue_free()
		_loop = null
	if id == "" or silent() or not (music if id == "music" else sounds):
		return
	_loop = AudioStreamPlayer.new()
	_loop.stream = file(id)
	_loop.volume_db = float(LOUD.get(id, 0.0)) + extra
	_loop.pitch_scale = pitch
	add_child(_loop)
	_loop.play()


## Asetus vaihtui: taustaääni alkaa tai loppuu heti.
func refresh() -> void:
	store()
	loop(_loop_id, _loop_extra, _loop_pitch)
	_play_song(0.0)


## Uuden taistelun kappale. Arvonta ei käytä pelin satunnaislukuja, joten kentät ja siemenet eivät muutu.
static func pick_song(boss: bool) -> String:
	if boss:
		return "battle_boss"
	var luck := RandomNumberGenerator.new()
	luck.randomize()
	var free := SONGS.filter(func(id: String) -> bool: return id != _last_song)
	_last_song = free[luck.randi() % free.size()]
	return _last_song


## Taistelumusiikki alkaa tai "" = vaimenee pois.
func song(id: String) -> void:
	if id != _song_id:
		_song_id = id
		_play_song(FADE)


func _play_song(seconds: float) -> void:
	if _song != null:
		if seconds > 0.0:
			_fade(_song, HUSH, seconds).tween_callback(_song.queue_free)
		else:
			_song.queue_free()
		_song = null
	if _song_id == "" or silent() or not music or not is_inside_tree():
		return
	_song = AudioStreamPlayer.new()
	_song.stream = file(_song_id)
	add_child(_song)
	_song.set_meta("loud", db_to_linear(float(LOUD[_song_id])))
	_song.volume_linear = _song.get_meta("loud") * (HUSH if seconds > 0.0 else 1.0)
	_song.play()
	if seconds > 0.0:
		_fade(_song, 1.0, seconds)


## Häivytys kestää yhtä kauan, vaikka peli pyörisi nopeutettuna tai hidastettuna.
func _fade(node: AudioStreamPlayer, share: float, seconds: float) -> Tween:
	if node.has_meta("fade"):
		(node.get_meta("fade") as Tween).kill()
	var fade := node.create_tween().set_ignore_time_scale(true)
	fade.tween_property(node, "volume_linear", node.get_meta("loud") * share, seconds)
	node.set_meta("fade", fade)
	return fade
