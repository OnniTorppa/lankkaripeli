extends RefCounted
## Seikkailun tila taisteluiden välillä: raha, kokemus, perkit, vammat, tehtävät ja tallennus.
## Luvut ovat tiedoston rules.json kohdissa "campaign", "perks", "gear", "shop" ja "injuries".

const Lang := preload("res://scripts/lang.gd")
const Rules := preload("res://scripts/rules.gd")
const Dice := preload("res://scripts/dice.gd")
const Looks := preload("res://scripts/looks.gd")
const Maps := preload("res://scripts/maps.gd")
const Biomes := preload("res://scripts/biomes.gd")

const PLACES: Array[String] = ["Kuivapuro", "Korppikallio", "Hopeasola", "Käärmenotko", "Tuulihauta", "Vanha Fort",
	"Punahiekka", "Susilaakso", "Kolmen ristin mäki", "Hirttopuu", "Suolajärvi", "Kojootinkulma"]

static var save_path := "user://seikkailu.json"
static var grave_path := "user://hautausmaa.json"
static var active := false
static var state: Dictionary = {}
static var draft: Dictionary = {}     # nimetty hahmo, jonka seikkailu ei ole vielä alkanut (esim. prologi jäi kesken)


const THROWN: Array[String] = ["tnt", "smoke", "fire", "nail"]   # samassa slotissa (kohta 178)
const RESCUES := ["rescue", "hanging"]
static var plenty := false            # testit: panokset eivät lopu
static var whole := false             # testit: tehtävissä on vain yksi osa


# --- Aloitus ja tallennus ---

## person: aseenkantolupa {"first", "last", "woman"}.
static func start(ironman: bool, person: Dictionary = {}, setting := "normal") -> void:
	var rules := Rules.section("campaign")
	var player := Rules.unit("player")
	state = {
		"uid": "%d-%d" % [int(Time.get_unix_time_from_system()), Dice.number()], "ironman": ironman, "setting": setting, "day": 1, "money": int(rules["start_money"]), "xp": 0, "level": 1, "points": 0,
		"perks": [], "gear": [], "injuries": [], "hp": int(player["hp"]), "tnt": int(rules["start_tnt"]), "bandages": 1,
		"kits": 0, "cloth": 0, "iron": 0, "alcohol": 0, "powder": 0, "smoke": 0, "fire": 0, "nail": 0, "ap": 0, "slug": 0, "fire_arrow": 0, "poison_arrow": 0, "plate": 0, "chest": {}, "rounds": {}, "healed": 0, "kill_points": 0, "stock": {}, "refill": {},
		"arms": {"one": "revolver", "one2": "", "two": "", "melee": ""}, "stash": [], "knives": [new_knife()], "town_seen": false,
		"tally": {}, "earned": 0, "farm": [], "road": [], "deeds": {}, "known": [], "reputation": 0, "tries": 0, "successes": 0, "scars": [], "armour": 0, "materials": {},
		"late": false, "new_pay": true, "wins": 0, "kills": 0, "missions": [], "mission": {}, "story": new_story(), "pals": [], "rivals": _read_rivals(), "branch": {}, "bosses": [],
	}
	for kind: String in _round_kinds():
		state["rounds"][kind] = int(Rules.section("rounds")[kind]["clip"]) * int(rules["start_clips"])
	fill_bosses()
	sign_license(person)
	if person.has("second"):
		_add_partner(person["second"])
		if person.get("coop", false):
			state["coop"] = true
	draft = {}
	active = true
	restock()
	roll_missions()
	save()


# --- Kaksi hahmoa (kohta 187) ---

## Tiedot, jotka ovat hahmon omia. Kaikki muu on yhteistä: rahat, varasto, farmi, tehtävät ja toverit.
const OWN: Array[String] = ["person", "xp", "level", "points", "kill_points", "kills", "tally", "perks", "gear", "injuries", "scars", "armour", "healed", "hp", "arms", "knives", "rounds",
	"tnt", "bandages", "kits", "smoke", "fire", "nail", "ap", "slug", "fire_arrow", "poison_arrow", "plate", "seat"]


## Kumman pelaajan hahmo on vuorossa: 0 = ensimmäinen, 1 = toinen (verkkopelissä vieras).
static func seat() -> int:
	if has_partner() and state.get("seat") == null:   # version 72 tallennus
		state["seat"] = 0
		state["partner"]["seat"] = 1
	return int(state.get("seat", 0))


static func has_partner() -> bool:
	return state.has("partner")


## Uuden seikkailun toinen hahmo aloittaa samoista varusteista.
static func _add_partner(person: Dictionary) -> void:
	state["seat"] = 0
	var other := {}
	for key in OWN:
		other[key] = state[key].duplicate(true) if state[key] is Array or state[key] is Dictionary else state[key]
	other["knives"] = [new_knife()]
	other["seat"] = 1
	state["partner"] = other
	swap_hero()
	sign_license(person)
	swap_hero()


## Verkkopeli: koko seikkailu niin, että ensimmäinen hahmo on vuorossa.
static func canonical() -> Dictionary:
	var turned := has_partner() and seat() != 0
	if turned:
		swap_hero()
	var out: Dictionary = state.duplicate(true)
	if turned:
		swap_hero()
	return out


## Verkkopeli: tiedot poluittain. "s:" yhteiset, "0:" ja "1:" hahmojen omat.
static func flat() -> Dictionary:
	var out := {}
	var mine := seat()
	for key: String in state:
		if key in OWN:
			out["%d:%s" % [mine, key]] = state[key]
		elif key != "partner":
			out["s:" + key] = state[key]
	if has_partner():
		for key: String in state["partner"]:
			out["%d:%s" % [1 - mine, key]] = state["partner"][key]
	return out


## Kaverin muutos. value: [arvo] tai [] = poistettu.
static func put_flat(path: String, value: Array) -> void:
	var key := path.substr(2)
	var place := state
	if not path.begins_with("s:"):
		if not key in OWN or key == "seat":
			return
		if path.to_int() != seat():
			if not has_partner():
				return
			place = state["partner"]
	elif key in OWN or key == "partner":
		return
	if value.is_empty():
		place.erase(key)
	else:
		place[key] = value[0]


## Vaihtaa, kumman hahmon tiedot ovat käytössä.
static func swap_hero() -> void:
	var other: Dictionary = state["partner"]
	for key in OWN:
		var kept: Variant = state.get(key)
		state[key] = other.get(key)
		other[key] = kept


## Sama teko kummallekin hahmolle.
static func each_hero(deed: Callable) -> void:
	deed.call()
	if has_partner():
		swap_hero()
		deed.call()
		swap_hero()


## Montako HP:ta maassa oleva hahmo vuotaa vuorossa.
static func downed_bleed() -> int:
	return int(Rules.section("partner")["bleed_hard" if state.get("setting", "normal") == "hard" else "bleed"])


static func partner_name() -> String:
	return name_of(state.get("partner", {}))


## Toinen hahmo kuoli lopullisesti: hauta, aseet varastoon, ja seikkailu jatkuu yhdellä.
static func _lose_partner(death: Dictionary) -> void:
	swap_hero()
	_write_grave(death.get("killer", ""), {}, death.get("cause", ""), false)
	var left: Array = state["arms"].values().filter(func(id: String) -> bool: return id != "")
	swap_hero()
	state["stash"].append_array(left)
	state.erase("partner")


static func save() -> void:
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file == null:
		push_error("Tallennus ei onnistunut: %s" % save_path)
		return
	file.store_string(JSON.stringify(state))


static func has_save() -> bool:
	return FileAccess.file_exists(save_path)


## Palauttaa false, jos tallennusta ei ole tai se on rikki.
static func resume() -> bool:
	if not has_save():
		return false
	var reader := JSON.new()   # rikkinäisestä tiedostosta ei tule virheilmoitusta
	reader.parse(FileAccess.get_file_as_string(save_path))
	var parsed: Variant = reader.data
	if not parsed is Dictionary or not parsed.has("missions"):
		return false
	state = parsed
	active = true
	state["rivals"] = _read_rivals()   # bossien oma tiedosto on aina ajan tasalla: lataus ei pyyhi tappoja
	_update_old_save()
	return true


## Vanhoista tallennuksista puuttuu uusia tietoja, ja niissä voi olla poistettuja perkkejä.
static func _update_old_save() -> void:
	for key: String in ["kits", "cloth", "iron", "alcohol", "healed", "powder", "smoke", "fire", "nail", "ap", "slug", "plate", "fire_arrow", "poison_arrow"]:
		if not state.has(key):
			state[key] = 0
	for extra: Array in [["farm", []], ["road", []], ["deeds", {}], ["known", []], ["reputation", 0], ["tries", 0], ["successes", 0], ["scars", []], ["armour", 0], ["materials", {}]]:
		if not state.has(extra[0]):
			state[extra[0]] = extra[1]
	if not state.has("new_pay"):   # kohta 139: tarjolla olevat tehtävät saavat uudet palkkiot
		state["new_pay"] = true
		for mission: Dictionary in state["missions"] + [state["mission"], state["mission"].get("road", {})]:
			if int(mission.get("reward", 0)) > 0 and Rules.section("objectives").has(mission.get("objective", "")):
				mission["reward"] = base_reward(mission["objective"], int(mission["difficulty"]))
	for mission: Dictionary in state["missions"]:   # kohta 165: kosto on vähintään 3 pääkalloa myös vanhassa tallennuksessa
		var least := int(Rules.section("nemesis")["least_skulls"])
		if mission.get("objective", "") == "nemesis" and int(mission["difficulty"]) < least:
			mission["difficulty"] = least
			mission["reward"] = base_reward("nemesis", least)
	if not state.has("late"):   # vanha tallennus: tarinan eteneminen kertoo, onko vaikea tehtävä jo voitettu
		var first: int = Rules.section("story")["skulls"].find_custom(func(n: float) -> bool: return n >= float(Rules.section("tiers")["shop_skulls"]))
		state["late"] = state.get("story", {}).values().any(func(step: Dictionary) -> bool: return step.get("won", false) or int(step["done"]) > first)
	if not state.has("setting"):
		state["setting"] = "normal"
	if not state.has("arms"):
		state["arms"] = {"one": "revolver", "one2": "", "two": "shotgun", "melee": ""}
		state["stash"] = []
		state["knives"] = [new_knife()]
		state["tally"] = {}
		state["earned"] = 0
	if not state.has("rounds"):   # kohta 177: vanha tallennus saa täydet panokset
		state["rounds"] = {}
		for kind: String in _round_kinds():
			state["rounds"][kind] = rounds_max(kind)
	if not state.has("kill_points"):
		state["kill_points"] = number("kills") / int(Rules.section("campaign")["kills_per_point"])
	# Poistetut varusteet hyvitetään.
	for old: Array in [["kiikari", 160], ["piippu", 260]]:
		if old[0] in state["gear"]:
			state["gear"].erase(old[0])
			state["money"] = number("money") + old[1]
	if not state.has("guns"):
		roll_guns()
	if not state.get("branch") is Dictionary:
		state["branch"] = {}
	if not state.has("bosses"):
		state["bosses"] = []
		if state.get("named") is Dictionary and state["named"].has("name"):   # ennen muistettiin vain yksi karannut
			state["bosses"].append({"person": Looks.known(state["named"]["name"])}.merged(state["named"], true))
		fill_bosses()
	state["bosses"] = state["bosses"].filter(func(foe: Dictionary) -> bool: return rival(foe["name"]).is_empty())   # joku ehti tappaa
	state.erase("named")
	state.erase("nemesis")
	if not state.has("pals"):
		state["pals"] = []
	state.erase("candidates")   # palkattavia ei enää ole (kohta 180)
	if not state.has("story"):
		state["story"] = new_story()
		if state["mission"].is_empty():
			roll_missions()
	if not state.has("stock"):
		restock()
		if state["mission"].is_empty():
			roll_missions()
	var known: Array = state["perks"].filter(func(id: String) -> bool: return Rules.section("perks").has(id))
	# "sitkea" oli vanhassakin puussa: perkin pitää myös olla puussa ehjän ketjun päässä.
	if not state.has("chest"):   # kohta 178: slottiin mahtumattomat heitettävät varastoon
		state["chest"] = {}
		for id: String in ["smoke", "fire", "nail", "tnt"]:
			while throw_room() < 0 and number(id) > 0:
				stow(id)
	for id: String in Rules.section("shop"):
		if state.has("stock") and not state["stock"].has(id):
			state["stock"][id] = full_stock(id)
	known = known.filter(func(id: String) -> bool:
			var needs: String = Rules.section("perks")[id]["needs"]
			return needs == "" or needs in known)
	state["points"] = number("points") + state["perks"].size() - known.size()
	state["perks"] = known
	if not state.has("refill"):
		state["refill"] = {}
	for id: String in Rules.section("shop"):
		if not state["stock"].has(id):   # tavara tuli myyntiin tallennuksen jälkeen
			state["stock"][id] = full_stock(id)
	state["hp"] = mini(number("hp"), max_hp())


## Pelaaja kohtasi asian: se ilmestyy muistikirjan tietosivulle (facts.gd).
static func meet(topic: String) -> void:
	if active and not topic in state.get_or_add("known", []):
		state["known"].append(topic)


# --- Nimi ja aseenkantolupa ---

static func sign_license(person: Dictionary) -> void:
	state["person"] = {"first": str(person.get("first", "")).strip_edges(), "last": str(person.get("last", "")).strip_edges(), "woman": bool(person.get("woman", false))}
	if person.has("look"):
		state["person"]["look"] = Looks.clean(person["look"], state["person"]["woman"])


## "Bob Virtanen", "Bob", "Herra Virtanen" tai "Rouva Virtanen". Tyhjä, jos lupaa ei ole allekirjoitettu.
static func name_of(who: Dictionary) -> String:
	var person: Dictionary = who.get("person", {})
	var first: String = str(person.get("first", "")).strip_edges()
	var last: String = str(person.get("last", "")).strip_edges()
	if first == "" and last != "":
		return Lang.t("Rouva" if person.get("woman", false) else "Herra") + " " + last
	return (first + " " + last).strip_edges()


static func is_woman() -> bool:
	return state.get("person", {}).get("woman", false)


static func number(key: String) -> int:
	return int(state[key])


# --- Hahmo ---

## Perkkien ja varusteiden vaikutukset yhteensä: {"hit": 1, "max_hp": 15, ...}. Vammat lisää unit.gd.
static func effects() -> Dictionary:
	# Hajonnut haarniska ei suojaa eikä paina.
	return effects_of(state["perks"], state["gear"].filter(func(id: String) -> bool: return id != "haarniska" or number("armour") > 0), number("healed"))


static func effects_of(perks: Array, gear: Array = [], scars := 0) -> Dictionary:
	var out := {}
	for id: String in perks:
		if Rules.section("perks").has(id):
			add_effects(out, Rules.section("perks")[id]["effects"])
	for id: String in gear:
		if Rules.section("gear").has(id):
			add_effects(out, Rules.section("gear")[id]["effects"])
	if out.has("scar"):
		var rules := Rules.section("abilities")
		add_effects(out, {"max_hp": mini(int(rules["scar_max"]), int(rules["scar_hp"]) * scars)})
	return out


static func add_effects(to: Dictionary, more: Dictionary) -> void:
	for key: String in more:
		to[key] = to.get(key, 0) + more[key]


static func max_hp() -> int:
	return Rules.max_hp(int(Rules.unit("player")["hp"]), effects(), state["injuries"])


static func xp_needed(level := 0) -> int:
	return int(Rules.section("campaign")["xp_base"]) + int(Rules.section("campaign")["xp_step"]) * (level if level > 0 else number("level"))


static func add_xp(amount: int) -> int:
	var part := 1.0 + float(effects().get("xp", 0.0))
	for id: String in state["injuries"]:
		part += float(Rules.section("injuries")[id]["effects"].get("xp", 0.0))
	var gained := roundi(amount * part)
	state["xp"] = number("xp") + gained
	while number("xp") >= xp_needed():
		state["xp"] = number("xp") - xp_needed()
		state["level"] = number("level") + 1
		state["points"] = number("points") + 1
		_light_sun(["icon", "perks"])   # hehku kirjan kuvakkeessa ja Perkit-merkissä, kunnes ne avataan
	return gained


static func _light_sun(places: Array) -> void:
	state["sun"] = state.get("sun", []) + places.filter(func(place: String) -> bool: return not has_sun(place))


static func has_sun(where: String) -> bool:
	return where in state.get("sun", [])


static func clear_sun(where: String) -> void:
	if has_sun(where):
		state["sun"].erase(where)
		save()


## Kummankin puun pisteet ovat erikseen.
static func points_key(id: String) -> String:
	return "kill_points" if Rules.section("perks")[id]["tree"] == "kill" else "points"


## Opittujen tasojen määrä. Monitasoinen perkki on listassa kerran jokaista tasoa kohti.
static func level_of(id: String) -> int:
	return state["perks"].count(id)


static func can_learn(id: String) -> bool:
	return number(points_key(id)) > 0 and is_open(id, state["perks"])


## Perkki vaatii haarassaan edeltävän perkin. Samasta ryhmästä voi valita vain yhden.
static func is_open(id: String, known: Array) -> bool:
	var all := Rules.section("perks")
	var perk: Dictionary = all[id]
	if known.count(id) >= int(perk.get("levels", 1)) or perk.get("soon", false):
		return false
	if perk.has("group") and known.any(func(other: String) -> bool: return other != id and all[other].get("group", "") == perk["group"]):
		return false
	return perk["needs"] == "" or perk["needs"] in known


## Poistaa perkin ja kaikki siitä riippuvat (testihahmon muokkaus).
static func forget(id: String, known: Array) -> Array:
	var out: Array = known.filter(func(other: String) -> bool: return other != id)
	var size := -1
	while size != out.size():
		size = out.size()
		out = out.filter(func(other: String) -> bool:
				var needs: String = Rules.section("perks")[other]["needs"]
				return needs == "" or needs in out)
	return out


static func learn(id: String) -> bool:
	if not can_learn(id):
		return false
	var before := max_hp()
	state[points_key(id)] = number(points_key(id)) - 1
	state["perks"].append(id)
	state["hp"] = number("hp") + maxi(0, max_hp() - before)
	save()
	return true


# --- Kaupunki ---

## Hinta alennuksen jälkeen.
static func cost(price: float) -> int:
	var dearer: float = state.get("injuries", []).reduce(func(sum: float, id: String) -> float: return sum + float(Rules.section("injuries")[id]["effects"].get("dearer", 0.0)), 0.0)
	return roundi(price * (1.0 - float(effects().get("discount", 0.0))) * (1.0 + dearer))


## Tehtävän palkkio perkkien kanssa.
static func reward_of(mission: Dictionary) -> int:
	var with := effects()
	return roundi(int(mission["reward"]) * (1.0 + float(with.get("reward", 0.0)) + (float(with.get("boss_reward", 0.0)) if mission["objective"] == "boss" else 0.0)
			+ (float(Rules.section("elite")["reward"]) if elite_of(mission) else 0.0) + trust_bonus()))


## Taso, jonka alaraja on viimeisenä täyttynyt.
static func _level_at(levels: Array, value: float) -> Dictionary:
	var out: Dictionary = levels[0]
	for level: Dictionary in levels:
		if value >= float(level["from"]) - 0.0001:
			out = level
	return out


## Maineen taso: nimi, hintojen kertoimet ja vihollisten lopullisen paon todennäköisyys.
static func reputation() -> Dictionary:
	return _level_at(Rules.section("reputation")["levels"], number("reputation"))


## Onnistuneiden tehtävien osuus 0-1, tai -1 kun tehtäviä on vielä liian vähän.
static func trust() -> float:
	if number("tries") < int(Rules.section("trust")["needs"]):
		return -1.0
	return float(number("successes")) / number("tries")


static func trust_bonus() -> float:
	return 0.0 if trust() < 0.0 else float(_level_at(Rules.section("trust")["levels"], trust())["reward"])


static func pay(price: int) -> bool:
	if price > 0 and number("money") < price:   # velkaisena ilmainen on yhä ilmaista
		return false
	state["money"] = number("money") - price
	return true


static func buy_item(id: String) -> bool:
	var item: Dictionary = Rules.section("shop")[id]
	if number(id) >= max_of(id) or in_stock(id) == 0 or not pay(cost(item["price"])):
		return false
	state[id] = number(id) + 1
	if in_stock(id) == full_stock(id):   # ensimmäinen ostos aloittaa täydennyksen, seuraavat eivät siirrä sitä
		state["refill"][id] = number("day") + travel_days(int(item["restock_days"]))
	state["stock"][id] = in_stock(id) - 1
	save()
	return true


static func in_stock(id: String) -> int:
	return int(state["stock"].get(id, 0))


## Täysi varasto. Kanta-asiakkaalle kaksinkertainen.
static func full_stock(id: String) -> int:
	return int(Rules.section("shop")[id]["stock"]) * (1 + int(effects().get("stock", 0)))


## Monenko päivän päästä vajaa varasto on taas täysi, 0 = nyt täysi.
static func refill_in(id: String) -> int:
	return 0 if in_stock(id) >= full_stock(id) else maxi(1, int(state["refill"].get(id, 0)) - number("day"))


## Omien aseiden panoslajit, myös varastossa olevien.
static func _round_kinds() -> Array:
	var out: Array = []
	for id: String in state["arms"].values() + state["stash"]:
		var kind: String = Rules.weapon(id).get("rounds", "") if id != "" else ""
		if kind != "" and not kind in out:
			out.append(kind)
	return out


## Asekaupassa näkyvät lajit: omien aseiden ja ne, joita on jo.
static func round_kinds() -> Array:
	return Rules.section("rounds").keys().filter(func(kind: String) -> bool: return rounds(kind) > 0 or kind in _round_kinds())


static func rounds(kind: String) -> int:
	return int(state["rounds"].get(kind, 0))


static func rounds_max(kind: String) -> int:
	return int(Rules.section("rounds")[kind]["max"])


static func buy_rounds(kind: String, amount: int) -> bool:
	if amount <= 0 or rounds(kind) + amount > rounds_max(kind) or not pay(cost(Rules.section("rounds")[kind]["price"]) * amount):
		return false
	state["rounds"][kind] = rounds(kind) + amount
	save()
	return true


static func sell_rounds(kind: String, amount: int) -> bool:
	if amount <= 0 or rounds(kind) < amount:
		return false
	state["rounds"][kind] = rounds(kind) - amount
	state["money"] = number("money") + resale("rounds", kind) * amount
	save()
	return true


## Ostettu ase tulee ladattuna.
static func _load_new(id: String) -> void:
	var kind: String = Rules.weapon(id).get("rounds", "")
	if kind != "":
		state["rounds"][kind] = mini(rounds_max(kind), rounds(kind) + int(Rules.weapon(id)["capacity"]))


## "Side  1 / 3". Heitettävistä oma määrä ja yhteisen slotin tilanne.
static func carried(id: String, called: String) -> String:
	if id in THROWN:
		return Lang.f("%s  %d (paikkoja %d / %d)", [called, number(id), throw_slot() - throw_room(), throw_slot()])
	return Lang.f("%s  %d / %d", [called, number(id), max_of(id)])


static func throw_slot() -> int:
	return int(Rules.section("campaign")["throw_slot"]) + 2 * int(effects().get("pockets", 0))


static func throw_room() -> int:
	return throw_slot() - THROWN.reduce(func(sum: int, id: String) -> int: return sum + number(id), 0)


## Heitettävä varastoon tai sieltä mukaan.
static func stow(id: String) -> bool:
	if number(id) <= 0:
		return false
	state[id] = number(id) - 1
	state["chest"][id] = int(state["chest"].get(id, 0)) + 1
	return true


static func unstow(id: String) -> bool:
	if int(state["chest"].get(id, 0)) <= 0 or throw_room() <= 0:
		return false
	state[id] = number(id) + 1
	state["chest"][id] = int(state["chest"][id]) - 1
	return true


## Montako tarviketta mahtuu mukaan.
static func max_of(id: String) -> int:
	var pockets := int(effects().get("pockets", 0))
	if id == "knife":
		return int(Rules.section("melee")["max_knives"]) + pockets * 2
	if id in THROWN:
		return number(id) + maxi(0, throw_room())
	var rules: Dictionary = Rules.section("recipes")[id] if Rules.section("recipes").has(id) else Rules.section("shop")[id]
	return int(rules["max"]) + pockets


## Asekaupan hylly ja pimeä kauppa vaihtuvat joka vuorokausi. Tarvike täydentyy, kun sen päivä tulee.
## Kartalla yksi tehtävä vie noin puolitoista päivää, joten kauppa täydentyy vastaavasti hitaammin.
static func travel_days(days: int) -> int:
	return ceili(days * float(Rules.section("world")["days"])) if state.has("clock") else days


static func restock() -> void:
	roll_guns()
	if effects().has("black"):
		var rng := RandomNumberGenerator.new()
		Dice.wake(rng)
		var kinds: Array = _for_sale()["guns"]
		state["guns"]["black"] = [Rules.roll_weapon(rng, kinds[rng.randi_range(0, kinds.size() - 1)], 2 if state.get("late", false) else int(Rules.section("tiers")["early_max"]))]
	state["armour_sale"] = Dice.part() < float(Rules.section("gear")["haarniska"]["scarce"])
	var due: Dictionary = state.get_or_add("refill", {})
	var stock: Dictionary = state.get_or_add("stock", {})
	for id: String in Rules.section("shop"):
		if number("day") >= int(due.get(id, 0)):
			due.erase(id)
			stock[id] = maxi(in_stock(id), full_stock(id))


# --- Valmistus ---

static func parts_of(id: String) -> Dictionary:
	var recipe: Dictionary = Rules.section("recipes")[id]
	return recipe["cheap"] if effects().has("cheap") and recipe.has("cheap") else recipe["parts"]


## Naulapommi vie slotista siihen käytetyn dynamiitin paikan.
static func swaps(id: String) -> bool:
	return id in THROWN and parts_of(id).keys().any(func(part: String) -> bool: return part in THROWN)


static func can_craft(id: String) -> bool:
	var recipe: Dictionary = Rules.section("recipes")[id]
	var parts := parts_of(id)
	return recipe["perk"] in state["perks"] and (number(id) < max_of(id) or swaps(id)) \
			and parts.keys().all(func(part: String) -> bool: return number(part) >= int(parts[part]))


static func craft(id: String) -> bool:
	if not can_craft(id):
		return false
	var parts := parts_of(id)
	for part: String in parts:
		state[part] = number(part) - int(parts[part])
	state[id] = mini(max_of(id), number(id) + int(Rules.section("recipes")[id].get("makes", 1)))
	save()
	return true


## Leikkaussarja kaupungissa. Taistelussa saman tekee battle.gd.
static func use_kit(id: String) -> bool:
	if number("kits") <= 0 or not id in Rules.curable(state["injuries"]):
		return false
	state["kits"] = number("kits") - 1
	_cure(id)
	state["hp"] = mini(max_hp(), number("hp") + kit_heal(max_hp(), effects(), state["injuries"]))
	save()
	return true


static func kit_heal(limit: int, with: Dictionary, hurt: Array = []) -> int:
	return roundi(limit * float(Rules.section("abilities")["kit_heal"]) * (1.0 + float(with.get("heal_bonus", 0.0))) * Rules.mending(hurt))


static func _cure(id: String) -> void:
	state["injuries"].erase(id)
	state["scars"].append(id)
	state["healed"] = number("healed") + 1


## Puinen raaja menetetyn tilalle. index -1 = pelaaja, muuten toveri.
static func fit_limb(id: String, index := -1) -> bool:
	var hurt: Array = state["injuries"] if index < 0 else state["pals"][index]["injuries"]
	var at := hurt.find(id)
	if at < 0 or not limb_price_ok(index):
		return false
	state["money"] = number("money") - limb_price()
	hurt[at] = "puukasi" if id == "kasi_pois" else "puujalka"
	save()
	return true


static func limb_price() -> int:
	return cost(Rules.section("injury")["limb_price"])


## Ilman käsiä ei voi ansaita, joten lääkäri antaa yhden puukäden velaksi. Velka on miinusta rahoissa.
static func on_credit(index := -1) -> bool:
	return index < 0 and Rules.missing(state["injuries"], "arm") == 2 and number("money") < limb_price()


static func limb_price_ok(index := -1) -> bool:
	return number("money") >= limb_price() or on_credit(index)


## Haarniska korjataan raudalla.
static func can_mend_armour() -> bool:
	return "haarniska" in state["gear"] and number("iron") > 0 and number("armour") < int(Rules.section("supplies")["armour"])


static func mend_armour() -> bool:
	if not can_mend_armour():
		return false
	state["iron"] = number("iron") - 1
	state["armour"] = mini(int(Rules.section("supplies")["armour"]), number("armour") + int(Rules.section("supplies")["armour_iron"]))
	save()
	return true


# --- Aseet ---

static func new_knife() -> Dictionary:
	return {"tier": 0, "mods": {}}


## Asekaupan hylly: arvotut ampuma-aseet ja lähitaisteluaseet. Vaihtuu joka vuorokausi.
static func roll_guns() -> void:
	var rng := RandomNumberGenerator.new()
	Dice.wake(rng)
	var kinds := _for_sale()
	state["guns"] = {"black": state["guns"]["black"]} if state.get("guns", {}).has("black") else {}
	for part: String in kinds:
		state["guns"][part] = []
		for i in int(Rules.section("tiers")["for_sale"]):
			var roll := rng.randf()
			var chance: Array = Rules.section("tiers")["chance" if state.get("late", false) else "early_chance"]
			var level := 0 if roll < chance[0] else (1 if roll < chance[0] + chance[1] else 2)
			state["guns"][part].append(Rules.roll_weapon(rng, kinds[part][rng.randi_range(0, kinds[part].size() - 1)], level))


static func _for_sale() -> Dictionary:
	var kinds := {"guns": [], "blades": []}
	for id: String in Rules.section("weapons"):
		if Rules.section("weapons")[id].has("price"):
			kinds["blades" if Rules.has_tag(id, "melee") else "guns"].append(id)
	return kinds


static func buy_from_shelf(part: String, index: int) -> bool:
	var shelf: Array = state["guns"][part]
	if index >= shelf.size() or not buy_weapon(shelf[index]):
		return false
	shelf.remove_at(index)
	save()
	return true


# --- Asesepän työt. where: ["arms", "one"], ["stash", 2] tai ["knives", 0] ---

static func gun_at(where: Array) -> String:
	var found: Variant = state[where[0]][where[1]]
	return Rules.knife_id(found) if found is Dictionary else found


static func _set_gun(where: Array, id: String) -> void:
	state[where[0]][where[1]] = {"tier": Rules.tier(id), "mods": Rules.mods(id)} if where[0] == "knives" else Rules.with_mark(id, Rules.mark(gun_at(where)))


## Arpoo yhden slotin uudelleen: sekä parannus että sen arvo vaihtuvat.
static func reroll(where: Array, mod: String) -> bool:
	var id := gun_at(where)
	var with := Rules.mods(id)
	if not with.has(mod) or Rules.broken(id) or not pay(reroll_price()):
		return false
	with.erase(mod)
	_set_gun(where, Rules.make_id(Rules.base(id), Rules.tier(id), Rules.add_mod(_dice(), Rules.base(id), with)))
	save()
	return true


static func repair_price(id: String) -> int:
	return cost(float(Rules.weapon(id)["price"]) * float(Rules.section("tiers")["repair_part"]))


## Korjattu ase muistaa korjauksen hinnan, koska myydessä sen saa takaisin.
static func repair(where: Array) -> bool:
	var id := gun_at(where)
	var price := repair_price(id)
	if not Rules.broken(id) or not pay(price):
		return false
	state[where[0]][where[1]] = Rules.with_mark(id, str(price))
	save()
	return true


static func upgrade_price(id: String) -> int:
	var rules := Rules.section("tiers")
	return cost(float(Rules.weapon(Rules.base(id))["price"]) * float(rules["price"][mini(3, Rules.tier(id) + 1)]) * float(rules["upgrade_part"]))


static func can_upgrade(id: String) -> bool:
	return id != "" and not Rules.broken(id) and Rules.tier(id) < mini(2, int(effects().get("smith", 0)))


static func upgrade(where: Array) -> bool:
	var id := gun_at(where)
	if not can_upgrade(id) or not pay(upgrade_price(id)):
		return false
	_set_gun(where, Rules.make_id(Rules.base(id), Rules.tier(id) + 1, Rules.add_mod(_dice(), Rules.base(id), Rules.mods(id))))
	save()
	return true


## Haulikosta tulee sahattu haulikko. Sopimaton parannus vaihtuu arvottuun.
static func saw(index: int) -> bool:
	if effects().get("smith", 0) < 1 or index >= state["stash"].size() or Rules.base(state["stash"][index]) != "shotgun" or Rules.broken(state["stash"][index]):
		return false
	var id: String = state["stash"][index]
	var with := Rules.mods(id)
	for mod: String in with.keys():
		if not Rules.fits(mod, "sawnoff"):
			with.erase(mod)
	while with.size() < Rules.tier(id):
		with = Rules.add_mod(_dice(), "sawnoff", with)
	_set_gun(["stash", index], Rules.make_id("sawnoff", Rules.tier(id), with))
	save()
	return true


static func _dice() -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	Dice.wake(rng)
	return rng


## Taisteluun mukaan otettavat ampuma-aseet. Toinen samanlainen saa oman tunnuksen.
static func weapons() -> Array:
	var arms: Dictionary = state["arms"]
	var out: Array = [arms["one"]] + ([arms["two"]] if arms["two"] != "" else [])
	if arms["one2"] != "" and effects().has("dual"):
		out.insert(1, arms["one2"] + (":2" if arms["one2"] == arms["one"] else ""))
	return out


static func owned(id: String) -> int:
	if id == "knife":
		return state["knives"].size()
	return state["stash"].count(id) + state["arms"].values().count(id)


## Saatu ase tyhjälle paikalle, muuten varastoon. Lähitaistelupaikka on täysi, jos on puukkoja.
static func _take_gun(id: String) -> void:
	var kind: String = Rules.weapon(id)["class"]
	if Rules.broken(id):
		state["stash"].append(id)
		return
	for slot: String in [kind] + (["one2"] if kind == "one" and effects().has("dual") else []):
		if state["arms"][slot] == "" and (kind != "melee" or state["knives"].is_empty()):
			state["arms"][slot] = id
			return
	state["stash"].append(id)


## Uusi ase tulee tyhjälle paikalle tai menee varastoon.
static func buy_weapon(id: String) -> bool:
	if Rules.base(id) == "knife" and state["knives"].size() >= max_of("knife") or not pay(cost(Rules.weapon(id)["price"])):
		return false
	if Rules.base(id) == "knife":
		state["knives"].append({"tier": Rules.tier(id), "mods": Rules.mods(id)})
	else:
		_take_gun(id)
		_load_new(id)
	save()
	return true


static func sell_price(id: String) -> int:
	if Rules.mark(id) != "":   # rikki tai korjattu: pieni osa hinnasta ja korjaus takaisin
		return floori(float(Rules.weapon(id)["price"]) * float(Rules.section("tiers")["broken_part"]) + 0.001) + int(Rules.mark(id))
	return floori(float(Rules.weapon(id)["price"]) * float(Rules.section("melee")["sell_part"]))


## Kaupan maksama hinta tarvikkeesta ("shop") tai varusteesta ("gear"). Alennukset eivät vaikuta.
## "sell" = oma hinta tavaralle, jonka voi valmistaa: puolet ostohinnasta olisi enemmän kuin aineet maksavat.
static func resale(section: String, id: String) -> int:
	if Rules.section(section)[id].has("sell"):
		return int(Rules.section(section)[id]["sell"])
	return floori(float(Rules.section(section)[id]["price"]) * float(Rules.section("melee")["sell_part"]))


## Myyty tarvike lisätään kaupan varastoon.
static func sell_item(id: String) -> bool:
	if number(id) <= 0 or not Rules.section("shop").has(id):
		return false
	state[id] = number(id) - 1
	state["stock"][id] = in_stock(id) + 1
	if in_stock(id) >= full_stock(id):
		state["refill"].erase(id)
	state["money"] = number("money") + resale("shop", id)
	save()
	return true


static func sell_gear(id: String) -> bool:
	if not id in state["gear"]:
		return false
	state["gear"].erase(id)
	state["money"] = number("money") + resale("gear", id)
	save()
	return true


static func sell_weapon(id: String) -> bool:
	if not id in state["stash"]:
		return false
	state["stash"].erase(id)
	_to_shelf(id)
	state["money"] = number("money") + sell_price(id)
	save()
	return true


## Myyty ase jää hyllyyn samana yksilönä, kunnes hylly vaihtuu.
static func _to_shelf(id: String) -> void:
	state["guns"]["blades" if Rules.has_tag(id, "melee") else "guns"].append(Rules.plain(id))   # hyllyssä kaikki on ehjää


## Tavallista puukkoa ei voi myydä.
static func sell_knife(index: int) -> bool:
	if index >= state["knives"].size() or int(state["knives"][index].get("tier", 0)) < 1:
		return false
	var id := Rules.knife_id(state["knives"][index])
	_to_shelf(id)
	state["money"] = number("money") + sell_price(id)
	state["knives"].remove_at(index)
	save()
	return true


## Ottaa aseen varastosta mukaan. slot: "one", "one2", "two" tai "melee". Vanha ase menee varastoon.
static func carry(id: String, slot: String) -> bool:
	if not id in state["stash"] or Rules.broken(id) or Rules.weapon(id)["class"] != slot.trim_suffix("2") or (slot == "one2" and not effects().has("dual")):
		return false
	var before: String = state["arms"][slot]
	state["stash"].erase(id)
	if before != "":
		state["stash"].append(before)
	state["arms"][slot] = id
	save()
	return true


## Puukot lähitaistelupaikalle. Lyömäase menee varastoon. Puukot ovat mukana aina, kun lyömäasetta ei ole.
static func carry_knives() -> bool:
	if state["arms"]["melee"] == "" or state["knives"].is_empty():
		return false
	state["stash"].append(state["arms"]["melee"])
	state["arms"]["melee"] = ""
	save()
	return true


static func buy_gear(id: String) -> bool:
	if id in state["gear"] or not pay(cost(Rules.section("gear")[id]["price"])):
		return false
	state["gear"].append(id)
	if id == "haarniska":
		state["armour"] = int(Rules.section("supplies")["armour"])
		state["armour_sale"] = false
	save()
	return true


static func heal_injury(id: String) -> bool:
	if not id in Rules.curable(state["injuries"]) or not pay(doctor_price()):
		return false
	_cure(id)
	save()
	return true


## Tehtävien välissä voi nukkua vain kerran. Muuten kauppojen valikoimaa voisi vaihtaa loputtomasti.
static func can_sleep() -> bool:
	return not state.get("slept", false)


## Yö saluunassa: täydet HP:t, uusi päivä ja uudet tehtävät.
## home: oma sänky farmilla, ilmainen.
static func rest(home := false) -> bool:
	if not can_sleep() or (home and not has_room("bed")) or not pay(0 if home else rest_price()):
		return false
	state["slept"] = true
	if not home:
		state["deeds"].erase("free_night")
	_next_day()
	each_hero(func() -> void: state["hp"] = max_hp())
	save()
	return true


## Ilmainen yö tallissa, jotta rahaton pelaaja ei jää jumiin.
static func sleep_rough() -> bool:
	if not can_sleep():
		return false
	state["slept"] = true
	_next_day()
	each_hero(func() -> void: state["hp"] = mini(max_hp(), number("hp") + int(Rules.section("campaign")["rough_heal"])))
	save()
	return true


static func _next_day() -> void:
	state["day"] = number("day") + 1
	if state.has("clock"):
		state["clock"] = float(Rules.section("world")["morning"])
	restock()
	_renew_bosses()
	_roll_due()


# --- Tason 0 bossit: nimetyt, jotka eivät ole vielä kasvaneet ---

static func _level0() -> int:
	return state["bosses"].size() + rivals().filter(func(foe: Dictionary) -> bool: return int(foe["kills"]) == 0).size()


static func _add_boss() -> Dictionary:
	var foe: Dictionary = load("res://scripts/foes.gd").new_boss(state["setting"])   # foes.gd lataa tämän tiedoston
	state["bosses"].append(foe)
	return foe


static func fill_bosses() -> void:
	while _level0() < int(Rules.section("nemesis")["level0"]):
		_add_boss()


## Kun bosseja on alle kolme, uusi ilmestyy joka kuudes vuorokausi.
static func _renew_bosses() -> void:
	if _level0() >= int(Rules.section("nemesis")["level0"]):
		state.erase("boss_wait")
		return
	state["boss_wait"] = int(state.get("boss_wait", -1)) + 1
	if number("boss_wait") >= int(Rules.section("nemesis")["renew_days"]):
		state["boss_wait"] = 0
		var foe := _add_boss()
		tell("Uusi etsintäkuulutus: %s, %d $", [foe["name"], bounty(foe)])


## Ilmoitus, joka näkyy kaupungissa kerran.
static func tell(text: String, parts: Array = []) -> void:
	var words := text if parts.is_empty() else text % parts
	state["notice"] = state["notice"] + "\n" + words if state.has("notice") else words
	state["notices"] = state.get("notices", []) + [[text, parts]]


## Odottavat ilmoitukset valitulla kielellä. Tyhjentää ne. Vanhassa tallennuksessa on vain valmis teksti.
static func notice() -> String:
	var text: String = Lang.t(state["notice"])
	if state.has("notices"):
		text = Lang.join("\n", state["notices"].map(func(one: Array) -> String: return Lang.t(one[0]) if one[1].is_empty() else Lang.f(one[0], one[1])))
	state.erase("notice")
	state.erase("notices")
	return text


# --- Oma farmi ---

static func has_room(id: String) -> bool:
	return id in state.get("farm", [])


# Rakennustarvikkeet ovat farmilla valmiina (kohta 186).

static func material(id: String) -> int:
	return int(state["materials"].get(id, 0))


## Mitä huoneesta vielä puuttuu: {"planks": 4}.
static func lacking(id: String) -> Dictionary:
	var out := {}
	var needs: Dictionary = Rules.section("farm")[id]["needs"]
	for what: String in needs:
		if material(what) < int(needs[what]):
			out[what] = int(needs[what]) - material(what)
	return out


static func material_price(id: String) -> int:
	return cost(int(Rules.section("building")[id]["price"]) * int(Rules.section("supplies")["batch"]))


static func buy_material(id: String) -> bool:
	if not pay(material_price(id)):
		return false
	state["materials"][id] = material(id) + int(Rules.section("supplies")["batch"])
	save()
	return true


## Voitetusta tehtävästä tulee tarvikkeita farmille, kunnes kaikki huoneet on rakennettu.
static func _material_reward(difficulty: int) -> Dictionary:
	if Rules.section("farm").keys().all(has_room):
		return {}
	var luck := _dice()
	var out := {}
	var kinds: Array = Rules.section("building").keys()
	for i in 2:
		var id: String = kinds[luck.randi_range(0, kinds.size() - 1)]
		var span: Array = Rules.section("supplies")["reward"]
		out[id] = out.get(id, 0) + luck.randi_range(int(span[0]), int(span[1])) + difficulty - 1
	for id: String in out:
		state["materials"][id] = material(id) + out[id]
	return out


static func build(id: String) -> bool:
	if has_room(id) or not lacking(id).is_empty() or not pay(int(Rules.section("farm")[id]["price"])):
		return false
	for what: String in Rules.section("farm")[id]["needs"]:
		state["materials"][what] = material(what) - int(Rules.section("farm")[id]["needs"][what])
	state["farm"].append(id)
	save()
	return true


static func rest_price() -> int:
	return 0 if state["deeds"].has("free_night") else cost(Rules.section("campaign")["rest_price"])


static func reroll_price() -> int:
	return cost(Rules.section("farm")["forge"]["reroll"] if has_room("forge") else Rules.section("tiers")["reroll"])


static func doctor_price() -> int:
	return cost(float(reputation()["doctor"]) * float(Rules.section("farm")["clinic"]["doctor"] if has_room("clinic") else Rules.section("campaign")["doctor_price"]))


static func horse_turns() -> int:
	return int(Rules.section("farm")["stable"]["horse_turns"] if has_room("stable") else Rules.section("abilities")["horse_turns"])


# --- Prologi ---

static func prologue_path() -> String:
	return grave_path.trim_suffix(".json") + "_prologi.json"


## Prologin voi ohittaa, kun sen on pelannut tai kun pelissä on jo hahmoja.
static func prologue_seen() -> bool:
	return FileAccess.file_exists(prologue_path()) or has_save() or not graves().is_empty()


static func mark_prologue() -> void:
	var file := FileAccess.open(prologue_path(), FileAccess.WRITE)
	if file != null:
		file.store_string("{}")


# --- Kaupunki muistaa teot ---

## Kirjaa hyvän teon. Palauttaa pankin maksaman koron.
## freed: vapautettu ihminen {"woman", "look"}.
static func _remember_deed(objective: String, freed_one: Dictionary = {}) -> int:
	var deeds: Dictionary = state["deeds"]
	if not objective in ["rescue", "hanging", "person", "guard", "cart", "farmers", "sheriff"]:
		return 0
	deeds["helped"] = int(deeds.get("helped", 0)) + 1
	var called := ""
	if objective in ["rescue", "hanging", "person"]:
		called = _settle_in(freed_one)
	match objective:
		"rescue", "hanging":
			if not deeds.has("barman"):
				deeds["barman"] = called
				deeds["free_night"] = true
		"person":
			deeds["friend"] = called
		"guard":
			if not deeds.has("interest"):
				deeds["interest"] = true
				var rules := Rules.section("deeds")
				return mini(int(rules["interest_max"]), roundi(number("money") * float(rules["interest"])))
	return 0


## Kaupunkiin muuttaneet vapautetut: {"name", "woman", "look"}. Vanhassa tallennuksessa on vain nimiä.
static func freed() -> Array:
	var deeds: Dictionary = state["deeds"]
	if not deeds.has("freed"):
		deeds["freed"] = ["barman", "friend"].filter(func(key: String) -> bool: return deeds.has(key)).map(func(key: String) -> Dictionary: return {"name": deeds[key]}.merged(Looks.known(deeds[key])))
	return deeds["freed"]


## Kuollut toveri ei enää asu kaupungissa.
static func _mourn(called: String) -> void:
	state["deeds"]["freed"] = freed().filter(func(one: Dictionary) -> bool: return one["name"] != called)
	for key: String in ["barman", "friend"]:
		if state["deeds"].get(key, "") == called:
			state["deeds"].erase(key)


## Antaa vapautetulle nimen, jota kenelläkään muulla kaupunkilaisella ei ole.
static func _settle_in(person: Dictionary) -> String:
	var dice := _dice()
	var one := person if person.has("look") else Looks.stranger(dice)
	var called := ""
	for i in 30:
		called = " ".join(Rules.roll_name(dice, one["woman"]))
		if not freed().any(func(other: Dictionary) -> bool: return other["name"] == called):
			break
	freed().append({"name": called, "woman": one["woman"], "look": one["look"]})
	return called


# --- Tehtävät ---

## Nämä viedään kaupunkiin ennen palkkiota (kohta 194).
const CARRY := {"loot": "Kassakaapin saalis", "bank": "Pankin rahat", "info": "Asiakirjat", "horse": "Hevonen", "wagon": "Vankkurit", "train": "Junan saalis", "rescue": "Vapautettu vanki", "hanging": "Pelastettu tuomittu"}


## Kaupunkiin tultaessa: palkkiot kuljetuksista.
static func deliver() -> void:
	for cargo: Dictionary in state.get("cargo", []):
		state["money"] = number("money") + int(cargo["money"])
		state["earned"] = number("earned") + int(cargo["money"])
		_remember_deed(cargo["what"], cargo["freed"])
		tell(Lang.f("Perillä: %s. Palkkio %d $", [Lang.t(CARRY[cargo["what"]]), int(cargo["money"])]))
	state.erase("cargo")


const MAX_TAKEN := 3      # hyväksyttyjä tehtäviä kerralla (kohta 202)


static func taken() -> Array:
	return state["missions"].filter(func(m: Dictionary) -> bool: return m.get("taken", false))


## Hyväksyy tehtävän tai luopuu siitä.
static func take(i: int, yes := true) -> void:
	var mission: Dictionary = state["missions"][i]
	if not yes:
		mission.erase("taken")
	elif taken().size() < MAX_TAKEN:
		mission["taken"] = true
	save()


## Hyväksytyt tehtävät säilyvät, muut vaihtuvat. only_done: vain tehty tehtävä vaihtuu uuteen.
static func roll_missions(only_done := false) -> void:
	var rng := _dice()
	var places := PLACES.duplicate()
	var kept: Array = state["missions"].filter(func(m: Dictionary) -> bool: return not m.get("started", false) and (only_done or m.get("taken", false)))
	if not only_done:
		state["rolled"] = number("day")
	for mission: Dictionary in kept:
		places.erase(mission["place"])
	state["missions"] = []
	for id: String in state["story"]:
		var step: Dictionary = state["story"][id]
		if step["won"]:
			continue
		var old := kept.filter(func(m: Dictionary) -> bool: return m["series"] == id)
		if not old.is_empty():
			state["missions"].append(old[0])
			continue
		var done := mini(int(step["done"]), story_length())
		var boss: Dictionary = Rules.section("bosses")[id]
		# Sarjan viimeinen tehtävä on aina leirin sijainnin varastaminen.
		var objective := "boss" if done == story_length() else ("info" if done == story_length() - 1 else _roll_objective(rng))
		var mission := _new_mission(rng, objective, int(Rules.section("story")["skulls"][done]), places, boss["at"])
		mission["series"] = id
		if objective == "boss":
			mission["boss"] = boss["name"]
			mission["kind"] = boss["kind"]
			mission["biome"] = boss["biome"]
			mission["place"] = Maps.NAMES[boss["kind"]]
		state["missions"].append(mission)
	# Sivutehtävät. Pelaaja arvioi itse, mihin on valmis.
	var spots := [[0.31, 0.47], [0.69, 0.47], [0.5, 0.8]]
	# Yksinäiselle seikkailijalle on aina tarjolla ainakin yksi pelastustehtävä (kohta 180).
	var free := [0, 1, 2].filter(func(n: int) -> bool: return not kept.any(func(m: Dictionary) -> bool: return int(m.get("slot", -1)) == n))
	var has_rescue := _rescues() > 0 or kept.any(func(m: Dictionary) -> bool: return m["objective"] in RESCUES)
	var saved: int = free[rng.randi_range(0, free.size() - 1)] if state["pals"].is_empty() and not has_rescue and not free.is_empty() else -1
	for i in 3:
		var old := kept.filter(func(m: Dictionary) -> bool: return int(m.get("slot", -1)) == i)
		if not old.is_empty():
			state["missions"].append(old[0])
			continue
		var limits: Array = Rules.section("story")["side"][i]
		var skulls := rng.randi_range(int(limits[0]), int(limits[1]))
		var pool := hidden_bosses()
		var hunt := i != saved and not pool.is_empty() and skulls >= int(Rules.section("nemesis")["hunt_skulls"]) and rng.randf() < float(Rules.section("nemesis")["hunt"])
		state["missions"].append(_new_mission(rng, "hunt" if hunt else RESCUES[rng.randi_range(0, RESCUES.size() - 1)] if i == saved else _roll_objective(rng), skulls, places, spots[i]))
		state["missions"][-1]["slot"] = i
		if hunt:
			state["missions"][-1]["boss"] = pool[rng.randi_range(0, pool.size() - 1)]["name"]
	for mission: Dictionary in state["missions"]:
		if not mission in kept:
			_split(mission)
	var shown := shown_rivals()
	for i in shown.size():
		var old := kept.filter(func(m: Dictionary) -> bool: return m.get("rival", "") == shown[i]["name"] or (m["objective"] == "nemesis" and m["boss"] == shown[i]["name"]))
		if not old.is_empty():
			state["missions"].append(old[0])
			continue
		state["missions"].append(_rival_mission(rng, places, shown[i], Rules.section("nemesis")["at"][i]))
	# Kaupassa on dynamiittia, kun kartalla on sitä vaativa tehtävä (kohta 204).
	if state.has("stock") and state["missions"].any(needs_tnt):
		state["stock"]["tnt"] = maxi(in_stock("tnt"), 3)


## Hahmon tappaja omalla merkillään kartalla. Pääkallot ovat samat kuin kuolemassa.
## Merkittävällä bossilla on oma haara: viimeistä edellinen tehtävä paljastaa leirin, ja viimeinen on taistelu häntä vastaan.
static func _rival_mission(rng: RandomNumberGenerator, places: Array, foe: Dictionary, at: Array) -> Dictionary:
	if foe.get("major", false):
		var done := branch_done()
		var last := branch_length() - 1
		if done < last:
			var step := _new_mission(rng, "info" if done == last - 1 else _roll_objective(rng), int(Rules.section("nemesis")["branch"][done]), places, at)
			step["rival"] = foe["name"]
			return step
	var mission := _new_mission(rng, "nemesis", int(Rules.section("nemesis")["branch"][-1]) if foe.get("major", false) else maxi(int(foe["skulls"]), int(Rules.section("nemesis")["least_skulls"])), places, at)
	mission["boss"] = foe["name"]
	mission["place"] = foe["name"]
	return mission


## Osa sivutehtävistä on moniosaisia (kohta 183): ensin kanjonin silta, tai luolan suuaukko ja luola.
static func _split(mission: Dictionary) -> void:
	if whole or mission["series"] != "" or mission["objective"] == "hunt" or _seeded(mission, "osat") >= float(Rules.section("missions")["parts"]["chance"]):
		return
	mission["way"] = "canyon" if _seeded(mission, "reitti") < 0.5 else "cave"


## Mitkä kentät ovat ennen varsinaista tehtävää.
static func _way(mission: Dictionary) -> Array:
	return {"canyon": ["canyon"], "cave": ["cavemouth", "tunnel"]}.get(mission.get("way", ""), [])


## Montako osaa tehtävässä on.
static func parts_of_mission(mission: Dictionary) -> int:
	return int(mission.get("parts", _way(mission).size() + 1))


## Moniosaisen tehtävän ensimmäinen osa. Jokaisessa osassa "next" on seuraava osa. Alku on pääkallon helpompi.
static func _first_part(mission: Dictionary) -> Dictionary:
	var way := _way(mission)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([int(mission["seed"]), "osien kentät"])
	var out := mission.duplicate(true)
	out.merge({"part": way.size() + 1, "parts": way.size() + 1}, true)
	for i in range(way.size() - 1, -1, -1):
		var skulls := maxi(1, int(mission["difficulty"]) - 1)
		var step := _new_mission(dice, way[i], skulls, PLACES.duplicate(), [mission["x"], mission["y"]])
		step.merge({"next": out, "part": i + 1, "parts": way.size() + 1, "place": mission["place"], "hour": mission["hour"], "weather": "" if way[i] == "tunnel" else weather_of(mission),
			"challenge": "", "elite": false, "named": false, "biome": Maps.biome_for(step["kind"], mission["biome"])}, true)
		out = step
	return out


## Jatketaan seuraavaan osaan.
static func go_on() -> Dictionary:
	state["counted"] = true
	save()
	return state["mission"]


## Osan jälkeen voi palata kaupunkiin. Saalis säilyy.
static func turn_back() -> void:
	state["mission"] = {}
	state["tries"] = number("tries") + 1
	state.erase("slept")
	roll_missions(true)
	save()


static func _rescues() -> int:
	return state["missions"].filter(func(m: Dictionary) -> bool: return m["objective"] in RESCUES).size()


static func _roll_objective(rng: RandomNumberGenerator) -> String:
	var full := _rescues() >= int(Rules.section("social")["rescues"])
	var options: Array = Rules.section("objectives").keys().filter(func(id: String) -> bool: return id != "boss" and not Rules.section("objectives")[id].get("special", false) and not (full and id in RESCUES))
	return options[rng.randi_range(0, options.size() - 1)]


## Palkkio ennen perkkejä ja lisiä.
static func base_reward(objective: String, skulls: int) -> int:
	return roundi(float(Rules.section("campaign")["rewards"][clampi(skulls, 1, 5) - 1]) * float(Rules.section("objectives")[objective]["bonus"]) / 5.0) * 5 + int(Rules.section("objectives")[objective].get("extra", 0))


## Vaatiiko tehtävä omaa dynamiittia (kohta 204).
static func needs_tnt(mission: Dictionary) -> bool:
	return mission["objective"] == "demolition" or "cavemouth" in _way(mission)


static func mission_xp(skulls: int) -> int:
	return int(Rules.section("campaign")["mission_xp"][clampi(skulls, 1, 5) - 1])


static func _new_mission(rng: RandomNumberGenerator, objective: String, skulls: int, places: Array, at: Array) -> Dictionary:
	var goal: Dictionary = Rules.section("objectives")[objective]
	var kinds: Array = goal.get("kinds", Maps.KINDS)
	var kind: String = kinds[rng.randi_range(0, kinds.size() - 1)]
	var biome: String = Biomes.OPEN[rng.randi_range(0, Biomes.OPEN.size() - 1)]
	return {
		"kind": kind, "biome": Maps.biome_for(kind, biome), "objective": objective,
		"difficulty": skulls, "seed": rng.randi_range(1, 99999), "hour": rng.randi_range(6, 22), "series": "", "boss": "",
		"reward": base_reward(objective, skulls),
		"place": places.pop_at(rng.randi_range(0, places.size() - 1)),
		"x": float(at[0]) + rng.randf_range(-0.02, 0.02), "y": float(at[1]) + rng.randf_range(-0.02, 0.02),
	}


static func goal_text(mission: Dictionary) -> String:
	var text: String = Rules.section("objectives")[mission["objective"]]["text"]
	return Lang.f(text, mission["boss"]) if mission["objective"] in ["boss", "nemesis"] else Lang.t(text)


## Harjoituksen ja päivän haasteen väijytykseen lainattavat ansalangat.
static func traps(skulls: int) -> int:
	return int(Rules.section("objectives")["ambush"]["traps"][clampi(skulls, 1, 5) - 1])


## Säätila ja haaste lasketaan tehtävän siemenluvusta, joten ne koskevat myös vanhoja tallennuksia.
static func weather_of(mission: Dictionary) -> String:
	if mission.has("weather"):
		return mission["weather"]
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([int(mission["seed"]), "sää"])
	if mission["objective"] in ["boss", "burn"] or dice.randf() >= float(Rules.section("weather")["chance"]):
		return ""
	return "storm" if mission["biome"] in ["aavikko", "punakallio"] else "rain"


## Eliittikenttä: puolet vihollisista, tuplasti perkkejä. Pomot, nemesis ja väijytys tiellä eivät ole eliittejä.
static func elite_of(mission: Dictionary) -> bool:
	if mission.has("elite"):
		return mission["elite"]
	return _ordinary(mission) and not mission.has("road") and _seeded(mission, "eliitti") < float(Rules.section("elite")["chance"])


## Onko kentässä nimetty vihollinen?
static func named_of(mission: Dictionary) -> bool:
	if mission.has("named"):
		return mission["named"]
	return _ordinary(mission) and not hidden_bosses().is_empty() and _seeded(mission, "nimetty") < float(Rules.section("named")["chance"].get(str(int(mission["difficulty"])), 0.0))


## Tehtävän oma bossi. Tyhjä = uusi.
static func target_foe(mission: Dictionary) -> Dictionary:
	return known_boss(mission.get("boss", ""))


## Kuka elossa oleva bossi on kentän nimetty: viimeksi karannut on aina seuraava. Lähtiessä valinta tallentuu tehtävään, joten lataus ei vaihda häntä.
static func named_foe(mission: Dictionary) -> Dictionary:
	if mission.has("foe"):
		return known_boss(mission["foe"])
	var pool := hidden_bosses()
	for foe: Dictionary in pool:
		if foe["name"] == state.get("fled", ""):
			return foe
	return pool[mini(int(_seeded(mission, "kuka") * pool.size()), pool.size() - 1)] if not pool.is_empty() else {}


static func _ordinary(mission: Dictionary) -> bool:
	return Rules.section("objectives")[mission["objective"]]["group"] not in ["boss", "prologue"]


static func _seeded(mission: Dictionary, what: String) -> float:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([int(mission.get("seed", 0)), what])
	return dice.randf()


## Montako vihollista vaikeus tuo tehtävään lisää (Vaikea: yksi jokaista pääkalloa kohti).
static func extra_foes(mission: Dictionary) -> int:
	var extra: Array = Rules.section("settings")[state.get("setting", "normal")].get("extra_foes", [])
	if extra.is_empty() or Rules.section("objectives")[mission["objective"]]["group"] == "prologue":
		return 0
	return int(extra[clampi(int(mission["difficulty"]), 1, extra.size()) - 1])


## "Vihollisia 2-4", eliittikentässä puolet.
static func enemy_text(mission: Dictionary) -> String:
	var more := extra_foes(mission)
	var counts: Array = Rules.section("difficulty")[str(int(mission["difficulty"]))]["enemies"].map(func(n: float) -> int: return Rules.elite_count(int(n) + more) if elite_of(mission) else int(n) + more)
	if has_partner():
		counts = counts.map(func(n: int) -> int: return n + ceili(n * float(Rules.section("partner")["foes"])))
	return Lang.f("Vihollisia %d", counts[0]) if counts[0] == counts[1] else Lang.f("Vihollisia %d-%d", counts)


static func challenge_of(mission: Dictionary) -> String:
	if mission.has("challenge"):
		return mission["challenge"]
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([int(mission["seed"]), "haaste"])
	var group: String = Rules.section("objectives")[mission["objective"]]["group"]
	if group == "boss" or dice.randf() >= float(Rules.section("challenge")["chance"]):
		return ""
	var fit: Array = Rules.section("challenges").keys().filter(func(id: String) -> bool: return not group in Rules.section("challenges")[id]["not"])
	return fit[dice.randi_range(0, fit.size() - 1)]


static func is_night(hour: float) -> bool:
	var night: Array = Rules.section("alert")["night"]
	return fposmod(hour, 24.0) >= float(night[0]) or fposmod(hour, 24.0) < float(night[1])


## Palauttaa tehtävän, johon matka päättyy: se voi olla jengin väijytys matkalla.
static func travel(mission: Dictionary) -> Dictionary:
	var trap := _road_trap(mission)
	if trap.is_empty():   # aloitettu tehtävä poistuu kirjasta
		for other: Dictionary in state["missions"]:
			if other["place"] == mission["place"] and other["seed"] == mission["seed"]:
				other.erase("taken")
				other["started"] = true
	state["mission"] = trap if not trap.is_empty() else _first_part(mission) if mission.has("way") and not mission.has("part") else mission
	if named_of(state["mission"]) and not named_foe(state["mission"]).is_empty():
		state["mission"]["foe"] = named_foe(state["mission"])["name"]
		if state["mission"]["foe"] == state.get("fled", ""):
			state.erase("fled")
	state["counted"] = true   # tästä lähtien kesken jättäminen on ironmanissa pako
	save()
	return state["mission"]


## Onko kesken oleva tehtävä sellainen, jonka jättäminen lasketaan paoksi?
static func leaving_counts() -> bool:
	return state.get("ironman", false) and state.get("counted", false) and not state.get("mission", {}).is_empty()


## Ironman: kesken jätetty taistelu on pako. Hahmo selviää 1 HP:lla ja saa yhden vamman.
static func abandon() -> void:
	var all := Rules.section("injuries")
	var hurt: Array = state["injuries"].duplicate()
	var options := all.keys().filter(func(id: String) -> bool: return all[id].get("only", "") != "fire" and Rules.fits_injury(id, hurt))
	var words := "Jätit taistelun kesken, joten se laskettiin paoksi. 1 HP, "
	var name := ""
	if not options.is_empty():
		var id: String = options[Dice.number() % options.size()]
		hurt.append(id)
		name = all[id]["name"].to_lower()
	if name == "":
		tell(words + "ei uutta vammaa")
	else:
		tell(words + "vamma: %s", [name])
	finish({"outcome": "flee", "kills": 0, "healed": 0, "hp": 1, "tnt": number("tnt"), "bandages": number("bandages"), "kits": number("kits"), "injuries": hurt})


## Kun saman pomon sarjasta on tehty 5 tehtävää, jengi väijyttää kerran matkalla muualle.
static func gang_due(mission: Dictionary) -> String:
	var rules := Rules.section("road")
	for id: String in state["story"]:
		var step: Dictionary = state["story"][id]
		if int(step["done"]) < int(rules["after"]) or step["won"] or id in state["road"] or mission.get("series", "") == id or mission.has("road"):
			continue
		state["road"].append(id)
		return id
	return ""


static func _road_trap(mission: Dictionary) -> Dictionary:
	var id := "" if state.has("at") else gang_due(mission)   # kartalla jengi ajaa takaa (world.gd)
	if id == "":
		return {}
	var trap := _new_mission(_dice(), "kill", int(Rules.section("road")["skulls"]), PLACES.duplicate(), [mission["x"], mission["y"]])
	trap.merge({"road": mission, "gang": id, "reward": 0, "weather": "", "challenge": "", "place": "Väijytys tiellä", "hour": mission["hour"], "biome": mission["biome"]}, true)
	return trap


# --- Kartta (kohta 188) ---

## Hylätyn paikan tarvikkeet, myös farmille. Palauttaa löydöt sanoina.
static func search_ruin() -> String:
	var luck := _dice()
	var loot := {}
	for i in int(Rules.section("world")["loot"]):
		var id := roll_kind(luck)
		loot[id] = loot.get(id, 0) + 1
	var kept := _keep_loot(loot)
	var words: Array = kept.keys().map(func(id: String) -> String: return Lang.f("%s %d", [item_name(id).to_lower(), kept[id]]))
	var extra := _material_reward(1)
	words += extra.keys().map(func(id: String) -> String: return Lang.f("%s %d", [Rules.section("building")[id]["name"].to_lower(), extra[id]]))
	return Lang.join(", ", words)


## Aika kuluu kartalla. Vuorokauden vaihtuessa kaupat täydentyvät, mutta tehtävät eivät vaihdu kesken matkan.
static func pass_hours(time: float) -> void:
	state["clock"] = float(state.get("clock", float(Rules.section("world")["morning"]))) + time
	while float(state["clock"]) >= 24.0:
		state["clock"] = float(state["clock"]) - 24.0
		state["day"] = number("day") + 1
		restock()
		_renew_bosses()
		_roll_due()


## Tehtävät vaihtuvat muutaman päivän välein (kohta 196).
static func _roll_due() -> void:
	if state["mission"].is_empty() and number("day") - int(state.get("rolled", number("day"))) >= int(Rules.section("missions")["new_days"]):
		roll_missions()


## Taistelu kartalla kohdattua ryhmää vastaan sen maaston kentällä.
static func band_mission(band: Dictionary, biome: String) -> Dictionary:
	var out := _new_mission(_dice(), "hunt" if band["kind"] == "boss" else "kill", int(band["skulls"]), PLACES.duplicate(), [0.5, 0.5])
	if band.has("cargo"):
		out["cargo"] = true
	out.merge({"band": int(band["id"]), "kind": {"metsa": "forest_camp", "vuoristo": "hill_camp"}.get(biome, "bandit_camp"), "biome": biome, "hour": int(state["clock"]),
			"gang": band.get("gang", ""), "boss": band.get("boss", ""), "challenge": "", "place": "Kohtaaminen matkalla", "elite": false}, true)
	out["reward"] = roundi(float(out["reward"]) * (1.0 if band["kind"] == "boss" else float(Rules.section("world")["band_reward"])) / 5.0) * 5
	return out


## Hahmon omat tiedot taistelun jälkeen.
static func _keep_own(result: Dictionary) -> void:
	for key: String in ["hp", "tnt", "bandages", "kits", "injuries"]:
		state[key] = result[key]
	state["scars"] = result.get("scars", state["scars"])
	if effects().has("steel"):
		state["armour"] = int(result.get("armour", state["armour"]))
	for key: String in result.get("items", {}):
		state[key] = int(result["items"][key])
	for kind: String in result.get("rounds", {}):
		state["rounds"][kind] = clampi(int(result["rounds"][kind]), 0, rounds_max(kind))
	state["knives"] = result.get("knives", state["knives"])   # ennen saalista: muuten saaliin puukko katoaisi
	state["healed"] = number("healed") + int(result["healed"])
	_add_tally(result.get("tally", {}))


## Palauttaa uudet tappopuun pisteet.
static func _count_kills(kills: int) -> int:
	var per_point := int(Rules.section("campaign")["kills_per_point"])
	var points := (number("kills") + kills) / per_point - number("kills") / per_point
	state["kill_points"] = number("kill_points") + points
	if points > 0:
		_light_sun(["dusk_icon", "dusk_tree"])
	state["kills"] = number("kills") + kills
	return points


## result: outcome "win" | "flee" | "death", kills, hp, tnt, bandages, kits, injuries, healed. Palauttaa yhteenvedon.
static func finish(result: Dictionary) -> Dictionary:
	var mission: Dictionary = state["mission"]
	var rules := Rules.section("campaign")
	var out := {"money": 0, "xp": 0, "levels": 0, "kill_points": 0}
	if result["outcome"] == "death":
		active = false
		if state["ironman"]:
			forget_boss(result.get("slain", ""))
			state["kills"] = number("kills") + int(result.get("kills", 0))
			bury(result.get("killer", ""), result.get("tally", {}), result.get("cause", ""), false, result.get("slayer", {}))
		return out
	_keep_own(result)
	if not state["injuries"].is_empty():
		meet("vammat")
	if result.has("lost"):
		_lose_partner(result["lost"])
	elif result.has("partner"):
		swap_hero()
		_keep_own(result["partner"])
		swap_hero()
	if mission["objective"] == "boss" and mission.get("series", "") != "":
		meet("boss_" + mission["series"])
	out["loot"] = _keep_loot(result.get("loot", {}))
	state["fallen"] = []
	var level := number("level")
	var difficulty := int(mission["difficulty"])
	var xp := (int(result["kills"]) + int(result.get("partner", {}).get("kills", 0)) + int(result.get("team_kills", 0))) * int(rules["kill_xp"])
	if result["outcome"] == "win" and mission.has("road"):
		xp += mission_xp(difficulty)
		var guns: Array = Rules.section("weapons").keys().filter(func(id: String) -> bool: return Rules.section("weapons")[id].has("price"))
		var luck := _dice()
		var prize := Rules.roll_weapon(luck, guns[luck.randi_range(0, guns.size() - 1)], int(Rules.section("road")["tier"]))
		if not _keep_loot({"guns": [prize]}).is_empty():
			out["loot"]["guns"] = out["loot"].get("guns", []) + [prize]
	elif result["outcome"] == "win":
		out["money"] = reward_of(mission)
		var cut := mini(int(out["money"]), roundi(int(out["money"]) * int(result.get("betrayed", 0)) * float(Rules.section("missions")["innocent_cut"])))
		if cut > 0:
			out["betrayed"] = cut
			out["money"] -= cut
		if result.get("challenge", false):
			out["challenge"] = roundi(int(out["money"]) * float(Rules.section("challenge")["bonus"]))
			out["money"] += out["challenge"]
		xp += mission_xp(difficulty)
		state["wins"] = number("wins") + int(not mission.has("next") and not mission.has("band"))
		if not mission.has("next") and not mission.has("band"):
			var sent := _material_reward(difficulty)
			if not sent.is_empty():
				out["materials"] = sent
		state["late"] = state.get("late", false) or difficulty >= int(Rules.section("tiers")["shop_skulls"])   # kauppoihin tulee tason II aseita
		if mission["objective"] == "treasure":
			var found := _keep_loot(roll_treasure(_dice(), difficulty))
			for id: String in found:
				out["loot"][id] = out["loot"].get(id, []) + found[id] if id == "guns" else int(out["loot"].get(id, 0)) + int(found[id])
		if mission.has("rival"):
			state["branch"] = {"name": mission["rival"], "done": branch_done() + 1}
			out["branch"] = mission["rival"]
		var series: String = mission.get("series", "")
		if series != "" and state["story"].has(series):
			var step: Dictionary = state["story"][series]
			step["done"] = int(step["done"]) + 1
			step["won"] = mission["objective"] == "boss"
			if step["won"]:
				state["fallen"].append(_story_poster(series, reward_of(mission), true))
			out["story"] = series
			out["camp_found"] = int(step["done"]) == story_length()
			out["victory"] = step["won"] and beaten() == state["story"].size()
	var carried: bool = result["outcome"] == "win" and state.has("at") and CARRY.has(mission["objective"]) and not mission.has("band") and not mission.has("road")
	if carried:
		state.get_or_add("cargo", []).append({"what": mission["objective"], "money": out["money"], "freed": result.get("freed", {})})
		out["deliver"] = out["money"]
		out["money"] = 0
	elif mission.has("cargo") and result["outcome"] != "win" and not state.get("cargo", []).is_empty():
		out["robbed"] = CARRY[state["cargo"][-1]["what"]]
		state["cargo"].pop_back()
	var slain := known_boss(result.get("slain", mission["boss"] if mission["objective"] in ["nemesis", "hunt"] and result["outcome"] == "win" else ""))
	if not slain.is_empty():
		if result["outcome"] == "win" and not _keep_loot({"guns": guns_of(slain)}).is_empty():
			out["loot"]["guns"] = out["loot"].get("guns", []) + guns_of(slain)
		forget_boss(slain["name"])
		state["fallen"].append(_poster(slain, true))
		if result.get("ours", true):
			out["bounty"] = bounty(slain)
			out["money"] += out["bounty"]
	if not result.get("escaped", {}).is_empty():
		remember_boss(result["escaped"])
		state["fled"] = result["escaped"]["name"]
	out["money"] += int(result.get("ransom", 0))
	if result.has("pals"):
		for pal: Dictionary in state["pals"]:
			if not result["pals"].any(func(other: Dictionary) -> bool: return other["seed"] == pal["seed"]):
				_mourn(name_of(pal))
		state["pals"] = result["pals"]
	state["money"] = number("money") + int(out["money"])
	var goes_on: bool = result["outcome"] == "win" and mission.has("next")
	if result["outcome"] == "win" and not mission.has("road") and not mission.has("band") and not goes_on and not carried:
		var interest := _remember_deed(mission["objective"], result.get("freed", {}))
		if interest > 0:
			out["interest"] = interest
			out["money"] += interest
			state["money"] = number("money") + interest
	state["earned"] = number("earned") + int(out["money"])
	out["kill_points"] = _count_kills(int(result["kills"]))
	if mission.has("next"):
		xp = 0   # välikentät ovat vain matkustusta
	out["team_xp"] = xp   # toverit eivät hyödy pelaajan perkeistä
	out["xp"] = add_xp(xp)
	out["levels"] = number("level") - level
	if result.has("partner"):
		swap_hero()
		level = number("level")
		out["partner"] = {"name": name_of(state), "kill_points": _count_kills(int(result["partner"]["kills"])), "xp": add_xp(xp), "levels": number("level") - level}
		swap_hero()
	state["mission"] = mission["next"] if goes_on else {}
	state.erase("counted")
	state["reputation"] = clampi(number("reputation") + int(result.get("reputation", 0)), -100, 100)
	if reputation()["name"] != "Tuntematon":
		meet("maine")
	if mission.has("band"):
		load("res://scripts/world.gd").settle_band(int(mission["band"]), result["outcome"] == "win")
	elif not mission.has("road") and not goes_on:
		state["tries"] = number("tries") + 1
		state["successes"] = number("successes") + int(result["outcome"] == "win")
		state.erase("slept")
		roll_missions(true)
	var rules_time := Rules.section("missions")
	if carried:
		load("res://scripts/world.gd").hunt_cargo()
	pass_hours(maxf(float(rules_time["least_minutes"]), int(result.get("turns", 0)) * float(rules_time["turn_minutes"])) / 60.0)
	save()
	return out


## Aarre: tarvikkeita pääkallojen mukaan, harvoin ase ja vielä harvemmin perkillinen ase (kohta 132).
static func roll_treasure(dice: RandomNumberGenerator, skulls: int) -> Dictionary:
	var rules: Dictionary = Rules.section("missions")["treasure"]
	var out := {}
	for i in int(rules["items"]) + skulls:
		var id := roll_kind(dice)
		out[id] = out.get(id, 0) + 1
	var luck := dice.randf()
	var chances: Array = rules["guns" if Rules.most_tier(skulls) > 1 else "early_guns"]
	for tier in chances.size():
		luck -= float(chances[tier])
		if luck < 0.0:
			var guns: Array = Rules.section("weapons").keys().filter(func(id: String) -> bool: return Rules.section("weapons")[id].has("price"))
			out["guns"] = [Rules.roll_weapon(dice, guns[dice.randi_range(0, guns.size() - 1)], tier)]
			break
	return out


## Tarvikkeen laji saaliin painoilla.
static func roll_kind(dice: RandomNumberGenerator) -> String:
	var kinds: Dictionary = Rules.section("loot")["kinds"]
	var pick := dice.randf() * float(kinds.values().reduce(func(sum: float, part: float) -> float: return sum + part, 0.0))
	for id: String in kinds:
		pick -= float(kinds[id])
		if pick <= 0.0:
			return id
	return kinds.keys()[0]


## Saalis talteen, sen verran kuin mahtuu. Palauttaa mitä jäi: {"iron": 2, "guns": [..]}.
static func _keep_loot(loot: Dictionary) -> Dictionary:
	var kept := {}
	for id: String in loot:
		if id == "guns":
			for gun: String in loot["guns"]:
				if Rules.base(gun) != "knife":
					_take_gun(gun)
				elif state["knives"].size() < max_of("knife"):
					state["knives"].append({"tier": Rules.tier(gun), "mods": Rules.mods(gun)})
				else:
					continue
				kept["guns"] = kept.get("guns", []) + [gun]
			continue
		var amount := clampi(int(loot[id]), 0, maxi(0, max_of(id) - number(id)))
		if amount > 0:
			state[id] = number(id) + amount
			kept[id] = amount
	return kept


static func item_name(id: String) -> String:
	if id.begins_with("rounds:"):
		return Rules.section("rounds")[id.trim_prefix("rounds:")]["name"]
	return Rules.section("shop")[id]["name"] if Rules.section("shop").has(id) else Rules.section("recipes")[id]["name"]


# --- Tarina: viisi jengiä, joista jokaisella on oma tehtäväsarjansa ---

static func new_story() -> Dictionary:
	var out := {}
	for id: String in Rules.section("bosses"):
		out[id] = {"done": 0, "won": false}
	return out


## Tehtäviä ennen pomotaistelua.
static func story_length() -> int:
	return Rules.section("story")["skulls"].size() - 1


static func beaten() -> int:
	return state["story"].values().filter(func(step: Dictionary) -> bool: return step["won"]).size()


# --- Tilastot ja hautausmaa ---

static func _add_tally(more: Dictionary) -> void:
	var total: Dictionary = state["tally"]
	for key: String in more:
		if key == "by":
			var by: Dictionary = total.get("by", {})
			add_effects(by, more["by"])
			total["by"] = by
		elif key in ["hardest", "longest"]:
			total[key] = maxi(int(total.get(key, 0)), int(more[key]))
		else:
			total[key] = int(total.get(key, 0)) + int(more[key])


# --- Bossiketju: hahmojen tappajat ---

## Bossit odottavat omassa tiedostossaan seuraavia seikkailuja. Vanhassa tiedostossa on yksi nemesis ilman listaa.
static func nemesis_path() -> String:
	return grave_path.trim_suffix(".json") + "_nemesis.json"


static func rivals() -> Array:
	return state.get("rivals", [])


static func rival(name: String) -> Dictionary:
	for foe: Dictionary in rivals():
		if foe["name"] == name:
			return foe
	return {}


static func major() -> Dictionary:
	for foe: Dictionary in rivals():
		if foe.get("major", false):
			return foe
	return {}


## Kartalla ovat vain viimeisin tappaja ja merkittävä bossi. Muut tulevat vastaan sattumalta.
static func shown_rivals() -> Array:
	var last := {}
	for foe: Dictionary in rivals():
		if int(foe.get("stamp", 0)) >= int(last.get("stamp", 0)):
			last = foe
	return rivals().filter(func(foe: Dictionary) -> bool: return foe.get("major", false) or foe["name"] == last["name"])


## Bossit, jotka voivat tulla vastaan missä tahansa.
static func hidden_bosses() -> Array:
	var shown := shown_rivals()
	return state.get("bosses", []) + rivals().filter(func(foe: Dictionary) -> bool: return not foe in shown)


## Elossa oleva tappaja tai tason 0 bossi. Tyhjä = ei ole.
static func known_boss(name: String) -> Dictionary:
	for foe: Dictionary in state.get("bosses", []):
		if foe["name"] == name:
			return foe
	return rival(name)


static func forget_boss(name: String) -> void:
	if state.has("bosses"):
		state["bosses"] = state["bosses"].filter(func(foe: Dictionary) -> bool: return foe["name"] != name)
	forget_rival(name)


static func remember_boss(foe: Dictionary) -> void:
	if foe.has("victims"):
		remember_rival(foe)
		return
	state["bosses"] = state["bosses"].filter(func(other: Dictionary) -> bool: return other["name"] != foe["name"]) + [foe]


static func next_stamp() -> int:
	return rivals().reduce(func(most: int, foe: Dictionary) -> int: return maxi(most, int(foe.get("stamp", 0))), 0) + 1


## Palkkio kasvaa jokaisesta tapetusta hahmosta ilman kattoa.
static func bounty(foe: Dictionary) -> int:
	return int(Rules.section("nemesis")["bounty"]) + int(Rules.section("nemesis")["bounty_kill"]) * foe.get("victims", []).size()


## Etsintäkuulutukset, suurin palkkio ensin: {"name", "unit", "person", "bounty", "crimes", "mission" (kartalla, -1 = ei), "dead"}.
static func wanted() -> Array:
	var out: Array = state.get("fallen", []).duplicate(true)
	for poster: Dictionary in out:
		if poster.has("deeds"):   # rikokset valitulla kielellä
			poster["crimes"] = crimes(poster)
		else:   # vanhoissa lapuissa on uhrin perässä ase ja paikka
			poster["crimes"] = poster["crimes"].map(func(crime: String) -> String: return crime.get_slice(", ", 0))
	for foe: Dictionary in rivals() + state["bosses"]:
		out.append(_poster(foe))
	for id: String in state["story"]:
		if not state["story"][id]["won"]:
			var on_map := _find_mission(func(m: Dictionary) -> bool: return m["series"] == id)
			out.append(_story_poster(id, reward_of(state["missions"][on_map]) if on_map >= 0 else 0))
	for poster: Dictionary in out:
		poster["listed"] = Lang.t(poster["listed"])
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return int(a["bounty"]) > int(b["bounty"]))
	return out


static func _find_mission(fits: Callable) -> int:
	for i in state["missions"].size():
		if fits.call(state["missions"][i]):
			return i
	return -1


static func _poster(foe: Dictionary, dead := false) -> Dictionary:
	var name: String = foe["name"]
	var parts := name.rsplit(" ", true, 1)
	return {"name": name, "listed": "%s, %s" % [parts[1], parts[0]] if parts.size() == 2 else name, "unit": "nemesis", "person": foe.get("person", Looks.known(name)), "bounty": bounty(foe), "crimes": _notes(foe, dead), "deeds": foe.get("deeds", []), "dead": dead,
		"mission": _find_mission(func(m: Dictionary) -> bool: return m.get("rival", "") == name or (m["objective"] == "nemesis" and m["boss"] == name))}


static func _story_poster(id: String, reward: int, dead := false) -> Dictionary:
	return {"name": Rules.section("bosses")[id]["name"], "listed": Rules.section("bosses")[id]["name"], "unit": "boss_" + id, "person": {}, "bounty": reward, "crimes": ["Poltti farmin", "Murhasi kultakalan"], "dead": dead,
		"mission": _find_mission(func(m: Dictionary) -> bool: return m["series"] == id)}


## Uusimmat rikokset ensin: jokaisesta uhrista murha ja yksi pikkurikos.
static func crimes(foe: Dictionary) -> Array:
	var petty: Array = Rules.section("nemesis")["petty"]
	var out: Array = []
	for deed: Dictionary in foe.get("deeds", []):
		if deed.get("petty", "") != "":
			out.push_front(_sentence(Lang.t(deed["petty"])))
		out.push_front(Lang.t("Murhasi ") + (deed["name"] if Lang.english() else Rules.genitive(deed["name"])))
	if out.is_empty():
		out.append(_sentence(Lang.t(petty[absi(hash(foe["name"])) % petty.size()])))
	return out.slice(0, int(Rules.section("nemesis")["crimes"]))


static func _sentence(text: String) -> String:
	return text.substr(0, 1).to_upper() + text.substr(1)


## Aseet, joita tappaja vain säilyttää: kaikki paitsi ne, joilla hän taistelee.
static func stored_guns(foe: Dictionary) -> Array:
	var out := guns_of(foe).duplicate()
	for used: String in [foe["gun"], foe.get("melee", "")]:
		for id: String in out:
			if used != "" and Rules.base(id) == Rules.base(used):
				out.erase(id)
				break
	return out


## most: näin monta nimeä enintään, loput lasketaan yhteen.
static func names_of(guns: Array, most := 99) -> String:
	return shorten(guns.map(func(id: String) -> String: return Rules.weapon(id)["name"]), most)


static func shorten(names: Array, most: int) -> String:
	if names.size() <= most + 1:
		return Lang.join(", ", names)
	return Lang.f("%s ja %d muuta", [Lang.join(", ", names.slice(0, most)), names.size() - most])


## Kuulutuksen rivit: rikokset ja elossa olevan tappajan aseet.
static func _notes(foe: Dictionary, dead: bool) -> Array:
	if dead or not foe.has("victims"):
		return crimes(foe)
	var arms := [Lang.f("Kantaa: %s", names_of([foe["gun"]] + ([foe["melee"]] if foe.get("melee", "") != "" else [])))]
	if not stored_guns(foe).is_empty():
		arms.append(Lang.f("Varastossa: %s", names_of(stored_guns(foe), 1)))
	return crimes(foe).slice(0, int(Rules.section("nemesis")["crimes"]) - arms.size()) + arms


## Tunnistaa hahmon samaksi latauksen jälkeen. Vanhan tallennuksen hahmolla se on tyhjä.
static func who_id() -> String:
	return state.get("uid", "")


## Mitä tappaja saa hahmolta: "gun" = pääase, "melee", "all" = kaikki mukana olleet pääase ensin, "favourite" = lempiase,
## "tier" = korkein taso. by = tapot aseittain tässä taistelussa. Aseet ovat ehjiä ja ilman pomojen erikoisominaisuuksia.
static func spoils(by: Dictionary) -> Dictionary:
	var worn: Array = []
	for slot: String in ["one", "one2", "two", "melee"]:
		if state["arms"].get(slot, "") != "":
			worn.append(Rules.lower(Rules.plain(state["arms"][slot]), 3))
	var before: Dictionary = state["tally"].get("by", {})
	var favourite := ""
	var most := 0
	for id: String in worn:
		var kills := int(before.get(Rules.base(id), 0)) + int(by.get(Rules.base(id), 0))
		if kills > most:
			most = kills
			favourite = id
	var gun := favourite if favourite != "" and not Rules.has_tag(favourite, "melee") else best_gun()
	var rest := worn.duplicate()
	rest.erase(gun)
	return {"gun": gun, "melee": Rules.lower(Rules.plain(state["arms"]["melee"]), 3) if state["arms"].get("melee", "") != "" else "", "all": [gun] + rest,
			"favourite": favourite if favourite != "" else gun, "tier": worn.reduce(func(high: int, id: String) -> int: return maxi(high, Rules.tier(id)), 0)}


## Uhrien aseet, jotka saa bossin kuollessa.
static func guns_of(foe: Dictionary) -> Array:
	return foe.get("guns", []) + ([foe["copy"]] if foe.get("copy", "") != "" else [])


## Elossa olevien ensimmäiset koristeet: uusi bossi saa sellaisen, jota muilla ei ole.
static func flairs() -> Array:
	return (rivals() + state.get("bosses", [])).map(func(foe: Dictionary) -> String: return (foe.get("person", {}).get("flair", [""]) + [""])[0])


## Kuolema, jonka jälkeen tallennuksen voi ladata. Tappo jää heti muistiin, ja tappaja poistuu kentästä:
## spot = hänen paikkansa vihollisten listassa, named = hän oli kentän nimetty. Omassa tehtävässään hän pysyy.
static func note_loaded_kill(foe: Dictionary, spot: int, named: bool, own: bool) -> void:
	remember_rival(foe)
	var reader := JSON.new()
	if not has_save() or reader.parse(FileAccess.get_file_as_string(save_path)) != OK or not reader.data is Dictionary or reader.data.get("mission", {}).is_empty():
		return
	var saved: Dictionary = reader.data
	if own:
		saved["mission"]["boss"] = foe["name"]
	elif named:
		saved["mission"]["named"] = false
	else:
		saved["mission"]["gone"] = saved["mission"].get("gone", []) + [spot]
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if file != null:
		file.store_string(JSON.stringify(saved))


## "pomo", "bossi +2" tai "pääpomo".
static func rank(foe: Dictionary) -> String:
	if foe.get("major", false):
		return Lang.t("pääpomo")
	return Lang.t("pomo") if int(foe.get("kills", 0)) == 0 else Lang.f("pomo +%d", int(foe["kills"]))


static func branch_length() -> int:
	return Rules.section("nemesis")["branch"].size()


static func branch_done() -> int:
	var branch: Dictionary = state.get("branch", {})
	return clampi(int(branch.get("done", 0)), 0, branch_length() - 1) if branch.get("name", "") == major().get("name", "-") else 0


## Tappajia ei unohdeta, eikä heidän määrällään ole ylärajaa.
static func remember_rival(foe: Dictionary) -> void:
	var all := rivals().duplicate()
	for i in all.size():
		if all[i]["name"] == foe["name"]:
			if all[i].get("major", false):
				_crown(foe)
			all[i] = foe
			_set_rivals(all)
			return
	_set_rivals(all + [foe])


static func _crown(foe: Dictionary) -> void:
	foe["major"] = true
	Looks.dress(foe["person"], _dice(), 3, flairs())


static func forget_rival(name: String) -> void:
	if not rival(name).is_empty():
		_set_rivals(rivals().filter(func(foe: Dictionary) -> bool: return foe["name"] != name))


static func _set_rivals(all: Array) -> void:
	state["rivals"] = all
	if major().is_empty():
		var best := {}
		for foe: Dictionary in all:
			if int(foe["kills"]) >= int(Rules.section("nemesis")["major_kills"]) and int(foe["kills"]) > int(best.get("kills", 0)):
				best = foe
		if not best.is_empty():
			_crown(best)
	if all.is_empty():
		if FileAccess.file_exists(nemesis_path()):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(nemesis_path()))
		return
	var file := FileAccess.open(nemesis_path(), FileAccess.WRITE)
	if file == null:
		push_error("Bossien tallennus ei onnistunut: %s" % nemesis_path())
		return
	file.store_string(JSON.stringify(all))


static func _read_rivals() -> Array:
	if not FileAccess.file_exists(nemesis_path()):
		return []
	var reader := JSON.new()
	reader.parse(FileAccess.get_file_as_string(nemesis_path()))
	var found: Array = reader.data if reader.data is Array else [reader.data]
	var out: Array = []
	var dice := _dice()
	var worn := found.filter(func(foe: Variant) -> bool: return foe is Dictionary).map(func(foe: Dictionary) -> String: return (foe.get("person", {}).get("flair", []) + [""])[0])
	for foe: Variant in found:
		if not foe is Dictionary or not foe.has_all(["name", "victim", "gun", "skulls", "perks", "escapes"]) or not Rules.section("weapons").has(Rules.base(foe["gun"])):
			continue
		foe["perks"] = foe["perks"].filter(func(id: String) -> bool: return Rules.section("perks").has(id))
		foe.merge({"kills": 0, "victims": [foe["victim"]], "guns": [foe["gun"]], "person": Looks.known(foe["name"]), "deeds": foe.get("victims", [foe["victim"]]).map(func(who: String) -> Dictionary: return {"name": who, "gun": "", "place": "", "petty": ""})})
		foe["guns"] = foe["guns"].filter(func(id: String) -> bool: return Rules.section("weapons").has(Rules.base(id)))
		Looks.dress(foe["person"], dice, 3 if foe.get("major", false) else mini(int(foe["kills"]), 2), worn + out.map(func(other: Dictionary) -> String: return other["person"]["flair"][0]))
		foe["person"]["skulls"] = foe["victims"].size()
		out.append(foe)
	return out

## Hahmon paras mukana oleva ampuma-ase, ehjänä. Pomon aseen erikoisominaisuus jää pois.
static func best_gun() -> String:
	var guns: Array = [state["arms"]["one"], state["arms"]["one2"], state["arms"]["two"]].filter(func(id: String) -> bool: return id != "")
	guns.sort_custom(func(a: String, b: String) -> bool: return float(Rules.weapon(a)["price"]) > float(Rules.weapon(b)["price"]))
	return Rules.lower(Rules.plain(guns[0]), 3)


static func graves() -> Array:
	if not FileAccess.file_exists(grave_path):
		return []
	var parsed: Variant = JSON.parse_string(FileAccess.get_file_as_string(grave_path))
	if not parsed is Array:
		return []
	for grave: Variant in parsed:   # kohta 170: vanhan haudan teksti nykyisellä nimellä
		if grave is Dictionary and str(grave.get("killer", "")).ends_with("TNT"):
			grave["killer"] = "Oma dynamiitti" if grave["killer"] == "Oma TNT" else str(grave["killer"]).trim_suffix("TNT") + "dynamiitti"
	return parsed


## Kuolleen tai eläkkeellä olevan hahmon tiedot muistelua varten. Tavarat ovat samat kuin lopussa.
static func memory_of(grave: Dictionary) -> Dictionary:
	var known := func(id: String) -> bool: return id != "" and Rules.section("weapons").has(Rules.base(id))
	var arms: Dictionary = grave.get("arms", {})
	var perks: Array = grave.get("perks", []).filter(func(id: String) -> bool: return Rules.section("perks").has(id))
	var one: String = arms.get("one", "") if known.call(arms.get("one", "")) else "revolver"
	# Vanhoissa haudoissa ei ole asetietoja lainkaan: silloin mukana oli haulikko.
	var two: String = arms.get("two", "shotgun")
	var weapons: Array = [one] + ([two] if known.call(two) else [])
	if known.call(arms.get("one2", "")) and effects_of(perks).has("dual"):
		weapons.insert(1, arms["one2"] + (":2" if arms["one2"] == one else ""))
	var items := {}
	for id: String in ["smoke", "fire", "nail", "ap", "slug", "plate", "fire_arrow", "poison_arrow"]:
		items[id] = int(grave.get(id, 0))
	return {"weapons": weapons, "melee": arms.get("melee", "") if known.call(arms.get("melee", "")) else "", "items": items, "perks": perks,
			"gear": grave.get("gear", []), "healed": int(grave.get("healed", 0)), "person": grave.get("person", {}), "knives": grave.get("knives", []).size(), "own_knives": grave.get("knives", []),
			"tnt": int(grave.get("tnt", 0)), "bandages": int(grave.get("bandages", 0)), "kits": int(grave.get("kits", 0)), "back": true}


## Siirtää hahmon hautausmaalle ja poistaa seikkailun tallennuksen.
static func bury(killer: String, tally: Dictionary, cause := "", retired := false, slayer: Dictionary = {}) -> void:
	if not slayer.is_empty():
		remember_rival(load("res://scripts/foes.gd").as_real(slayer))   # foes.gd lataa tämän tiedoston
	if has_partner():   # kumpikin saa oman haudan
		swap_hero()
		_write_grave(killer, {}, cause, retired)
		swap_hero()
	if not _write_grave(killer, tally, cause, retired):
		return
	active = false
	DirAccess.remove_absolute(ProjectSettings.globalize_path(save_path))


static func _write_grave(killer: String, tally: Dictionary, cause: String, retired: bool) -> bool:
	_add_tally(tally)
	var grave := {"killer": killer, "cause": cause, "retired": retired, "story": state["story"], "person": state.get("person", {}), "date": Time.get_date_string_from_system(), "max_hp": max_hp(), "farm": state.get("farm", []), "helped": int(state.get("deeds", {}).get("helped", 0))}
	for key: String in ["level", "day", "wins", "kills", "earned", "perks", "gear", "injuries", "healed", "arms", "stash", "knives", "powder", "smoke", "fire", "nail", "ap", "slug", "fire_arrow", "poison_arrow", "plate", "cloth", "iron", "alcohol", "tally", "ironman", "tnt", "bandages", "kits", "money"]:
		grave[key] = state[key]
	var all := graves()
	if all.is_empty() and FileAccess.file_exists(grave_path):
		# Rikkinäistä tiedostoa ei kirjoiteta yli.
		DirAccess.copy_absolute(ProjectSettings.globalize_path(grave_path), ProjectSettings.globalize_path(grave_path + ".rikki"))
	all.append(grave)
	var file := FileAccess.open(grave_path, FileAccess.WRITE)
	if file == null:
		push_error("Hautausmaan tallennus ei onnistunut, seikkailu jätetään ennalleen: %s" % grave_path)
		return false
	file.store_string(JSON.stringify(all))
	file.close()
	return true
