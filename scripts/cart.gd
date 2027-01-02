extends RefCounted
## Ostoskärry: tavarat kerätään ensin ja maksetaan kerralla. Varasto ja rahat muuttuvat vasta maksettaessa.

const Lang := preload("res://scripts/lang.gd")
const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Pals := preload("res://scripts/pals.gd")

## Rivit: {"kind", "id", "count"}. kind: "item" = tarvike, "gear" = varuste, "knife" = puukko,
## "guns", "blades" tai "black" = hyllyn ase. Hyllyn aseella on myös "index".
## Asesepän työt: "fix" = korjaus, "up" = tason nosto, "reroll" = arvonta (myös "mod"), "saw" = sahaus, "sell" = myynti. Niillä on "where" (campaign.gd).
## Lääkärin työt: "wound" = pelaajan vamma, "pal_wound" = toverin vamma, "care" = toverin HP:t. Toverin paikka on "index".
const JOBS := {"fix": "Korjaa: %s", "up": "Nosta tasoa: %s", "reroll": "Arvo uudelleen: %s", "saw": "Sahaa: %s", "sell": "Myy: %s", "sell_item": "Myy: %s", "sell_rounds": "Myy: %s", "sell_gear": "Myy: %s", "wound": "Paranna: %s", "pal_wound": "Paranna: %s", "care": "Hoida: %s"}
const CARE := ["wound", "pal_wound", "care"]
const PLAIN := {"item": "shop", "sell_item": "shop", "gear": "gear", "sell_gear": "gear", "rounds": "rounds", "sell_rounds": "rounds"}   # tarvikkeet ja varusteet: rules.jsonin kohta
var lines: Array[Dictionary] = []


static func name_of(line: Dictionary) -> String:
	match line["kind"]:
		"wound": return Rules.section("injuries")[line["id"]]["name"]
		"pal_wound": return "%s (%s)" % [Lang.t(Rules.section("injuries")[line["id"]]["name"]), Campaign.name_of(Campaign.state["pals"][line["index"]])]
		"care": return Campaign.name_of(Campaign.state["pals"][line["index"]])
	return Rules.section(PLAIN[line["kind"]])[line["id"]]["name"] if PLAIN.has(line["kind"]) else Rules.weapon(line["id"])["name"]


static func price_of(line: Dictionary) -> int:
	match line["kind"]:
		"up": return Campaign.upgrade_price(line["id"])
		"reroll": return Campaign.reroll_price()
		"fix": return Campaign.repair_price(line["id"])
		"saw": return 0
		"wound", "pal_wound": return Campaign.doctor_price()
		"care": return Pals.treat_price()
		"sell": return -Campaign.sell_price(line["id"])
		"sell_item", "sell_gear", "sell_rounds": return -Campaign.resale(PLAIN[line["kind"]], line["id"])
		"rounds": return Campaign.cost(Rules.section("rounds")[line["id"]]["price"])
		"item": return Campaign.cost(Rules.section("shop")[line["id"]]["price"])
		"gear": return Campaign.cost(Rules.section("gear")[line["id"]]["price"])
	return Campaign.cost(Rules.weapon(line["id"])["price"])


## Kärryn rivin teksti: työ ja sen kohde, ostoksesta pelkkä nimi.
static func text_of(line: Dictionary) -> String:
	if line["kind"] == "reroll":
		return Lang.f(JOBS["reroll"], Rules.section("mods")[line["mod"]]["name"]) + Lang.f(" (%s)", Rules.title(line["id"]))
	return Lang.f(JOBS.get(line["kind"], "%s"), name_of(line) if PLAIN.has(line["kind"]) or line["kind"] in CARE else Rules.title(line["id"]))


## Onko ase jo jollain rivillä. Sama ase voi olla kärryssä vain kerran.
func busy(where: Array) -> bool:
	return lines.any(func(line: Dictionary) -> bool: return line.get("where", []) == where)


func add_job(kind: String, where: Array, mod := "") -> bool:
	var line := {"kind": kind, "id": Campaign.gun_at(where), "index": -1, "count": 1, "where": where, "mod": mod}
	if busy(where) or (price_of(line) > 0 and left() < price_of(line)):   # myydä voi aina, myös kärryn ollessa miinuksella
		return false
	lines.append(line)
	return true


func total() -> int:
	return lines.reduce(func(sum: int, line: Dictionary) -> int: return sum + price_of(line) * int(line["count"]), 0)


func left() -> int:
	return Campaign.number("money") - total()


func count(kind: String, id: String, index := -1) -> int:
	var at := _find(kind, id, index)
	return 0 if at < 0 else int(lines[at]["count"])


## Kaikki kärryn puukot, myös hyllyn parannellut.
func _knives() -> int:
	return lines.reduce(func(sum: int, line: Dictionary) -> int: return sum + (int(line["count"]) if not line["kind"] in ["item", "gear", "rounds"] and not JOBS.has(line["kind"]) and Rules.base(line["id"]) == "knife" else 0), 0)


## Miksi tavaraa ei voi lisätä, "" = voi.
func why_not(kind: String, id: String, index := -1) -> String:
	var had := count(kind, id, index)
	match kind:
		"sell_item": return "" if had < Campaign.number(id) else Lang.t("Loppu")
		"sell_gear": return Lang.t("Kärryssä") if had > 0 else ("" if id in Campaign.state["gear"] else Lang.t("Loppu"))
		"sell_rounds": return "" if had < Campaign.rounds(id) else Lang.t("Loppu")
		"rounds":
			if Campaign.rounds(id) + had >= Campaign.rounds_max(id):
				return Lang.t("Täynnä")
		"item":
			var others := 0   # muut heitettävät vievät saman slotin tilaa
			if id in Campaign.THROWN:
				for other in Campaign.THROWN:
					others += count("item", other) if other != id else 0
			if Campaign.number(id) + had + others >= Campaign.max_of(id):
				return Lang.t("Täynnä")
			if Campaign.in_stock(id) <= had:
				return Lang.t("Loppu")
		"wound", "pal_wound":
			if had >= _hurt(kind, index).count(id):
				return Lang.t("Kärryssä")
		"care":
			var pal: Dictionary = Campaign.state["pals"][index]
			if had > 0 or int(pal["hp"]) >= Pals.max_hp(pal):
				return Lang.t("Kärryssä") if had > 0 else Lang.t("Terve")
		"gear":
			if id in Campaign.state["gear"]:
				return Lang.t("Sinulla on jo")
			if had > 0:
				return Lang.t("Kärryssä")
		_:
			if had > 0 and kind != "knife":
				return Lang.t("Kärryssä")
			if Rules.base(id) == "knife" and Campaign.owned("knife") + _knives() >= Campaign.max_of("knife"):
				return Lang.t("Täynnä")
	return "" if left() >= price_of({"kind": kind, "id": id}) else Lang.t("Ei varaa")


## Lisää panoksia enintään amount kappaletta, sen verran kuin mahtuu ja on varaa.
func add_rounds(kind: String, id: String, amount: int) -> bool:
	var done := 0
	while done < amount and add(kind, id):
		done += 1
	return done > 0


func add(kind: String, id: String, index := -1) -> bool:
	if why_not(kind, id, index) != "":
		return false
	var at := _find(kind, id, index)
	if at < 0:
		lines.append({"kind": kind, "id": id, "index": index, "count": 1})
	else:
		lines[at]["count"] += 1
	return true


static func _hurt(kind: String, index: int) -> Array:
	return Campaign.state["injuries"] if kind == "wound" else Campaign.state["pals"][index]["injuries"]


## Oma leikkaussarja vei vamman tai myytävän sarjan: poistaa rivit, joille ei ole enää kohdetta. Muuten maksu ei onnistuisi.
func tidy() -> void:
	for i in range(lines.size() - 1, -1, -1):
		var line := lines[i]
		if line["kind"] in ["wound", "pal_wound"]:
			line["count"] = mini(line["count"], _hurt(line["kind"], line["index"]).count(line["id"]))
		elif line["kind"] == "sell_item":
			line["count"] = mini(line["count"], Campaign.number(line["id"]))
		elif line["kind"] == "sell_rounds":
			line["count"] = mini(line["count"], Campaign.rounds(line["id"]))
		if line["count"] <= 0:
			lines.remove_at(i)


func remove(at: int) -> void:
	lines[at]["count"] -= int(Rules.section("rounds")[lines[at]["id"]]["clip"]) if lines[at]["kind"] in ["rounds", "sell_rounds"] else 1   # panokset lipas kerrallaan
	if lines[at]["count"] <= 0:
		lines.remove_at(at)


## Ostaa kaiken tai ei mitään. Hinta on se, joka kärryssä näkyi, vaikka ostettu varuste muuttaisi hintoja.
func pay() -> bool:
	var price := total()
	var money := Campaign.number("money")
	if lines.is_empty() or price > money:
		return false
	var before: Dictionary = Campaign.state.duplicate(true)
	if lines.any(func(line: Dictionary) -> bool: return line.has("where") and not _is_there(line)):
		return false
	# Ensin työt, sitten myynnit ja viimeisenä ostot, jotta aseiden paikat eivät siirry kesken.
	var order := lines.filter(func(line: Dictionary) -> bool: return line["kind"] in ["up", "reroll", "saw", "fix", "wound", "pal_wound"])
	order += lines.filter(func(line: Dictionary) -> bool: return line["kind"] == "care")   # vammat ensin: ne laskevat max HP:ta
	var sales := lines.filter(func(line: Dictionary) -> bool: return line["kind"] == "sell")
	sales.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["where"][1] > b["where"][1])
	var shelf := lines.filter(func(line: Dictionary) -> bool: return not JOBS.has(line["kind"]))
	sales += lines.filter(func(line: Dictionary) -> bool: return line["kind"] in ["sell_item", "sell_gear", "sell_rounds"])
	var gone: Array = []   # hyllystä jo ostetut: aseet ostetaan valintajärjestyksessä, ja ensimmäinen täyttää tyhjän paikan
	Campaign.state["money"] = money + 1000000   # koko kärry maksetaan lopussa, myös myynneillä
	for line: Dictionary in order + sales + shelf:
		for i in 1 if line["kind"] in ["rounds", "sell_rounds"] else int(line["count"]):
			var done: bool
			match line["kind"]:
				"up": done = Campaign.upgrade(line["where"])
				"reroll": done = Campaign.reroll(line["where"], line["mod"])
				"fix": done = Campaign.repair(line["where"])
				"wound": done = Campaign.heal_injury(line["id"])
				"pal_wound": done = Pals.heal(line["index"], line["id"])
				"care": done = Pals.treat(line["index"])
				"rounds": done = Campaign.buy_rounds(line["id"], int(line["count"]))
				"sell_rounds": done = Campaign.sell_rounds(line["id"], int(line["count"]))
				"sell_item": done = Campaign.sell_item(line["id"])
				"sell_gear": done = Campaign.sell_gear(line["id"])
				"saw": done = Campaign.saw(line["where"][1])
				"sell": done = Campaign.sell_knife(line["where"][1]) if line["where"][0] == "knives" else Campaign.sell_weapon(line["id"])
				"item": done = Campaign.buy_item(line["id"])
				"gear": done = Campaign.buy_gear(line["id"])
				"knife": done = Campaign.buy_weapon("knife")
				_:
					var guns: Array = Campaign.state["guns"][line["kind"]]
					var at: int = line["index"] - gone.filter(func(other: Dictionary) -> bool: return other["kind"] == line["kind"] and other["index"] < line["index"]).size()
					done = guns.size() > at and guns[at] == line["id"] and Campaign.buy_from_shelf(line["kind"], at)
					gone.append(line)
			if not done:
				Campaign.state = before
				Campaign.save()
				return false
	Campaign.state["money"] = money - price
	Campaign.save()
	lines.clear()
	return true


## Onko työn ase yhä paikallaan.
static func _is_there(line: Dictionary) -> bool:
	var place: Variant = Campaign.state[line["where"][0]]
	return (place is Dictionary or line["where"][1] < place.size()) and Campaign.gun_at(line["where"]) == line["id"]


func _find(kind: String, id: String, index: int) -> int:
	for i in lines.size():
		if lines[i]["kind"] == kind and lines[i]["id"] == id and lines[i]["index"] == index:
			return i
	return -1