extends RefCounted
## Harjoituksen ja muistelun yhteinen valinta: kenttä tai pomotaistelu, maasto, tehtävä ja vaikeus.

const Lang := preload("res://scripts/lang.gd")
const Ui := preload("res://scripts/ui.gd")
const Rules := preload("res://scripts/rules.gd")
const Maps := preload("res://scripts/maps.gd")
const Biomes := preload("res://scripts/biomes.gd")


static func fresh() -> Dictionary:
	return {"kind": "", "biome": "", "objective": "kill", "skulls": 1}


static func is_boss(choice: Dictionary) -> bool:
	return Maps.BOSS_KINDS.has(choice["kind"])


static func kinds_for(objective: String) -> Array:
	return Rules.section("objectives")[objective].get("kinds", Maps.KINDS)


static func kind_name(choice: Dictionary) -> String:
	if is_boss(choice):
		return Lang.f("%s, %s", [Rules.section("bosses")[Maps.BOSS_KINDS[choice["kind"]]]["name"], Maps.NAMES[choice["kind"]].to_lower()])
	return Maps.NAMES[choice["kind"]] if choice["kind"] != "" else "satunnainen"


## Lyhyt tehtävän nimi: ensimmäinen lause ilman loppuosaa.
static func goal_name(id: String) -> String:
	return Rules.section("objectives")[id]["text"]


static func summary(choice: Dictionary) -> String:
	return Lang.f("%s, %d pääkalloa. %s", [kind_name(choice), choice["skulls"], "" if is_boss(choice) else goal_name(choice["objective"])])


## changed kutsutaan jokaisen vaihdon jälkeen, jotta paneeli piirretään uudelleen.
static func rows(box: Container, choice: Dictionary, changed: Callable) -> void:
	var turn := func(key: String, options: Array, step: int) -> void:
		choice[key] = options[posmod(options.find(choice[key]) + step, options.size())]
		if choice["kind"] != "" and not is_boss(choice) and not choice["kind"] in kinds_for(choice["objective"]):
			if key == "kind":
				choice["objective"] = "kill"
			else:
				choice["kind"] = ""
		changed.call()
	var add := func(title: String, text: String, key: String, options: Array, enabled := true) -> void:
		box.add_child(Ui.offer(title, text, Ui.row([Ui.button("<", turn.bind(key, options, -1), enabled), Ui.button(">", turn.bind(key, options, 1), enabled)])))
	var boss := is_boss(choice)
	add.call(Lang.t("Kenttä: ") + kind_name(choice), Rules.section("bosses")[Maps.BOSS_KINDS[choice["kind"]]]["text"] if boss else Lang.t("Lopussa ovat taistelut viittä jenginjohtajaa vastaan."),
			"kind", [""] + Array(Maps.KINDS) + Maps.BOSS_KINDS.keys())
	add.call(Lang.t("Tehtävä: ") + (Lang.t("Tapa pomo") if boss else ""), "" if boss else goal_name(choice["objective"]), "objective",
			Rules.section("objectives").keys().filter(func(id: String) -> bool: return id != "boss" and not Rules.section("objectives")[id].get("special", false)), not boss)
	add.call(Lang.f("Maasto: %s", (Biomes.of(choice["biome"])["name"].to_lower() if choice["biome"] != "" and not boss else Lang.t("pomon oma") if boss else "satunnainen")), "",
			"biome", [""] + Biomes.OPEN, not boss and choice["kind"] != "forest_camp")
	add.call(Lang.f("Vaikeus: %d / 5 pääkalloa", choice["skulls"]), "", "skulls", [1, 2, 3, 4, 5])


## Battle.practice-tietoihin lisättävät kohdat.
static func options(choice: Dictionary) -> Dictionary:
	var out := {"kind": choice["kind"], "objective": "boss" if is_boss(choice) else choice["objective"], "difficulty": choice["skulls"]}
	if choice["biome"] != "" and not is_boss(choice):
		out["biome"] = choice["biome"]
	elif is_boss(choice):
		out["biome"] = Rules.section("bosses")[Maps.BOSS_KINDS[choice["kind"]]]["biome"]
	return out
