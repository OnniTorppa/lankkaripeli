extends RefCounted
## Päivän haaste: päivämäärä antaa siemenluvun, joten kaikilla on samana päivänä sama hahmo, aseet, kenttä ja viholliset.

const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Maps := preload("res://scripts/maps.gd")
const Biomes := preload("res://scripts/biomes.gd")
const Pals := preload("res://scripts/pals.gd")


## Tietokoneen päivämäärä muodossa 2026-12-26.
static func today() -> String:
	return Time.get_date_string_from_system()


## Tiedot muodossa Battle.practice. Sama päivä antaa aina saman tuloksen.
static func setup(date: String) -> Dictionary:
	var rules := Rules.section("daily")
	var dice := RandomNumberGenerator.new()
	dice.seed = hash("länkkäripeli " + date)
	var pick := func(options: Array) -> Variant: return options[dice.randi_range(0, options.size() - 1)]
	var perks: Array = []
	# Kaupankäynnin ja valmistuksen perkeistä ei olisi hyötyä yhdessä tehtävässä.
	var all: Array = Rules.section("perks").keys().filter(func(id: String) -> bool: return Rules.section("perks")[id]["tree"] in ["survival", "kill"])
	for i in int(rules["perks"]):
		var open := all.filter(func(id: String) -> bool: return Campaign.is_open(id, perks))
		if not open.is_empty():
			perks.append(pick.call(open))
	var guns := func(kind: String) -> Array: return Rules.section("weapons").keys().filter(func(id: String) -> bool:
			return Rules.weapon(id).get("class", "") == kind and Rules.weapon(id).has("price"))
	var weapons: Array = []
	for kind: String in ["one", "two"]:
		weapons.append(Rules.roll_weapon(dice, pick.call(guns.call(kind)), int(rules["tier"])))
	var goals: Dictionary = Rules.section("objectives")
	var objective: String = pick.call(goals.keys().filter(func(id: String) -> bool: return id != "boss" and not goals[id].get("special", false)))
	var kinds: Array = goals[objective].get("kinds", Maps.KINDS)
	return {
		"daily": date, "objective": objective, "kind": pick.call(kinds), "seed": dice.randi_range(1, 99999),
		"biome": pick.call(Biomes.ALL.keys()), "difficulty": int(rules["skulls"]), "setting": "normal", "hour": float(dice.randi_range(7, 21)),
		"person": Pals.roll(dice)["person"], "perks": perks, "weapons": weapons,
		"melee": Rules.roll_weapon(dice, pick.call(guns.call("melee")), 0), "tnt": 2, "bandages": 2, "kits": 0, "knives": 2, "healed": 4,
		"items": {"smoke": 1, "fire": 1, "nail": 0, "ap": 0, "slug": 0, "plate": dice.randi_range(0, 1)},
	}


## Yksi rivi tekstiä, jonka voi lähettää kaverille.
static func line(date: String, outcome: String, turns: int, kills: int, hp: int, max_hp: int, hits: int, shots: int) -> String:
	var day := date.split("-")
	return "Länkkäripeli, päivän haaste %d.%d.%s: %s, %d vuoroa, %d tappoa, HP %d/%d, osumat %d/%d" % [int(day[2]), int(day[1]), day[0],
			{"win": "voitto", "death": "kuolema", "flee": "pako"}.get(outcome, "epäonnistui"), turns, kills, maxi(0, hp), max_hp, hits, shots]
