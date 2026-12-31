extends RefCounted
## Päivän haaste: päivämäärä antaa siemenluvun, joten kaikilla on samana päivänä sama hahmo, aseet, kenttä ja viholliset.

const Lang := preload("res://scripts/lang.gd")
const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Maps := preload("res://scripts/maps.gd")
const Biomes := preload("res://scripts/biomes.gd")
const Pals := preload("res://scripts/pals.gd")
const Looks := preload("res://scripts/looks.gd")


# Perkit, joiden ase lukee vain tekstissä. Vihollisille niitä ei arvota.
const ONLY := {"kallo5": "pistooli", "juoksu": "sawnoff", "hiljainen": "bow", "murskaus": "heavy", "verenvuoto": "machete", "puukkosade": "knife"}


## Tietokoneen päivämäärä muodossa 2026-12-26.
static func today() -> String:
	return Time.get_date_string_from_system()


## Onko perkistä hyötyä jollakin näistä aseista.
static func suits(id: String, weapons: Array) -> bool:
	var foe: Variant = Rules.section("perks")[id].get("foe", true)
	var tag: String = ONLY.get(id, foe if foe is String else "")
	if tag in ["", "melee", "throw"]:
		return true   # lähitaisteluase ja TNT ovat aina mukana
	return weapons.any(func(gun: String) -> bool:
			var held := gun if gun != "" else "knife"   # tyhjä lähitaistelupaikka = puukot
			return not Rules.has_tag(held, tag.substr(1)) if tag.begins_with("!") else Rules.has_tag(held, tag))


## Tiedot muodossa Battle.practice. Sama päivä antaa aina saman tuloksen.
static func setup(date: String) -> Dictionary:
	var rules := Rules.section("daily")
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("länkkäripeli " + date)
	var pick := func(options: Array) -> Variant: return options[dice.randi_range(0, options.size() - 1)]
	var guns := func(kind: String) -> Array: return Rules.section("weapons").keys().filter(func(id: String) -> bool:
			return Rules.weapon(id).get("class", "") == kind and Rules.weapon(id).has("price"))
	var weapons: Array = []
	for kind: String in ["one", "two"]:
		weapons.append(Rules.roll_weapon(dice, pick.call(guns.call(kind)), int(rules["tier"])))
	var blade: String = Rules.roll_weapon(dice, pick.call(guns.call("melee")), 0)
	var perks: Array = []
	# Kaupankäynnin ja valmistuksen perkeistä ei olisi hyötyä yhdessä tehtävässä, eikä toisten aseiden perkeistä.
	var all: Array = Rules.section("perks").keys().filter(func(id: String) -> bool:
			return Rules.section("perks")[id]["tree"] in ["survival", "kill"] and suits(id, weapons + [blade]))
	for i in int(rules["perks"]):
		var open := all.filter(func(id: String) -> bool: return Campaign.is_open(id, perks))
		if not open.is_empty():
			perks.append(pick.call(open))
	var goals: Dictionary = Rules.section("objectives")
	var objective: String = pick.call(goals.keys().filter(func(id: String) -> bool: return id != "boss" and not goals[id].get("special", false)))
	var kinds: Array = goals[objective].get("kinds", Maps.KINDS)
	return {
		"daily": date, "objective": objective, "kind": pick.call(kinds), "seed": dice.randi_range(1, 99999),
		"biome": pick.call(Biomes.ALL.keys()), "difficulty": int(rules["skulls"]), "setting": "normal", "hour": float(dice.randi_range(7, 21)),
		"person": _dressed(Pals.roll(dice)["person"], date), "perks": perks, "weapons": weapons,
		"melee": "" if Rules.base(blade) == "knife" else blade, "tnt": 2, "bandages": 2, "kits": 0, "knives": 2 if Rules.base(blade) == "knife" else 0, "healed": 4,
		"items": {"smoke": 1, "fire": 1, "nail": 0, "ap": 0, "slug": 0, "plate": dice.randi_range(0, 1)},
	}


static func _dressed(person: Dictionary, date: String) -> Dictionary:
	person["look"] = Looks.roll_seed(hash(date), person["woman"])
	return person


## Yksi rivi tekstiä, jonka voi lähettää kaverille.
static func line(date: String, outcome: String, turns: int, kills: int, hp: int, max_hp: int, hits: int, shots: int) -> String:
	var day := date.split("-")
	return Lang.f("One Last Bounty, päivän haaste %d.%d.%s: %s, %d vuoroa, %d tappoa, HP %d/%d, osumat %d/%d", [int(day[2]), int(day[1]), day[0],
			{"win": "voitto", "death": "kuolema", "flee": "pako"}.get(outcome, Lang.t("epäonnistui")), turns, kills, maxi(0, hp), max_hp, hits, shots])
