extends RefCounted
## Vihollisten satunnaiset perkit ja niiden tuomat esineet. Samat perkit kuin pelaajalla.
## Perkin kohta "foe" (rules.json): false = ei hyödytä vihollista, tunniste = vaatii sellaisen aseen,
## "!tunniste" = ei hyödytä sellaisella aseella.

const Rules := preload("res://scripts/rules.gd")
const Unit := preload("res://scripts/unit.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Campaign := preload("res://scripts/campaign.gd")


static func usable(id: String, gun: String) -> bool:
	var perk: Dictionary = Rules.section("perks")[id]
	var foe: Variant = perk.get("foe", true)
	if perk.get("soon", false):
		return false
	if foe is bool:
		return foe
	return not Rules.has_tag(gun, foe.substr(1)) if foe.begins_with("!") else Rules.has_tag(gun, foe)


## Edeltävä perkki, jonka tämä hahmo voi saada. Hyödyttömät ohitetaan ketjussa.
static func need(id: String, gun: String) -> String:
	var before: String = Rules.section("perks")[id]["needs"]
	while before != "" and not usable(before, gun):
		before = Rules.section("perks")[before]["needs"]
	return before


## count perkkiä yhdestä lajista: kill = tappopuu, muuten XP-puut yhteensä.
static func roll(rng: RandomNumberGenerator, gun: String, kill: bool, count: int, known: Array = []) -> Array:
	var all := Rules.section("perks")
	var out: Array = known.duplicate()
	for i in count:
		var options := all.keys().filter(func(id: String) -> bool:
				var perk: Dictionary = all[id]
				if (perk["tree"] == "kill") != kill or not usable(id, gun) or out.count(id) >= int(perk.get("levels", 1)):
					return false
				if perk.has("group") and out.any(func(o: String) -> bool: return o != id and all[o].get("group", "") == perk["group"]):
					return false
				var before := need(id, gun)
				return before == "" or before in out)
		if options.is_empty():
			break
		out.append(options[rng.randi_range(0, options.size() - 1)])
	return out


static func count_for(rng: RandomNumberGenerator, setting: String, skulls: int) -> int:
	var rules: Dictionary = Rules.section("settings")[setting]
	return mini(rng.randi_range(int(rules["perks"][0]), int(rules["perks"][1])), int(rules["cap"][clampi(skulls, 1, 5) - 1]))


## Perkit, esineet ja vammat ennen taistelua.
static func prepare(unit: Unit, setting: String, skulls: int, rng: RandomNumberGenerator, models: Dictionary) -> void:
	var gun: String = unit.weapons[0]
	var perks: Array = unit.data.get("perks", []).duplicate()
	if unit.data.get("boss", false):
		# Tarinan pomoilla on aina samat perkit ja oma erikoisase.
		unit.arm(unit.weapons.duplicate(), unit.data.get("melee", ""), unit.knives, models)
		give(unit, perks, rng, models)
		for id: String in unit.data.get("items", {}):
			unit.add_item(id, int(unit.data["items"][id]))
		return
	perks = roll(rng, gun, false, count_for(rng, setting, skulls), perks)
	perks = roll(rng, gun, true, count_for(rng, setting, skulls), perks)
	var level := int(perks.has("muutos")) + int(perks.has("mestari"))
	if rng.randf() < float(Rules.section("difficulty")[str(clampi(skulls, 1, 5))].get("tier1", 0.0)):
		level = maxi(1, level)
	if perks.has("pimea"):
		level = maxi(1, level)
	if level > 0:
		unit.arm([Rules.roll_weapon(rng, gun, level)], unit.melee_weapon, unit.knives, models)
	give(unit, perks, rng, models)
	if Rules.section("difficulty")[str(clampi(skulls, 1, 5))].get("injured", false):
		var all: Array = Rules.section("injuries").keys()
		unit.equip(unit.effects, [all[rng.randi_range(0, all.size() - 1)]])


## Antaa valitut perkit. Valmistusperkki tuo puolet pelaajan enimmäismäärästä, vähintään yhden.
static func give(unit: Unit, perks: Array, rng: RandomNumberGenerator, models: Dictionary) -> void:
	unit.perks = perks
	var effects := Campaign.effects_of(perks, [], rng.randi_range(1, 4))
	if effects.has("dual") and unit.weapons.size() == 1:
		unit.arm([unit.weapons[0], unit.weapons[0].get_slice(":", 0) + ":2"], unit.melee_weapon, unit.knives, models)
	# Puolet pelaajan enimmäismäärästä, loottiperkeillä 75 tai 100 %.
	var share := 0.5 + 0.5 * float(effects.get("loot", 0.0))
	var recipes := Rules.section("recipes")
	for id: String in recipes:
		if recipes[id]["perk"] in perks:
			unit.add_item(id, maxi(1, floori(int(recipes[id]["max"]) * share)))
	if "siteet" in perks and "kadet" in perks:
		unit.add_item("bandages", 1)
	for id: String in ["tinkija", "kanta"]:
		if id in perks:
			unit.add_item("bandages", 1)
	if "paja" in perks:
		unit.add_item(["tnt", "smoke", "fire", "bandages", "plate"][rng.randi_range(0, 4)], 1)
	unit.equip(effects, unit.injuries)
	unit.plate = 1 + int(unit.stat("plate")) if unit.count("plate") > 0 else 0
