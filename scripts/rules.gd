extends RefCounted
## Lukee sääntöjen luvut tiedostosta data/rules.json. Säädä lukuja siellä, ei koodissa.

const Lang := preload("res://scripts/lang.gd")
const PATH := "res://data/rules.json"

static var _data: Dictionary = {}
static var _tuned: Dictionary = {}   # parannetut aseet, lasketaan kerran


static func section(key: String) -> Dictionary:
	return all()[key]


static func all() -> Dictionary:
	if _data.is_empty():
		var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(PATH))
		assert(parsed is Dictionary, "rules.json on virheellinen")
		_data = parsed
	return _data


## Max HP: (perus + perkit ja varusteet) x kerroin, sitten vammojen vähennykset.
static func max_hp(base: int, effects: Dictionary, injuries: Array) -> int:
	var total := roundi((base + float(effects.get("max_hp", 0))) * (1.0 + float(effects.get("max_hp_part", 0.0))))
	for id: String in injuries:
		total += int(section("injuries")[id]["effects"].get("max_hp", 0))
	return maxi(10, total)


## Aseen luvut. Toinen samanlainen ase on tunnukseltaan esim. "revolver:2".
static func weapon(id: String) -> Dictionary:
	if not "~" in id and not broken(id):
		return section("weapons")[base(id)]
	if not _tuned.has(id):
		_tuned[id] = _tune(id)
	return _tuned[id]


## Aseen nimi ja kädet: 1k tai 2k, englanniksi 1h tai 2h (lang.gd). Lähitaisteluaseilla ei ole merkintää.
static func title(id: String) -> String:
	return weapon(id)["name"].trim_suffix(BROKEN) + {"one": "  1k", "two": "  2k"}.get(weapon(id).get("class", ""), "") + (BROKEN if broken(id) else "")


## Vihollisen pudottama ase on rikki: "rifle~1~hit=2!0". Korjatussa on nollan tilalla korjauksesta maksettu hinta (kohta 140).
const BROKEN := " (rikki)"


static func broken(id: String) -> bool:
	return mark(id) == "0"


static func mark(id: String) -> String:
	return id.get_slice(":", 0).get_slice("!", 1) if "!" in id else ""


static func with_mark(id: String, to: String) -> String:
	return plain(id) + ("!" + to if to != "" else "")


## Tunnus ilman toisen aseen numeroa ja korjausmerkintää.
static func plain(id: String) -> String:
	return id.get_slice(":", 0).get_slice("!", 0)


## Parannetun aseen luvut. Vaurio, vammat ja teräsluodit lisätään perkkien kanssa yhteen (unit.stats).
static func _tune(id: String) -> Dictionary:
	var out: Dictionary = section("weapons")[base(id)].duplicate(true)
	var m := mods(id)
	var rules := section("tiers")
	out["name"] += rules["names"][tier(id)]
	for mod: String in m:
		if section("mods")[mod].has("title"):
			out["name"] = section("mods")[mod]["title"]
	if broken(id):
		out["name"] += BROKEN
	if out.has("price"):
		out["price"] = float(out["price"]) * float(rules["price"][tier(id)])
	for pair: Array in [["capacity", "capacity"], ["cone", "cone_deg"], ["range", "optimal_range"], ["range", "range"], ["throw", "throw_range"]]:
		if m.has(pair[0]) and out.has(pair[1]):
			out[pair[1]] = float(out[pair[1]]) + float(m[pair[0]])
	out["hit"] = float(out.get("hit", 0)) + float(m.get("hit", 0))
	if m.has("balance"):
		if out.has("double_hit"):
			out["double_hit"] = float(out["double_hit"]) + m["balance"]
		else:
			out["hit"] = float(out["hit"]) + mini(m["balance"], 2)
	for key: String in ["crit_chance", "crit_chance_both", "throw_crit"]:
		if out.has(key):
			out[key] = float(out[key]) + m.get("crit", 0) / 100.0
	if m.has("breaker"):
		for key: String in ["prop_multiplier", "metal_multiplier"]:
			out[key] = float(out.get(key, 1)) * (1.0 + m["breaker"] / 100.0)
	return out


static func tier(id: String) -> int:
	return int(plain(id).get_slice("~", 1)) if "~" in id else 0


## Aseen parannukset: {"damage": 18, "hit": 1}.
static func mods(id: String) -> Dictionary:
	var out := {}
	for part in plain(id).split("~").slice(2):
		out[part.get_slice("=", 0)] = int(part.get_slice("=", 1))
	return out


static func make_id(kind: String, level: int, with: Dictionary) -> String:
	if level <= 0:
		return kind
	var out := "%s~%d" % [kind, level]
	for id: String in with:
		out += "~%s=%d" % [id, int(with[id])]
	return out


static func knife_id(knife: Dictionary) -> String:
	return make_id("knife", int(knife.get("tier", 0)), knife["mods"] if knife.get("mods") is Dictionary else {})


static func fits(mod: String, kind: String) -> bool:
	var rule: Dictionary = section("mods")[mod]
	var tags: Array = section("weapons")[kind]["tags"]
	if tags.any(func(tag: String) -> bool: return tag in rule["not"]):
		return false
	return "all" in rule["for"] or ("gun" in rule["for"] and not "melee" in tags) or tags.any(func(tag: String) -> bool: return tag in rule["for"])


## Lisää yhden arvotun parannuksen. Sama voi olla aseessa vain kerran.
static func add_mod(rng: RandomNumberGenerator, kind: String, with: Dictionary) -> Dictionary:
	var options: Array = section("mods").keys().filter(func(id: String) -> bool: return fits(id, kind) and not with.has(id))
	if options.is_empty():
		return with
	var id: String = options[rng.randi_range(0, options.size() - 1)]
	var limits: Array = section("mods")[id]["roll"]
	for tag: String in section("weapons")[kind]["tags"]:
		limits = section("mods")[id].get("limit", {}).get(tag, limits)
	var out := with.duplicate()
	out[id] = rng.randi_range(int(limits[0]), int(limits[1]))
	return out


## Uusi ase, jonka jokaisessa slotissa on arvottu parannus.
## Korkein aseen taso näillä pääkalloilla: taso II vasta vaikeissa tehtävissä (kohta 137).
static func most_tier(skulls: int) -> int:
	var rules := section("tiers")
	return 3 if skulls >= int(rules["late_skulls"]) else int(rules["early_max"])


## Sama ase enintään annetulla tasolla. Pomojen erikoisominaisuus jää pois.
static func lower(id: String, most: int) -> String:
	if tier(id) <= most and not mods(id).keys().any(func(mod: String) -> bool: return section("mods")[mod].get("unique", false)):
		return id
	most = mini(most, tier(id))
	var with := {}
	for mod: String in mods(id):
		if with.size() < most and not section("mods")[mod].get("unique", false):
			with[mod] = mods(id)[mod]
	return make_id(base(id), most, with)


static func roll_weapon(rng: RandomNumberGenerator, kind: String, level: int) -> String:
	var with := {}
	for i in level:
		with = add_mod(rng, kind, with)
	return make_id(kind, level, with)


static func mod_text(id: String) -> String:
	var parts: Array[String] = []
	var m := mods(id)
	for mod: String in m:
		var rule: Dictionary = section("mods")[mod]
		if rule.has("text"):
			parts.append(Lang.t(rule["text"]))
			continue
		parts.append(Lang.f("%s +%d%s%s", [rule["melee"] if rule.has("melee") and has_tag(id, "melee") else rule["name"], m[mod], "" if rule["unit"].begins_with("%") else " ", rule["unit"]]))
	return ", ".join(parts)


static func base(id: String) -> String:
	return plain(id).get_slice("~", 0)


static func has_tag(id: String, tag: String) -> bool:
	return tag in weapon(id).get("tags", [])


## Nimet ilman toistoa. Monitasoisen perkin tasot näkyvät numerona, tuntemattomat ohitetaan.
static func names(ids: Array, key: String) -> Array:
	var out: Array = []
	for id: String in ids:
		if section(key).has(id):
			var words: String = section(key)[id]["name"] + (" %d" % ids.count(id) if ids.count(id) > 1 else "")
			if not words in out:
				out.append(words)
	return out


static func unit(id: String) -> Dictionary:
	return section("units")[id]


## Eliittikentässä on puolet vihollisista ylöspäin pyöristettynä.
static func elite_count(count: int) -> int:
	return maxi(1, ceili(count * float(section("elite")["enemies"])))


## Etu- ja sukunimi samasta maasta. Maan osuus on "share".
static func roll_name(rng: RandomNumberGenerator, woman: bool) -> Array[String]:
	var lands: Array = section("social")["names"]
	var left := rng.randi_range(1, lands.reduce(func(sum: int, land: Dictionary) -> int: return sum + int(land["share"]), 0))
	for land: Dictionary in lands:
		left -= int(land["share"])
		if left <= 0:
			var firsts: Array = land["women" if woman else "men"]
			return [firsts[rng.randi_range(0, firsts.size() - 1)], land["last"][rng.randi_range(0, land["last"].size() - 1)]]
	return ["", ""]


## Kaikki nimet: "men", "women" tai "last".
static func all_names(kind: String) -> Array:
	return section("social")["names"].reduce(func(out: Array, land: Dictionary) -> Array: return out + land[kind], [])


## Nimen omanto: Virtanen -> Virtasen, Korpi -> Korven, Bob -> Bobin.
## Kuinka suuri osa hoidosta tehoaa: kylkivamma puolittaa sen.
static func mending(hurt: Array) -> float:
	return hurt.reduce(func(part: float, id: String) -> float: return part + float(section("injuries")[id]["effects"].get("mend", 0.0)), 1.0)


## Vamman vaikutus sanoina. Kahdella samalla vammalla voi olla oma tekstinsä.
static func injury_text(id: String, all: Array) -> String:
	var injury: Dictionary = section("injuries")[id]
	return injury["text_two"] if all.count(id) > 1 and injury.has("text_two") else injury["text"]


static func genitive(name: String) -> String:
	if name.ends_with("eau") or name.ends_with("Dubois"):   # loppu ei äänny
		return name + "'n"
	for pair: Array in [["nen", "sen"], ["mäki", "mäen"], ["joki", "joen"], ["korpi", "korven"], ["järvi", "järven"], ["niemi", "niemen"], ["lahti", "lahden"], ["saari", "saaren"], ["koski", "kosken"], ["salmi", "salmen"], ["lampi", "lammen"], ["kivi", "kiven"], ["vuori", "vuoren"], ["nurmi", "nurmen"], ["hirvi", "hirven"], ["lehto", "lehdon"], ["kallas", "kallaksen"]]:
		if name.to_lower().ends_with(pair[0]):
			var first := name[-pair[0].length()]
			return name.left(-pair[0].length()) + (pair[1].capitalize() if first != first.to_lower() else pair[1])
	return name + ("n" if name.right(1).to_lower() in ["a", "e", "i", "o", "u", "y", "ä", "ö", "å"] else "in")


# --- Raajat (kohta 184) ---

## Menetetyt ja puiset raajat järjestyksessä. part: "arm" tai "leg".
static func stumps(all: Array, part: String) -> Array:
	return all.filter(func(id: String) -> bool: return section("injuries")[id].get("only", "") == "limb" and section("injuries")[id]["limb"] == part)


## Puuttuvat raajat, joilla ei ole puista korviketta.
static func missing(all: Array, part: String) -> int:
	return all.count("kasi_pois" if part == "arm" else "jalka_pois")


## Mahtuuko vamma vielä: menetettyyn raajaan ei voi saada uutta vammaa.
static func fits_injury(id: String, all: Array) -> bool:
	var injury: Dictionary = section("injuries")[id]
	var most := int(injury["max"])
	if injury.has("limb"):
		most = mini(most, 2 - stumps(all, injury["limb"]).size())
	return injury.get("only", "") != "limb" and all.count(id) < most


## Vammat, jotka lääkäri tai lääkärinlaukku voi parantaa.
static func curable(all: Array) -> Array:
	return all.filter(func(id: String) -> bool: return section("injuries")[id].get("only", "") != "limb")


## Raaja lähtee, ja sen aiemmat vammat sen mukana. Palauttaa uuden vamman tunnuksen.
static func lose_limb(all: Array, part: String) -> String:
	for id: String in section("injuries"):
		if section("injuries")[id].get("limb", "") == part and section("injuries")[id].get("only", "") != "limb":
			all.erase(id)
	return "kasi_pois" if part == "arm" else "jalka_pois"
