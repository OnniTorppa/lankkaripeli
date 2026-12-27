extends RefCounted
## Toverit: ehdokkaat, palkkaaminen, hoito, toinen ase ja koulutus. Taistelussa heitä ohjaa tekoäly.
## Toveri = {"person", "perks", "injuries", "hp", "gun", "trained", "seed"}.

const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Foes := preload("res://scripts/foes.gd")


static func roll(rng: RandomNumberGenerator) -> Dictionary:
	var rules := Rules.section("social")
	var woman := rng.randf() < 0.4
	var firsts: Array = rules["women" if woman else "men"]
	var limits: Array = rules["pal_perks"]
	var perks := Foes.roll(rng, "revolver", false, rng.randi_range(int(limits[0]), int(limits[1])))
	perks = Foes.roll(rng, "revolver", true, rng.randi_range(int(limits[0]), int(limits[1])), perks)
	var pal := {"person": {"first": firsts[rng.randi_range(0, firsts.size() - 1)], "last": rules["last_names"][rng.randi_range(0, rules["last_names"].size() - 1)], "woman": woman},
			"perks": perks, "injuries": [], "hp": 0, "gun": "", "trained": false, "seed": rng.randi_range(1, 99999)}
	pal["hp"] = max_hp(pal)
	return pal


static func effects_of(pal: Dictionary) -> Dictionary:
	return Campaign.effects_of(pal["perks"], [], 1 + int(pal["seed"]) % 4)


static func max_hp(pal: Dictionary) -> int:
	return Rules.max_hp(int(Rules.unit("companion")["hp"]), effects_of(pal), pal["injuries"])


## Montako toveria voi olla kerralla.
static func limit() -> int:
	return int(Campaign.effects().get("pals", 0))


## Kolme ehdokasta. Vaihtuvat, kun tehtävä on tehty.
static func candidates() -> Array:
	if Campaign.state["candidates"].is_empty():
		var rng := RandomNumberGenerator.new()
		rng.randomize()
		for i in 3:
			Campaign.state["candidates"].append(roll(rng))
		Campaign.save()
	return Campaign.state["candidates"]


static func price(pal: Dictionary) -> int:
	var rules := Rules.section("social")
	var full: int = int(rules["pal_price"]) + int(rules["pal_perk_price"]) * pal["perks"].size()
	return Campaign.cost(full * float(Campaign.reputation()["pals"]) * (float(rules["sheriff"]) if Campaign.effects().has("sheriff") else 1.0))


static func hire(index: int) -> bool:
	var pal: Dictionary = candidates()[index]
	if Campaign.state["pals"].size() >= limit() or not Campaign.pay(price(pal)):
		return false
	Campaign.state["candidates"].remove_at(index)
	if Campaign.state["candidates"].is_empty():
		Campaign.state["candidates"] = []
	Campaign.state["pals"].append(pal)
	Campaign.save()
	return true


static func dismiss(index: int) -> void:
	give_gun(index, "")
	Campaign.state["pals"].remove_at(index)
	Campaign.save()


static func heal(index: int, injury: String) -> bool:
	var pal: Dictionary = Campaign.state["pals"][index]
	if not injury in pal["injuries"] or not Campaign.pay(Campaign.doctor_price()):
		return false
	pal["injuries"].erase(injury)
	Campaign.save()
	return true


## Tavalliset ampuma-aseet varastosta. Parannetut aseet ja pomojen aseet eivät kelpaa.
static func guns_for() -> Array:
	var out: Array = [""]
	for id: String in Campaign.state["stash"]:
		if Rules.tier(id) == 0 and Rules.weapon(id).has("capacity") and not id in out:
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


## Koulutus kerran toveria kohti. Perkkien määrä pysyy samana.
static func train(index: int, perks: Array) -> bool:
	var pal: Dictionary = Campaign.state["pals"][index]
	if pal["trained"] or perks.size() != pal["perks"].size():
		return false
	pal["perks"] = perks.duplicate()
	pal["trained"] = true
	pal["hp"] = mini(int(pal["hp"]), max_hp(pal))
	Campaign.save()
	return true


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
	unit.equip(effects_of(pal), pal["injuries"].duplicate())
	unit.display_name = Campaign.name_of(pal)
	unit.hp = clampi(int(pal["hp"]), 1, unit.max_hp)
	unit.heal(0)
	unit.hold(unit.weapons[0])
	unit.pal = pal
