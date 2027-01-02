extends RefCounted
## Koneen omat asetukset yhdessä tiedostossa: äänet ja koko näyttö. Seikkailun tallennus on erikseen.

static var path := "user://asetukset.json"


static func read() -> Dictionary:
	if not FileAccess.file_exists(path):
		return {}
	var reader := JSON.new()   # rikkinäisestä tiedostosta ei tule virheilmoitusta
	reader.parse(FileAccess.get_file_as_string(path))
	return reader.data if reader.data is Dictionary else {}


## Vain totuusarvo kelpaa. Käsin muokattu outo arvo tarkoittaa oletusta.
static func flag(data: Dictionary, key: String, normal: bool) -> bool:
	var value: Variant = data.get(key, normal)
	return value if value is bool else normal


## Muuttaa annetut kohdat ja säilyttää muut.
static func write(changes: Dictionary) -> void:
	var data := read()
	data.merge(changes, true)
	var file := FileAccess.open(path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(data))


## Testit eivät lue eivätkä muuta pelaajan asetuksia.
static func locked() -> bool:
	return DisplayServer.get_name() == "headless" or OS.get_cmdline_args().has("--script")


static var _wounds := -1   # näkyvätkö vammat ja arvet, -1 = ei vielä luettu


static func wounds() -> bool:
	if _wounds < 0:
		_wounds = int(locked() or flag(read(), "wounds", true))
	return _wounds == 1


static func set_wounds(on: bool) -> void:
	_wounds = int(on)
	if not locked():
		write({"wounds": on})
	(Engine.get_main_loop() as SceneTree).call_group("people", "show_hurt")
