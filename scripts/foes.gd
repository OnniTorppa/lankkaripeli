extends RefCounted
## Vihollisten satunnaiset perkit ja niiden tuomat esineet. Samat perkit kuin pelaajalla.
## Perkin kohta "foe" (rules.json): false = ei hyödytä vihollista, tunniste = vaatii sellaisen aseen,
## "!tunniste" = ei hyödytä sellaisella aseella, "throw" = vaatii heitettävän pommin.

const Rules := preload("res://scripts/rules.gd")
const Dice := preload("res://scripts/dice.gd")
const Unit := preload("res://scripts/unit.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Looks := preload("res://scripts/looks.gd")

const BOMBS := ["kototnt", "poltto", "naula"]   # perkit, joista saa heitettävää


static func usable(id: String, gun: String) -> bool:
	var perk: Dictionary = Rules.section("perks")[id]
	var foe: Variant = perk.get("foe", true)
	if perk.get("soon", false):
		return false
	if foe is bool:
		return foe
	if foe == "throw":
		return true   # roll tarkistaa pommit
	return not Rules.has_tag(gun, foe.substr(1)) if foe.begins_with("!") else Rules.has_tag(gun, foe)


## Edeltävä perkki, jonka tämä hahmo voi saada. Hyödyttömät ohitetaan ketjussa.
static func need(id: String, gun: String) -> String:
	var before: String = Rules.section("perks")[id]["needs"]
	while before != "" and not usable(before, gun):
		before = Rules.section("perks")[before]["needs"]
	return before


## Voiko hahmo, jolla on perkit known, saada tämän perkin seuraavaksi?
static func can_have(id: String, gun: String, known: Array, blade := "", bombs := false) -> bool:
	var all := Rules.section("perks")
	var perk: Dictionary = all[id]
	var fits := usable(id, gun) or (blade != "" and str(perk.get("foe", "")) == "melee")
	if str(perk.get("foe", "")) == "throw" and not bombs and not BOMBS.any(func(b: String) -> bool: return b in known):
		return false
	if not fits or known.count(id) >= int(perk.get("levels", 1)):
		return false
	if perk.has("group") and known.any(func(o: String) -> bool: return o != id and all[o].get("group", "") == perk["group"]):
		return false
	var before := need(id, gun)
	return before == "" or before in known


## count perkkiä yhdestä lajista: kill = tappopuu, muuten XP-puut yhteensä. likes = jengin suosimat perkit,
## blade = lähitaisteluase, jolla hahmo hyökkää, bombs = hahmolla on pommeja ilman perkkejäkin.
static func roll(rng: RandomNumberGenerator, gun: String, kill: bool, count: int, known: Array = [], likes: Array = [], blade := "", bombs := false) -> Array:
	var all := Rules.section("perks")
	var out: Array = known.duplicate()
	for i in count:
		var options := all.keys().filter(func(id: String) -> bool:
				return (all[id]["tree"] == "kill") == kill and can_have(id, gun, out, blade, bombs))
		if options.is_empty():
			break
		var liked := options.filter(func(id: String) -> bool: return id in likes)
		if not liked.is_empty():
			options = liked
		out.append(options[rng.randi_range(0, options.size() - 1)])
	return out


static func count_for(rng: RandomNumberGenerator, setting: String, skulls: int) -> int:
	var rules: Dictionary = Rules.section("settings")[setting]
	return mini(rng.randi_range(int(rules["perks"][0]), int(rules["perks"][1])), int(rules["cap"][clampi(skulls, 1, 5) - 1]))


## Eliittikentässä perkkejä on tuplasti ja vähintään yksi kumpaakin lajia.
static func _elite_perks(count: int, elite: bool) -> int:
	return maxi(int(Rules.section("elite")["min_perks"]), count * int(Rules.section("elite")["perks"])) if elite else count


## Aseen taso: aseperkit tai pääkallojen mukainen onni.
static func _gun_level(perks: Array, skulls: int, rng: RandomNumberGenerator) -> int:
	var level := int(perks.has("muutos")) + int(perks.has("mestari"))
	if rng.randf() < float(Rules.section("difficulty")[str(clampi(skulls, 1, 5))].get("tier1", 0.0)) or perks.has("pimea"):
		level = maxi(1, level)
	return level


## Perkit, esineet ja vammat ennen taistelua.
static func prepare(unit: Unit, setting: String, skulls: int, rng: RandomNumberGenerator, models: Dictionary, elite := false) -> void:
	var gun: String = unit.weapons[0]
	if elite:
		unit.data = unit.data.duplicate()
		unit.data["shots_per_turn"] = maxi(int(unit.data["shots_per_turn"]), int(Rules.section("elite")["attacks"]))
	var perks: Array = unit.data.get("perks", []).duplicate()
	if unit.data.get("boss", false):
		# Tarinan pomoilla on aina samat perkit ja oma erikoisase.
		unit.arm(unit.weapons.duplicate(), unit.data.get("melee", ""), unit.knives, models)
		give(unit, perks, rng, models)
		for id: String in unit.data.get("items", {}):
			unit.add_item(id, int(unit.data["items"][id]))
		return
	var blade: String = unit.data.get("melee", "")
	if unit.data.has("guns"):
		gun = unit.data["guns"][rng.randi_range(0, unit.data["guns"].size() - 1)]
	if unit.data.has("guns") or blade != "":
		unit.arm([gun], blade, unit.knives, models)
	for id: String in unit.data.get("items", {}):
		unit.add_item(id, int(unit.data["items"][id]))
	var bombs := ["tnt", "fire", "nail"].any(func(id: String) -> bool: return unit.count(id) > 0)
	perks = roll(rng, gun, false, _elite_perks(count_for(rng, setting, skulls), elite), perks, [], "", bombs)
	perks = roll(rng, gun, true, _elite_perks(count_for(rng, setting, skulls), elite), perks, unit.data.get("likes", []), blade if unit.data.get("rush", false) else "")
	var level := mini(_gun_level(perks, skulls, rng), Rules.most_tier(skulls))
	if level > 0:
		unit.arm([Rules.roll_weapon(rng, gun, level)], unit.melee_weapon, unit.knives, models)
	give(unit, perks, rng, models)
	if not elite and Rules.section("difficulty")[str(clampi(skulls, 1, 5))].get("injured", false):
		var all: Array = Rules.section("injuries").keys().filter(func(id: String) -> bool: return not Rules.section("injuries")[id].has("only"))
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


# --- Bossiketju: hahmon tappaja palaa seuraavissa seikkailuissa ja vahvistuu jokaisesta taposta ---

## who = tappanut vihollinen. Ensimmäisestä uhristaan hän saa aseet (Campaign.spoils). Sen jälkeen aseet pysyvät: jokainen tappo
## tuo perkin ja uhrin lempiaseen varastoon, ja oma ase nousee uhrin parhaan aseen tasolle (kohta 141).
## kills = bossina tehdyt tapot, victims = kaikki uhrit, gun ja melee = aseet taistelussa, guns = haudattujen aseet alkuperäisinä,
## copy = kopio ladatun hahmon aseesta, took = viimeisestä uhrista saadut aseet (vain tapon ja tallennuksen välissä),
## deeds = rikokset {"name", "gun", "place", "petty"}, stamp = järjestysnumero (suurin on viimeisin tappaja).
static func new_nemesis(who: Unit, loot: Dictionary, skulls: int, setting: String, victim: String, old: Dictionary = {}, deed: Dictionary = {}) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	Dice.wake(rng)
	var out := {}
	var gun: String = loot["gun"]
	var took: Array = loot["all"]
	if who.unit_id in ["nemesis", "named"] and not old.is_empty():
		out = old.duplicate(true)
		if old.has("victims"):
			if not _same_first(old, victim):   # ladattu ensimmäinen uhri kuoli uudestaan: hautauksessa kaikki aseet (vika 48)
				took = [loot["favourite"]]
			out["gun"] = improve(rng, old["gun"], int(loot["tier"]))
		else:   # nimetty vaihtaa ensimmäisen uhrinsa aseisiin
			out.merge({"gun": gun, "melee": loot["melee"]}, true)
			out["perks"] = refit(old["perks"], gun, loot["melee"])
			var have: Array = out["perks"]
			for level: String in out.get("more", {}):
				var all := refit(have + out["more"][level], gun, loot["melee"])
				out["more"][level] = all.slice(have.size())
				have = all
		out.merge({"skulls": skulls, "victim": victim, "kills": int(old.get("kills", 0)) + 1,
				"victims": old.get("victims", []) + [victim], "guns": old.get("guns", []) + took}, true)
		grow(out, rng)
		out["person"] = out.get("person", who.person).duplicate(true)
	else:
		out = {"name": _name(rng, who.person.get("woman", false)), "person": who.person.duplicate(true), "victim": victim, "gun": gun, "melee": loot["melee"], "skulls": skulls, "perks": _strong_perks(rng, gun, skulls, setting, loot["melee"]), "escapes": 0,
				"kills": 0, "victims": [victim] if victim != "" else [], "guns": took.duplicate()}
		_add_order(out, rng, setting)
		if not out["person"].has("stage"):
			out["person"]["kind"] = who.unit_id
	if not deed.is_empty():
		var petty: Array = Rules.section("nemesis")["petty"]
		out["deeds"] = old.get("deeds", []) + [{"name": victim, "petty": petty[rng.randi_range(0, petty.size() - 1)]}.merged(deed)]
	if not old.has("victims"):
		out["first"] = Campaign.who_id()
	out["took"] = took.duplicate()
	out["stamp"] = Campaign.next_stamp()
	Looks.dress(out["person"], rng, 3 if out.get("major", false) else mini(out["kills"], 2), Campaign.flairs())
	out["person"]["skulls"] = out["victims"].size()
	return out


static func _same_first(old: Dictionary, victim: String) -> bool:
	if old.has("first"):
		return old["first"] == Campaign.who_id()
	return old["guns"].is_empty() and old["victims"][0] == victim


## Nostaa aseen tasolle to. Jokainen uusi taso tuo arvotun parannuksen, vanhat säilyvät.
static func improve(rng: RandomNumberGenerator, id: String, to: int) -> String:
	var with := Rules.mods(id)
	for i in maxi(0, to - Rules.tier(id)):
		with = Rules.add_mod(rng, Rules.base(id), with)
	return Rules.make_id(Rules.base(id), maxi(to, Rules.tier(id)), with)


## Ladatun hahmon tappaja saa vain yhden kopion, ja se on aina sama, joten aseita ei voi monistaa kuolemalla uudestaan.
static func as_copy(foe: Dictionary) -> Dictionary:
	var out := foe.duplicate(true)
	var took: Array = out["took"]
	out["guns"] = out["guns"].slice(0, out["guns"].size() - took.size())
	if out.get("copy", "") == "" and not took.is_empty():
		out["copy"] = took[0]
		out["copy_of"] = Campaign.who_id()
	out.erase("took")
	return out


## Haudatun hahmon tappaja: oikea ase korvaa aiemman kopion.
static func as_real(foe: Dictionary) -> Dictionary:
	var out := foe.duplicate(true)
	if out.get("copy", "") in out.get("took", []) or out.get("copy_of", "-") == Campaign.who_id():
		out["copy"] = ""
	out.erase("took")
	return out


## Uusi perkki kummasta tahansa puusta ilman ylärajaa. Kun sopivia ei enää ole, tulee lisää HP:ta.
static func grow(foe: Dictionary, rng: RandomNumberGenerator) -> void:
	var first := rng.randf() < 0.5
	if not (_learn(foe, first, rng) or _learn(foe, not first, rng)):
		foe["hp"] = int(foe.get("hp", 0)) + int(Rules.section("nemesis")["grow_hp"])


## Uusi perkki, jota hänellä ei ole millään pääkallomäärällä. Palauttaa false, jos sopivia ei enää ole.
static func _learn(foe: Dictionary, kill: bool, rng: RandomNumberGenerator) -> bool:
	var all := perks_at(foe, 5)
	var more := roll(rng, foe["gun"], kill, 1, all, [], foe.get("melee", ""))
	if more.size() == all.size():
		return false
	foe["perks"].append(more[-1])
	return true


## Perkit kentän pääkallojen mukaan: omat ja opitut aina, foe["more"] vasta vaikeammissa kentissä.
static func perks_at(foe: Dictionary, skulls: int) -> Array:
	var out: Array = foe["perks"].duplicate()
	for level: String in foe.get("more", {}):
		if int(level) <= skulls:
			out += foe["more"][level]
	return out


## Arpoo valmiiksi, mitkä perkit bossi saa vaikeammissa kentissä.
static func _add_order(foe: Dictionary, rng: RandomNumberGenerator, setting: String) -> void:
	var all := Rules.section("perks")
	var have: Array = foe["perks"]
	foe["more"] = {}
	for level in range(int(foe["skulls"]) + 1, 6):
		var next: Array = have
		var kills := have.filter(func(id: String) -> bool: return all[id]["tree"] == "kill").size()
		next = roll(rng, foe["gun"], false, count_for(rng, setting, level) - (have.size() - kills), next, [], foe.get("melee", ""))
		next = roll(rng, foe["gun"], true, int(Rules.section("settings")[setting]["cap"][level - 1]) - kills, next, [], foe.get("melee", ""))
		foe["more"][str(level)] = next.slice(have.size())
		have = next


## Uusi tason 0 bossi maailmaan: sopii 3-5 pääkallon kenttiin.
static func new_boss(setting: String) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	Dice.wake(rng)
	var person := Looks.stranger(rng)
	Looks.dress(person, rng, 0, Campaign.flairs())
	var out := new_named(rng, 3, setting, person["woman"])
	out["person"] = person
	_add_order(out, rng, setting)
	return out


static func _name(rng: RandomNumberGenerator, woman: bool) -> String:
	var out := ""
	for i in 30:   # muistetuilla bosseilla on eri nimet
		out = " ".join(Rules.roll_name(rng, woman))
		if Campaign.known_boss(out).is_empty():
			break
	return out


## Bossin ja nimetyn perkit: aina kaksi HP-perkkiä, ja tappoperkkejä pääkallorajan verran tai yksi enemmän.
static func _strong_perks(rng: RandomNumberGenerator, gun: String, skulls: int, setting: String, blade := "") -> Array:
	var rules := Rules.section("named")
	var perks: Array = rules["base_perks"].duplicate()
	perks = roll(rng, gun, false, count_for(rng, setting, skulls) - perks.size(), perks, [], blade)
	return roll(rng, gun, true, int(Rules.section("settings")[setting]["cap"][clampi(skulls, 1, 5) - 1]) + int(rng.randf() < float(rules["extra_kill"])), perks, [], blade)


# --- Nimetyt viholliset: pomon tekoäly tavallisessa tehtävässä ---

static func new_named(rng: RandomNumberGenerator, skulls: int, setting: String, woman := false) -> Dictionary:
	var guns: Array = Rules.section("named")["guns"]
	var gun: String = guns[rng.randi_range(0, guns.size() - 1)]
	var perks := _strong_perks(rng, gun, skulls, setting)
	var level := _gun_level(perks, skulls, rng)
	return {"name": _name(rng, woman), "gun": Rules.roll_weapon(rng, gun, level) if level > 0 else gun, "skulls": skulls, "perks": perks, "escapes": 0}


## Eliittikentässä perkit tuplataan vain taistelun ajaksi: karannut muistetaan omilla perkeillään.
## Bossin ase tässä kentässä: helpoissa enintään taso I. Tappaja kantaa aina uhrinsa asetta.
static func gun_for(foe: Dictionary, skulls: int) -> String:
	var gun: String = foe["gun"]
	if foe.has("victims"):
		return gun
	return Rules.lower(gun, Rules.most_tier(skulls))


static func prepare_named(unit: Unit, foe: Dictionary, skulls: int, elite: bool, rng: RandomNumberGenerator, models: Dictionary) -> void:
	var gun: String = foe["gun"]
	var perks := perks_at(foe, skulls)
	if elite:
		var all := Rules.section("perks")
		for kill: bool in [false, true]:
			var own := perks.filter(func(id: String) -> bool: return (all[id]["tree"] == "kill") == kill).size()
			perks = roll(rng, gun, kill, _elite_perks(own, true) - own, perks)
	_ready_boss(unit, foe, perks, rng, models)


static func _ready_boss(unit: Unit, foe: Dictionary, perks: Array, rng: RandomNumberGenerator, models: Dictionary) -> void:
	unit.data = unit.data.duplicate()
	unit.data["hp"] = int(unit.data["hp"]) + int(foe.get("hp", 0))
	unit.display_name = foe["name"]
	unit.arm([foe["gun"]], foe.get("melee", ""), unit.knives, models)
	give(unit, perks, rng, models)


## Aseen vaihtuessa sille sopimattomat perkit vaihtuvat sopiviin. Perkkien määrä pysyy samana, jos sopivia riittää.
static func refit(perks: Array, gun: String, blade := "") -> Array:
	var all := Rules.section("perks")
	var out: Array = []
	for id: String in perks:
		if (usable(id, gun) or (blade != "" and str(all[id].get("foe", "")) == "melee")) and (need(id, gun) == "" or need(id, gun) in out):
			out.append(id)
	var rng := RandomNumberGenerator.new()
	Dice.wake(rng)
	for kill: bool in [false, true]:
		var of_kind := func(id: String) -> bool: return (all[id]["tree"] == "kill") == kill
		out = roll(rng, gun, kill, perks.filter(of_kind).size() - out.filter(of_kind).size(), out, [], blade)
	return out


## Karkaaminen antaa yhden perkin lisää, enintään kolme kertaa.
static func escaped(nemesis: Dictionary) -> Dictionary:
	var out := nemesis.duplicate(true)
	out["escapes"] = int(out["escapes"]) + 1
	if int(out["escapes"]) <= int(Rules.section("nemesis")["max_escapes"]):
		var rng := RandomNumberGenerator.new()
		Dice.wake(rng)
		_learn(out, true, rng)
	return out


static func prepare_nemesis(unit: Unit, nemesis: Dictionary, skulls: int, rng: RandomNumberGenerator, models: Dictionary) -> void:
	unit.data = unit.data.duplicate()
	unit.data["shots_per_turn"] = 2 if skulls >= int(Rules.section("nemesis")["double_shot_skulls"]) else 1
	_ready_boss(unit, nemesis, perks_at(nemesis, skulls), rng, models)
