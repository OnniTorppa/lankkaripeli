extends RefCounted
## Ostoskärry: tavarat kerätään ensin ja maksetaan kerralla. Varasto ja rahat muuttuvat vasta maksettaessa.

const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")

## Rivit: {"kind", "id", "count"}. kind: "item" = tarvike, "gear" = varuste, "knife" = puukko,
## "guns", "blades" tai "black" = hyllyn ase. Hyllyn aseella on myös "index".
var lines: Array[Dictionary] = []


static func name_of(line: Dictionary) -> String:
	return Rules.section("shop")[line["id"]]["name"] if line["kind"] == "item" else (Rules.section("gear")[line["id"]]["name"] if line["kind"] == "gear" else Rules.weapon(line["id"])["name"])


static func price_of(line: Dictionary) -> int:
	match line["kind"]:
		"item": return Campaign.cost(Rules.section("shop")[line["id"]]["price"])
		"gear": return Campaign.cost(Rules.section("gear")[line["id"]]["price"])
	return Campaign.cost(Rules.weapon(line["id"])["price"])


func total() -> int:
	return lines.reduce(func(sum: int, line: Dictionary) -> int: return sum + price_of(line) * int(line["count"]), 0)


func left() -> int:
	return Campaign.number("money") - total()


func count(kind: String, id: String, index := -1) -> int:
	var at := _find(kind, id, index)
	return 0 if at < 0 else int(lines[at]["count"])


## Kaikki kärryn puukot, myös hyllyn parannellut.
func _knives() -> int:
	return lines.reduce(func(sum: int, line: Dictionary) -> int: return sum + (int(line["count"]) if line["kind"] != "item" and line["kind"] != "gear" and Rules.base(line["id"]) == "knife" else 0), 0)


## Miksi tavaraa ei voi lisätä, "" = voi.
func why_not(kind: String, id: String, index := -1) -> String:
	var had := count(kind, id, index)
	match kind:
		"item":
			if Campaign.number(id) + had >= Campaign.max_of(id):
				return "Täynnä"
			if Campaign.in_stock(id) >= 0 and Campaign.in_stock(id) <= had:
				return "Loppu"
		"gear":
			if id in Campaign.state["gear"]:
				return "Sinulla on"
			if had > 0:
				return "Kärryssä"
		_:
			if had > 0 and kind != "knife":
				return "Kärryssä"
			if Rules.base(id) == "knife" and Campaign.owned("knife") + _knives() >= Campaign.max_of("knife"):
				return "Täynnä"
	return "" if left() >= price_of({"kind": kind, "id": id}) else "Ei varaa"


func add(kind: String, id: String, index := -1) -> bool:
	if why_not(kind, id, index) != "":
		return false
	var at := _find(kind, id, index)
	if at < 0:
		lines.append({"kind": kind, "id": id, "index": index, "count": 1})
	else:
		lines[at]["count"] += 1
	return true


func remove(at: int) -> void:
	lines[at]["count"] -= 1
	if lines[at]["count"] <= 0:
		lines.remove_at(at)


## Ostaa kaiken tai ei mitään. Hinta on se, joka kärryssä näkyi, vaikka ostettu varuste muuttaisi hintoja.
func pay() -> bool:
	var price := total()
	var money := Campaign.number("money")
	if lines.is_empty() or price > money:
		return false
	var before: Dictionary = Campaign.state.duplicate(true)
	var order := lines.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["index"] > b["index"])   # hyllyn paikat eivät siirry kesken
	for line: Dictionary in order:
		for i in int(line["count"]):
			var done: bool
			match line["kind"]:
				"item": done = Campaign.buy_item(line["id"])
				"gear": done = Campaign.buy_gear(line["id"])
				"knife": done = Campaign.buy_weapon("knife")
				_: done = Campaign.state["guns"][line["kind"]].size() > line["index"] and Campaign.state["guns"][line["kind"]][line["index"]] == line["id"] and Campaign.buy_from_shelf(line["kind"], line["index"])
			if not done:
				Campaign.state = before
				Campaign.save()
				return false
	Campaign.state["money"] = money - price
	Campaign.save()
	lines.clear()
	return true


func _find(kind: String, id: String, index: int) -> int:
	for i in lines.size():
		if lines[i]["kind"] == kind and lines[i]["id"] == id and lines[i]["index"] == index:
			return i
	return -1