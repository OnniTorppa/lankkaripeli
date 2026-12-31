extends RefCounted
## Kieli. Suomi on lähdekieli: koodissa, rules.jsonissa ja tallennuksissa on suomenkielinen teksti, ja se käännetään vasta näytettäessä.
## Uusi pelaaja aloittaa englanniksi.
## Käännökset: data/en.json. Puuttuva käännös näkyy suomeksi. Valittavat kielet: rules.json "languages".
## Käännöksessä {turn|turns} valitsee muodon edeltävän luvun mukaan.

const Settings := preload("res://scripts/settings.gd")
const PATH := "res://data/en.json"
const NAMES := {"fi": "Suomi", "en": "English"}
const FIRST := "en"   # kun kieltä ei ole valittu

static var current := ""             # "" = asetuksia ei ole vielä luettu
static var _words: Dictionary = {}   # suomi -> englanti
static var _low: Dictionary = {}     # samat pienillä kirjaimilla
static var _done: Dictionary = {}    # jo käännetyt
static var _made: Dictionary = {}    # näytetty teksti -> [suomeksi, osat], jotta kielen voi vaihtaa kesken pelin
static var _plural := RegEx.create_from_string("(-?\\d+(?:[.,]\\d+)?)([^\\d{}]*)\\{([^|{}]*)\\|([^{}]*)\\}")
static var _tail := RegEx.create_from_string("^(.*?\\S)((?: +(?:I{1,3}|\\d+|[12]k|\\(rikki\\)))+)$")


## Kielet, jotka voi valita. Yksi kieli = valintaa ei näytetä.
static func options() -> Array:
	var rules: Dictionary = load("res://scripts/rules.gd").all()
	return rules.get("languages", ["fi"])


static func english() -> bool:
	if current == "":
		use("fi" if Settings.locked() else str(Settings.read().get("language", FIRST)), false)   # testit ovat suomeksi
	return current == "en"


static func use(language: String, keep := true) -> void:
	var all := options()
	current = language if language in all and NAMES.has(language) else FIRST if FIRST in all else "fi"
	if current == "en" and _words.is_empty():
		_words = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		for text: String in _words:
			_low[text.to_lower()] = _words[text]
	if keep and not Settings.locked():
		Settings.write({"language": current})


## Seuraava kieli listasta.
static func switch() -> void:
	english()
	var all := options()
	use(all[(all.find(current) + 1) % all.size()])


## Yksi teksti näytettäväksi.
static func t(text: String) -> String:
	if not english() or text == "":
		return text
	if not _done.has(text):
		if _done.size() > 4000:
			_done.clear()
		_done[text] = _find(text)
		_note(_done[text], text, null)
	return _done[text]


## Teksti, jossa on muuttuvia osia: Lang.f("%s, %d ruutua", [nimi, matka]). Myös osat käännetään.
static func f(text: String, parts: Variant) -> String:
	if not english():
		return _note(text % parts, text, parts)
	var all: Array = parts if parts is Array else [parts]
	return _note(plural(t(text) % all.map(func(part: Variant) -> Variant: return t(part) if part is String else part)), text, parts)


static func _note(shown: String, text: String, parts: Variant) -> String:
	if _made.size() > 4000:
		_made.clear()
	_made[shown] = [text, parts]
	return shown


## Jo näytetty teksti valitulla kielellä. Tuntematon teksti jää ennalleen.
static func again(shown: String) -> String:
	if not _made.has(shown):
		return t(shown)
	var from: Array = _made[shown]
	if from[1] == null:
		return t(from[0])
	var parts: Array = from[1] if from[1] is Array else [from[1]]
	return f(from[0], parts.map(func(part: Variant) -> Variant: return again(part) if part is String and part != shown else part))


static func join(gap: String, parts: Array) -> String:
	return gap.join(parts.map(func(part: Variant) -> String: return t(str(part))))


static func plural(text: String) -> String:
	while "{" in text:
		var hit := _plural.search(text)
		if hit == null:
			break
		text = text.left(hit.get_start()) + hit.get_string(1) + hit.get_string(2) + hit.get_string(3 if hit.get_string(1) == "1" else 4) + text.substr(hit.get_end())
	return text


static func _find(text: String) -> String:
	var core := text.strip_edges()
	if core == "":
		return text
	var out := _word(core)
	if out == "":
		var parts := _tail.search(core)   # "Revolveri II", "Karaistunut 2", "Kangas 3"
		if parts != null and _word(parts.get_string(1)) != "":
			out = _word(parts.get_string(1)) + parts.get_string(2).replace("1k", "1h").replace("2k", "2h").replace("rikki", "broken")   # käsi = hand
		elif ", " in core:
			out = join(", ", Array(core.split(", ")))
		else:
			return text
	var at := text.find(core)
	return text.left(at) + out + text.substr(at + core.length())


## Sama sana toisessa kirjainkoossa: "revolveri" -> "revolver".
static func _word(core: String) -> String:
	if _words.has(core):
		return _words[core]
	var low := core.to_lower()
	if not _low.has(low):
		return ""
	if core == low:
		return _low[low].to_lower() if _low[low] != _low[low].to_upper() else _low[low]   # TNT pysyy isona
	return _low[low].to_upper() if core == core.to_upper() else _low[low]
