extends RefCounted
## Toverit: pelastetut mukaan, hoito, toinen ase ja kehitys. Taistelussa heitä ohjaa tekoäly.
## Toveri = {"person", "perks", "injuries", "hp", "gun", "seed", "xp", "level", "points", "kills", "kill_points"}.

const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Foes := preload("res://scripts/foes.gd")
const Looks := preload("res://scripts/looks.gd")


static func roll(rng: RandomNumberGenerator) -> Dictionary:
	var woman := rng.randf() < 0.4
	var called := Rules.roll_name(rng, woman)
	return _make(rng, {"first": called[0], "last": called[1], "woman": woman})


static func _make(rng: RandomNumberGenerator, person: Dictionary) -> Dictionary:
	var limits: Array = Rules.section("social")["pal_perks"]
	var perks := Foes.roll(rng, "revolver", false, rng.randi_range(int(limits[0]), int(limits[1])))
	perks = Foes.roll(rng, "revolver", true, rng.randi_range(int(limits[0]), int(limits[1])), perks)
	var pal := {"person": person, "perks": perks, "injuries": [], "scars": [], "hp": 0, "gun": "", "trained": false, "seed": rng.randi_range(1, 99999),
			"xp": 0, "level": 1, "points": 0, "kills": 0, "kill_points": 0}
	pal["hp"] = max_hp(pal)
	return pal


static func effects_of(pal: Dictionary) -> Dictionary:
	return Campaign.effects_of(pal["perks"], [], 1 + int(pal["seed"]) % 4)


static func max_hp(pal: Dictionary) -> int:
	return Rules.max_hp(int(Rules.unit("companion")["hp"]), effects_of(pal), pal["injuries"])


## Montako toveria voi olla kerralla.
static func limit() -> int:
	return int(Campaign.effects().get("pals", 0))


## Kaupungin pelastetut, jotka eivät ole jo mukana. Ominaisuudet arvotaan nimestä, joten ne eivät vaihdu.
static func candidates() -> Array:
	var out := []
	for one: Dictionary in Campaign.freed():
		if Campaign.state["pals"].any(func(pal: Dictionary) -> bool: return Campaign.name_of(pal) == one["name"]):
			continue
		if not one.has("pal"):
			var rng := RandomNumberGenerator.new()
			rng.seed = hash(one["name"])
			var first: String = one["name"].get_slice(" ", 0)
			one["pal"] = _make(rng, {"first": first, "last": one["name"].trim_prefix(first).strip_edges(), "woman": one["woman"], "look": one["look"]})
		out.append(one["pal"])
	return out


## Palkka maksetaan kerran: kaupunkiin jäänyt toveri palaa ilmaiseksi.
static func price(pal: Dictionary) -> int:
	if pal.get("paid", false):
		return 0
	var rules := Rules.section("social")
	var full: int = int(rules["pal_price"]) + int(rules["pal_perk_price"]) * pal["perks"].size()
	return Campaign.cost(full * float(Campaign.reputation()["pals"]) * (float(rules["sheriff"]) if Campaign.effects().has("sheriff") else 1.0))


## Pelastettu lähtee mukaan palkkaa vastaan.
static func join(index: int) -> bool:
	if Campaign.state["pals"].size() >= limit():
		return false
	var pal: Dictionary = candidates()[index]
	if price(pal) > 0 and not Campaign.pay(price(pal)):
		return false
	pal["paid"] = true
	for one: Dictionary in Campaign.freed():
		if one.get("pal", {}) == pal:
			one.erase("pal")
	if int(pal.get("left", Campaign.number("day"))) != Campaign.number("day"):
		pal["hp"] = max_hp(pal)   # lepäsi kaupungissa
	pal.erase("left")
	Campaign.state["pals"].append(pal)
	Campaign.save()
	return true


## Toveri jää kaupunkiin ja voi lähteä myöhemmin uudelleen mukaan.
static func dismiss(index: int) -> void:
	give_gun(index, "")
	var pal: Dictionary = Campaign.state["pals"][index]
	Campaign.state["pals"].remove_at(index)
	pal["left"] = Campaign.number("day")
	pal["paid"] = true   # myös ennen palkattu
	var called: String = Campaign.name_of(pal)
	var homes := Campaign.freed().filter(func(one: Dictionary) -> bool: return one["name"] == called)
	if homes.is_empty():   # vanhan tallennuksen palkattu toveri
		homes = [{"name": called, "woman": pal["person"]["woman"], "look": look_of(pal)}]
		Campaign.freed().append(homes[0])
	homes[0]["pal"] = pal
	Campaign.save()


static func look_of(pal: Dictionary) -> Dictionary:
	return pal["person"].get("look", Looks.roll_seed(int(pal["seed"]), pal["person"]["woman"]))


static func heal(index: int, injury: String) -> bool:
	var pal: Dictionary = Campaign.state["pals"][index]
	if not injury in Rules.curable(pal["injuries"]) or not Campaign.pay(Campaign.doctor_price()):
		return false
	pal["injuries"].erase(injury)
	pal["scars"] = pal.get("scars", []) + [injury]
	Campaign.save()
	return true


## Tavalliset ampuma-aseet varastosta. Parannetut aseet ja pomojen aseet eivät kelpaa.
static func guns_for() -> Array:
	var out: Array = [""]
	for id: String in Campaign.state["stash"]:
		if Rules.tier(id) == 0 and not Rules.broken(id) and Rules.weapon(id).has("capacity") and not id in out:
			out.append(id)
	return out


## Antaa aseen varastosta. "" ottaa vanhan takaisin.
static func give_gun(index: int, id: String) -> void:
	var pal: Dictionary = Campaign.state["pals"][index]
	if id != "" and not id in Campaign.state["stash"]:
		return
	if pal["gun"] != "":
		Campaign.state["stash"].append(pal["gun"])
	Campaign.state["stash"].erase(id)
	pal["gun"] = id
	Campaign.save()


static func _gun(pal: Dictionary) -> String:
	return pal["gun"] if pal["gun"] != "" else "revolver"


## Toverit saavat saman kokemuksen kuin pelaaja ilman lisiä, ja tappopuun pisteitä omista tapoistaan.
## Palauttaa uudet perkit: [{"name", "perks", "choose"}]. Perkillä Koulutus pelaaja valitsee ne itse.
static func grow(xp: int) -> Array:
	var out := []
	var per_point := int(Rules.section("campaign")["kills_per_point"])
	for pal: Dictionary in Campaign.state["pals"]:
		pal["xp"] = int(pal.get("xp", 0)) + xp
		pal["level"] = int(pal.get("level", 1))
		while pal["xp"] >= Campaign.xp_needed(pal["level"]):
			pal["xp"] -= Campaign.xp_needed(pal["level"])
			pal["level"] += 1
			pal["points"] = int(pal.get("points", 0)) + 1
		var kills := int(pal.get("kills", 0))
		pal["kill_points"] = int(pal.get("kill_points", 0)) + kills / per_point
		pal["kills"] = kills % per_point
		if points(pal) == 0:
			continue
		if Campaign.effects().has("train"):
			out.append({"name": Campaign.name_of(pal), "perks": [], "choose": true})
			continue
		var learned := choose(pal)
		if not learned.is_empty():
			out.append({"name": Campaign.name_of(pal), "perks": learned, "choose": false})
	Campaign.save()
	return out


static func points(pal: Dictionary) -> int:
	return int(pal.get("points", 0)) + int(pal.get("kill_points", 0))


## Käyttää pisteet itse. Aseeseen sopivat perkit ensin.
static func choose(pal: Dictionary) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash([int(pal["seed"]), pal["perks"].size()])
	var gun := _gun(pal)
	var likes := Rules.section("perks").keys().filter(func(id: String) -> bool:
			var foe: Variant = Rules.section("perks")[id].get("foe", true)
			return foe is String and not foe.begins_with("!") and foe != "throw" and Rules.has_tag(gun, foe))
	var learned := []
	for key: String in ["points", "kill_points"]:
		while int(pal.get(key, 0)) > 0:
			var more := Foes.roll(rng, gun, key == "kill_points", 1, pal["perks"], likes)
			if more.size() == pal["perks"].size():
				break   # sopivia ei enää ole
			_add(pal, more[-1])
			learned.append(more[-1])
	return learned


static func can_learn(pal: Dictionary, id: String) -> bool:
	return int(pal.get(Campaign.points_key(id), 0)) > 0 and Foes.can_have(id, _gun(pal), pal["perks"])


## Pelaajan valinta perkillä Koulutus.
static func learn(index: int, id: String) -> bool:
	var pal: Dictionary = Campaign.state["pals"][index]
	if not Campaign.effects().has("train") or not can_learn(pal, id):
		return false
	_add(pal, id)
	Campaign.save()
	return true


## Koulutus: kaikki perkit vaihtoon kerran toveria kohti. Perkkien määrä pysyy samana.
static func train(index: int, perks: Array) -> bool:
	var pal: Dictionary = Campaign.state["pals"][index]
	if pal.get("trained", false) or not Campaign.effects().has("train") or perks.size() != pal["perks"].size():
		return false
	pal["perks"] = perks.duplicate()
	pal["trained"] = true
	pal["hp"] = mini(int(pal["hp"]), max_hp(pal))
	Campaign.save()
	return true


static func _add(pal: Dictionary, id: String) -> void:
	var before := max_hp(pal)
	pal[Campaign.points_key(id)] = int(pal[Campaign.points_key(id)]) - 1
	pal["perks"].append(id)
	pal["hp"] = int(pal["hp"]) + maxi(0, max_hp(pal) - before)


## Lääkäri parantaa toverin HP:t. Päivä ei vaihdu.
static func treat_price() -> int:
	return Campaign.cost(int(Rules.section("campaign")["pal_doctor"]) * float(Campaign.reputation()["doctor"]))


static func treat(index: int) -> bool:
	var pal: Dictionary = Campaign.state["pals"][index]
	if int(pal["hp"]) >= max_hp(pal) or not Campaign.pay(treat_price()):
		return false
	pal["hp"] = max_hp(pal)
	Campaign.save()
	return true


## Yö tallissa.
static func rough() -> void:
	for pal: Dictionary in Campaign.state["pals"]:
		pal["hp"] = mini(max_hp(pal), int(pal["hp"]) + int(Rules.section("campaign")["rough_heal"]))


## Toverit, joilla on alle puolet HP:sta.
static func weak() -> Array:
	return Campaign.state["pals"].filter(func(pal: Dictionary) -> bool: return int(pal["hp"]) * 2 < max_hp(pal))


static func rest() -> void:
	for pal: Dictionary in Campaign.state["pals"]:
		pal["hp"] = max_hp(pal)


## Varustaa taistelun hahmon toverin tiedoilla.
static func prepare(unit: Object, pal: Dictionary, models: Dictionary) -> void:
	var luck := RandomNumberGenerator.new()
	luck.seed = int(pal["seed"])
	unit.injuries = pal["injuries"].duplicate()
	unit.arm(["revolver"], "", [Campaign.new_knife()], models)
	Foes.give(unit, pal["perks"], luck, models)
	if pal["gun"] != "":
		unit.arm([pal["gun"] + (":3" if pal["gun"] in unit.weapons else "")] + unit.weapons, "", unit.knives, models)
	unit.scars = pal.get("scars", []).duplicate()
	unit.equip(effects_of(pal), pal["injuries"].duplicate())
	unit.display_name = Campaign.name_of(pal)
	unit.hp = clampi(int(pal["hp"]), 1, unit.max_hp)
	unit.heal(0)
	unit.hold(unit.weapons[0])
	unit.pal = pal
