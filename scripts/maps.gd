extends RefCounted
## Kentät tekstikerroksina. Testikenttä luetaan tiedostosta, muut arvotaan siemenluvusta:
## sama siemen, tyyppi, maasto ja vaikeus antavat aina saman kentän.
##
## Merkit: . maa   , lautalattia   = yläkerran lattia   H tikkaiden alapää   P pelaaja   E G Q q viholliset
##         muut ovat esteitä (rules.json kohta "props"). Kerroksissa 1+ kaikki muu kuin . on lattiaa.

const Rules := preload("res://scripts/rules.gd")
const Grid := preload("res://scripts/grid.gd")
const Prop := preload("res://scripts/prop.gd")
const Combat := preload("res://scripts/combat.gd")
const Biomes := preload("res://scripts/biomes.gd")
const Ground := preload("res://scripts/ground.gd")
const Voxels := preload("res://scripts/voxels.gd")

const TEST_PATH := "res://data/test_map.txt"
const KINDS: Array[String] = ["bandit_camp", "ghost_town", "ranch", "mine", "forest_camp", "hill_camp"]
const NAMES := {"hill_camp": "Kukkulaleiri", "tunnel": "Luola", "forest_camp": "Metsäleiri", "bandit_camp": "Rosvoleiri", "ghost_town": "Aavekaupunki", "ranch": "Karjatila", "mine": "Kaivos",
	"black_street": "Musta katu", "iron_mine": "Rautakaivos", "treetops": "Latvaleiri", "smoke_gorge": "Savurotko", "silver_fort": "Hopealinnake", "farm": "Kotifarmi", "train": "Juna"}
## Pomojen omat kentät: tyyppi -> pomon tunnus.
const BOSS_KINDS := {"black_street": "jack", "iron_mine": "rautaleuka", "treetops": "tex", "smoke_gorge": "kalkkaro", "silver_fort": "hopea"}
const ENEMIES := {"1": "boss_jack", "2": "boss_rautaleuka", "3": "boss_tex", "4": "boss_kalkkaro", "5": "boss_hopea",
	"E": "bandit", "G": "shotgun_bandit", "Q": "sniper", "q": "boss", "d": "dynamiter", "e": "hunter",
	"m": "medic", "u": "nemesis", "z": "named", "6": "gang_jack", "7": "gang_rautaleuka", "8": "gang_tex", "9": "gang_kalkkaro", "0": "gang_hopea"}
const LINKED: Array = [["W", "I"], ["A"], ["Y"], ["X"], ["^"], ["w"], ["f"], ["c"], ["-"]]   # nämä jatkuvat viereiseen ruutuun
const FLAT: Array[Vector2i] = [Vector2i.RIGHT, Vector2i.LEFT, Vector2i.DOWN, Vector2i.UP]
const SIZE := Vector2i(60, 54)
const START_DISTANCE := 16


## options: biome, difficulty, objective (rules.json "objectives"), gang (pomon tunnus), elite, named
static func create(kind: String, map_seed: int, options := {}) -> Dictionary:
	if kind == "test":
		return _from_file(TEST_PATH, "Testikenttä")
	if kind == "farm":
		return farm()
	for attempt in 120:
		var rng := RandomNumberGenerator.new()
		rng.seed = hash(Vector3i(map_seed, attempt, KINDS.find(kind)))
		var biome: String = options.get("biome", "")
		if biome == "":
			biome = Biomes.OPEN[rng.randi_range(0, Biomes.OPEN.size() - 1)]
		biome = biome_for(kind, biome)
		var cars := 4 if int(options.get("difficulty", 1)) <= 3 else 5
		var builder := Builder.new(rng, biome, Vector2i(cars * 13 + 5, 17) if kind == "train" else Vector2i(64, 26) if kind == "tunnel" else SIZE)
		builder.crowded = attempt >= 4
		builder.map["objective"] = options.get("objective", "kill")
		if BOSS_KINDS.has(kind):
			builder.map["boss_unit"] = "boss_" + BOSS_KINDS[kind]
		builder.build(kind, options.get("objective", "kill"))
		if not _has_target(builder.map):
			continue
		builder.map["gang"] = options.get("gang", "")
		if kind == "bandit_camp" and int(options.get("difficulty", 1)) >= int(Rules.section("alert")["bell_skulls"]):
			builder.put_bell()
		if kind != "train":
			builder.put_extras(kind)
		if not builder.place_enemies(options.get("difficulty", 1), options.get("objective", "kill"), options.get("elite", false), options.get("named", false)):
			continue
		_post_guards(builder.map, int(options.get("difficulty", 1)), hash([rng.seed, "vartijat"]))
		if _place_player(builder.map, rng):
			builder.map["name"] = "%s, %s, kenttä %d" % [NAMES[kind], Biomes.of(biome)["name"].to_lower(), map_seed]
			builder.map["attempts"] = attempt + 1
			var extra := int(options.get("extra", 0))
			if options.get("elite", false):
				extra = Rules.elite_count(builder.map["drawn"] + extra) - Rules.elite_count(builder.map["drawn"])
			if options.get("pair", false):   # kaksi hahmoa: puolet enemmän vihollisia
				extra += ceili((int(builder.map["drawn"]) + extra) * float(Rules.section("partner")["foes"]))
			if extra > 0:
				_add_foes(builder.map, extra, int(options.get("difficulty", 1)))
			_sow(builder.map, kind, hash([map_seed, "pellot"]))
			_hang_doors(builder.map, hash([map_seed, "ovet"]))
			return builder.map
	push_error("Kenttää %s %d ei saatu tehtyä" % [kind, map_seed])
	return _from_file(TEST_PATH, "Testikenttä")


static func biome_for(kind: String, biome: String) -> String:
	return {"forest_camp": "metsa", "tunnel": "vuoristo"}.get(kind, biome)


## Pellot valmiiseen kenttään omilla nopilla, joten kentät pysyvät muuten ennallaan. Lyhteillä on aina tyhjää ympärillä, joten reitit eivät katkea.
static func _sow(map: Dictionary, kind: String, dice_seed: int) -> void:
	map["crops"] = {}
	var rules: Dictionary = Rules.section("nature")["crop"]
	var dice := RandomNumberGenerator.new()
	dice.seed = dice_seed
	var amount := dice.randi_range(1, 2) if kind == "ranch" else int(kind == "ghost_town" and dice.randf() < float(rules["ghost_town"]))
	if amount == 0:
		return
	var grid := Grid.new()
	var people: Array = fill(map, grid).map(func(s: Array) -> Vector3i: return s[1])
	var spots: Array = ([map["safe"]] if map.has("safe") else []) + ([map["target"]] if map.has("target") else []) + map.get("supplies", []) + grid.ladders.keys()
	var good := {}
	for x in range(2, grid.size.x - 2):
		for y in range(2, grid.size.y - 2):
			var c := Vector3i(x, y, 0)
			var flat := Vector2i(x, y)
			if grid.water.has(c):
				continue
			good[flat] = not map["layers"][0][y][x] in [",", "H"] and not grid.props.has(c) and not grid.blocked.has(c) and not grid.floors.has(c - Grid.BELOW) \
					and not map["roads"].has(flat) and not map["rails"].has(flat) and Combat.distance(c, map["start"]) >= 4 \
					and spots.all(func(s: Vector3i) -> bool: return Combat.plan(c - s).length() >= 2.0) \
					and map["fires"].all(func(f: Vector2i) -> bool: return (f - flat).length() > 2.5) \
					and map["pens"].all(func(pen: Rect2i) -> bool: return not pen.has_point(flat))
	var tall: Array = range(amount).map(func(_i: int) -> bool: return dice.randf() < 0.5)
	if kind == "ranch" and not true in tall:
		tall[0] = true
	var fields: Array[Rect2i] = []
	var high := 0
	for is_tall: bool in tall:
		var best := Rect2i()
		var best_share := 0.6
		for i in 80:
			var size := Vector2i(dice.randi_range(6, 10), dice.randi_range(6, 8))
			var rect := Rect2i(Vector2i(dice.randi_range(2, grid.size.x - 2 - size.x), dice.randi_range(2, grid.size.y - 2 - size.y)), size)
			if fields.any(func(f: Rect2i) -> bool: return f.grow(2).intersects(rect)):
				continue
			var share := 0.0
			for x in size.x:
				for y in size.y:
					share += float(good.get(rect.position + Vector2i(x, y), false)) / rect.get_area()
			if share > best_share:
				best = rect
				best_share = share
			if best_share >= 0.92:
				break
		if best.size == Vector2i.ZERO:
			continue
		fields.append(best)
		var cells: Array = []
		for x in best.size.x:
			for y in best.size.y:
				var c := best.position + Vector2i(x, y)
				if good.get(c, false) and (not is_tall or high < int(rules["max"])):
					cells.append(c)
					high += int(is_tall)
					map["crops"][c] = "tall" if is_tall else "cut"
		if is_tall:
			continue
		var left := dice.randi_range(int(rules["sheaves"][0]), int(rules["sheaves"][1]))
		# Tyhjä kehä jokaisen ympärillä riittää: lyhteen voi aina kiertää.
		while left > 0 and not cells.is_empty():
			var c: Vector2i = cells.pop_at(dice.randi_range(0, cells.size() - 1))
			var at := Vector3i(c.x, c.y, 0)
			if not at in people and range(9).all(func(k: int) -> bool:
				var beside := at + Vector3i(k % 3 - 1, k / 3 - 1, 0)
				return not grid.props.has(beside) and not grid.blocked.has(beside)):
				grid.props[at] = Prop.new("y", at)
				map["layers"][0][c.y][c.x] = "y"
				left -= 1


## Ovet talojen oviaukkoihin omilla nopilla: [ruutu, [seinän suunta, suunta sisälle], kiinni]. Ladon aukko jää auki.
static func _hang_doors(map: Dictionary, dice_seed: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = dice_seed
	var out: Array = []
	for one: Array in map.get("openings", []):
		var c: Vector3i = one[0]
		var along := Vector2i(absi(one[1].y), absi(one[1].x))
		var shut := dice.randf() < float(Rules.section("alert")["doors_shut"])
		var rows: Array = map["layers"][c.z]
		if rows[c.y][c.x] == ("," if c.z == 0 else "=") and at(rows, c.x + along.x, c.y + along.y) in ["W", "I"] and at(rows, c.x - along.x, c.y - along.y) in ["W", "I"] \
				and c != map.get("safe", Vector3i.MIN) and c != map.get("target", Vector3i.MIN) and not out.any(func(o: Array) -> bool: return o[0] == c):
			out.append([c, [along, -one[1]], shut])
	map["hinges"] = out


## Onko tehtävän kohteelle löytynyt paikka.
static func _has_target(map: Dictionary) -> bool:
	match map["objective"]:
		"loot", "bank", "train": return map.has("safe")
		"info", "burn", "horse", "treasure", "wagon", "rescue", "hanging": return map.has("target")
		"supplies": return map["supplies"].size() >= 2
		"demolition": return map["supplies"].size() == 4
		"canyon", "cavemouth", "tunnel": return map.has("target")
	return true


static func _from_file(path: String, title: String) -> Dictionary:
	var layers: Array = []
	for part in FileAccess.get_file_as_string(path).replace("\r", "").strip_edges().split("\n\n"):
		layers.append(Array(part.split("\n")).map(func(row: String) -> Array: return Array(row.split(""))))
	var tones := {}
	for y in layers[0].size():
		for x in range(10, layers[0][0].size()):
			tones[Vector2i(x, y)] = 1
	var signs := {}
	for i in 6:
		signs[Vector3i(3 + i, 6, 0)] = "SALOON"[i]
	return {
		"name": title, "layers": layers, "tones": tones, "signs": signs, "biome": "aavikko", "roads": {}, "rails": {},
		"lights": [[Vector3(6.0, 1.7, 4.5), 5.0], [Vector3(15.0, 1.7, 12.5), 4.5]], "fires": [],
		"lanterns": [Vector3(9.6, 0, 7.4), Vector3(12.4, 0, 9.4), Vector3(-0.6, 0, 11.6)],
	}


## Pelaajan kotikaupunki: aina samanlainen. doors: paikan nimi -> ruutu, jonka eteen kävellään.
static func home_town() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var b := Builder.new(rng, "aavikko", Vector2i(36, 27))
	var doors := {}
	for plot: Array in [["saloon", "SALOON", Rect2i(3, 5, 9, 6), 0], ["store", "STORE", Rect2i(15, 5, 7, 6), 1], ["doctor", "DOCTOR", Rect2i(25, 5, 7, 6), 3]]:
		b.house(plot[2], Vector2i.DOWN, {"role": plot[0], "tone": plot[3], "sign": plot[1], "porch": true, "crates": false})
		doors[plot[0]] = Vector3i(plot[2].position.x + plot[2].size.x / 2, plot[2].end.y + 1, 0)
	b.house(Rect2i(4, 19, 8, 6), Vector2i.UP, {"role": "store", "tone": 4, "crates": false})
	doors["guns"] = Vector3i(8, 18, 0)
	doors["board"] = Vector3i(4, 12, 0)
	b.house(Rect2i(25, 19, 7, 6), Vector2i.UP, {"role": "house", "tone": 2, "crates": false})
	for x in b.size.x:
		for y in range(13, 17):
			b.map["roads"][Vector2i(x, y)] = true
	for y in range(17, 27):
		for x in [17, 18, 19]:
			b.map["roads"][Vector2i(x, y)] = true
	doors["map"] = Vector3i(28, 18, 0)
	for at: Array in [["n", 14, 18], ["Z", 23, 12], ["Z", 14, 12], ["V", 22, 19], ["O", 22, 21], ["O", 22, 22], ["B", 2, 13], ["C", 14, 24], ["T", 34, 11], ["T", 1, 17]]:
		b.put(Vector2i(at[1], at[2]), at[0])
	# Polku saluunan ja kaupan välistä hautausmaan portille, ja itäisen tien päässä tienviitta farmille.
	for y in range(3, 13):
		b.map["roads"][Vector2i(13, y)] = true
	for x in range(8, 19):
		if absi(x - 13) > 1:
			b.put(Vector2i(x, 2), "f")
	b.map["marks"] = [["gate", 13, 2], ["signpost", 33, 12], ["horse", 31, 17], ["stone", 9, 0], ["stone", 11, 0], ["stone", 15, 0], ["stone", 17, 0]]
	doors["graveyard"] = Vector3i(13, 3, 0)
	doors["farm"] = Vector3i(34, 14, 0)
	b.scatter(12)
	b.put(Vector2i(18, 15), "P")
	b.map["name"] = "Pölylaakso"
	b.map["doors"] = doors
	b.map["buildings"] = {"saloon": Rect2i(3, 5, 9, 7), "store": Rect2i(15, 5, 7, 7), "doctor": Rect2i(25, 5, 7, 7), "guns": Rect2i(4, 19, 8, 6), "map": Rect2i(25, 19, 7, 6),
			"graveyard": Rect2i(12, 2, 3, 1), "farm": Rect2i(33, 12, 1, 1)}
	return b.map


## Prologin kotifarmi: aina samanlainen. Rosvo (E) saapuu vasta, kun prologi pyytää.
static func farm() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var b := Builder.new(rng, "preeria", Vector2i(40, 30))
	b.house(Rect2i(4, 9, 8, 7), Vector2i.RIGHT, {"role": "house", "tone": 2, "porch": true, "crates": false})
	b.house(Rect2i(14, 21, 9, 6), Vector2i.UP, {"role": "barn", "tone": 1, "crates": false})
	for y in b.size.y:
		for x in [34, 35]:
			b.map["roads"][Vector2i(x, y)] = true
	for x in range(26, 31):
		for y in range(4, 9):
			var c := Vector2i(x, y)
			b.put(c, "W" if x in [26, 30] or y in [4, 8] else ",")
			b.map["tones"][c] = 1
	for at: Array in [["Z", 19, 16], ["n", 14, 6], ["O", 25, 20], ["O", 26, 20], ["O", 12, 24], ["p", 13, 18], ["V", 27, 24], ["T", 2, 4], ["T", 8, 3], ["T", 2, 24], ["T", 7, 26], ["T", 37, 4], ["J", 37, 22], ["T", 20, 3]]:
		b.put(Vector2i(at[1], at[2]), at[0])
	for y in range(3, 27):
		if y % 9 < 6:
			b.drop(Vector2i(32, y), "f")
	b.put(Vector2i(13, 13), "P")
	b.put(Vector2i(24, 16), "E")
	b.map["name"] = "Kotifarmi"
	b.map["objective"] = "prologue"
	b.map["target"] = Vector3i(28, 6, 0)
	return b.map


## Kotifarmin huoneiden paikat: suorakulmio, oven suunta, sisustus ja puun sävy.
const ROOMS := {
	"house": [Rect2i(4, 9, 8, 7), Vector2i.RIGHT, "house", 2],
	"stable": [Rect2i(14, 21, 9, 6), Vector2i.UP, "barn", 1],
	"clinic": [Rect2i(15, 3, 7, 5), Vector2i.DOWN, "doctor", 3],
	"forge": [Rect2i(25, 3, 6, 5), Vector2i.DOWN, "mine", 4],
	"bed": [Rect2i(25, 21, 5, 5), Vector2i.UP, "camp", 0],
}


## Oma farmi prologin jälkeen: rakennetut huoneet seisovat, muista on jäljellä hiiltynyt raunio.
static func home_farm(built: Array) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var b := Builder.new(rng, "preeria", Vector2i(40, 30))
	var doors := {"town": Vector3i(35, 16, 0)}
	var plots := {"town": Rect2i(33, 14, 1, 1)}
	b.map["ruins"] = []
	b.map["marks"] = [["signpost", 33, 14]]
	for id: String in ROOMS:
		var plot: Rect2i = ROOMS[id][0]
		var front: Vector2i = ROOMS[id][1]
		var porch := id == "house"
		var middle := plot.position + plot.size / 2
		var door := Vector2i(plot.end.x if front.x > 0 else middle.x, middle.y if front.x else (plot.end.y if front.y > 0 else plot.position.y - 1)) + (front if porch else Vector2i.ZERO)
		doors[id] = Vector3i(door.x, door.y, 0)
		plots[id] = plot
		if id in built:
			rng.seed = hash(id)
			b.house(plot, front, {"role": ROOMS[id][2], "tone": ROOMS[id][3], "porch": porch, "crates": false})
		else:
			b.map["ruins"].append(plot)
	if "stable" in built:
		b.map["marks"].append(["horse", 24, 19])
	for y in b.size.y:
		for x in [34, 35]:
			b.map["roads"][Vector2i(x, y)] = true
	for x in range(13, 34):
		for y in [15, 16]:
			b.map["roads"][Vector2i(x, y)] = true
	for at: Array in [["Z", 24, 13], ["n", 22, 12], ["O", 12, 24], ["O", 12, 25], ["V", 30, 12], ["T", 2, 4], ["T", 8, 3], ["T", 2, 24], ["T", 7, 26], ["T", 37, 4], ["J", 37, 22], ["T", 11, 5]]:
		b.put(Vector2i(at[1], at[2]), at[0])
	for y in range(3, 27):
		if y % 9 < 6:
			b.drop(Vector2i(32, y), "f")
	b.put(Vector2i(31, 16), "P")
	b.map["name"] = "Kotifarmi"
	b.map["doors"] = doors
	b.map["buildings"] = plots
	return b.map


## Hautausmaan maisema. Hautakivet lisää graveyard.gd.
static func graveyard() -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 3
	var b := Builder.new(rng, "preeria", Vector2i(30, 24))
	for y in range(8, 24):
		b.map["roads"][Vector2i(15, y)] = true
	for at: Array in [["T", 3, 5], ["T", 26, 4], ["T", 27, 15], ["T", 2, 16], ["T", 7, 3], ["T", 21, 2], ["R", 5, 3], ["R", 24, 6]]:
		b.put(Vector2i(at[1], at[2]), at[0])
	b.house(Rect2i(10, 1, 9, 5), Vector2i.DOWN, {"role": "house", "tone": 3, "porch": true, "crates": false})
	b.map["name"] = "Hautausmaa"
	return b.map


static func size_of(map: Dictionary) -> Vector2i:
	return Vector2i(map["layers"][0][0].size(), map["layers"][0].size())


## Täyttää ruudukon säännöt ilman grafiikkaa. Palauttaa hahmot: [[merkki, ruutu], ...].
static func fill(map: Dictionary, grid: Grid) -> Array:
	var spawns: Array = []
	var layers: Array = map["layers"]
	grid.size = size_of(map)
	grid.deck = map.get("deck", {}).duplicate()
	for c: Vector2i in map.get("crops", {}):
		if map["crops"][c] == "tall":
			grid.crop[Vector3i(c.x, c.y, 0)] = true
	for level in layers.size():
		for y in grid.size.y:
			for x in grid.size.x:
				var here: String = layers[level][y][x]
				if here == "." or (level == 0 and here in [",", "H"]):
					continue
				var c := Vector3i(x, y, level)
				if here == "~":
					for what: Array in [["deep", "Syvä vesi"], ["gorge", "Kanjoni"], ["cave", "Kallio"]]:
						if map.get(what[0], {}).has(Vector2i(x, y)):
							grid.blocked[c] = what[1]
					if not grid.blocked.has(c) or grid.blocked[c] != "Kallio":
						grid.water[c] = true
					continue
				var tone: int = map["tones"].get(Vector2i(x, y), 0)
				if here in ["R", "X"]:
					tone = 1 if map["biome"] in ["vuoristo", "preeria", "metsa"] else 0   # harmaa kivi
				if map.get("hill", {}).has(Vector2i(x, y)):
					tone = Biomes.ALL.keys().find(map["biome"])
				if level > 0:
					grid.floors[c] = Prop.new("-", c, "", _links(layers[level], x, y)) if here == "-" else Prop.new("_" if map.get("hill", {}).has(Vector2i(x, y)) else "=", c, "", [], tone)
				if here == "P" or ENEMIES.has(here):
					spawns.append([here, c])
				elif not here in [",", "=", "H", "-"]:
					grid.props[c] = Prop.new(here, c, map["signs"].get(c, "") if here in ["W", "g"] else "", _links(layers[level], x, y), tone)
					grid.props[c].on_rails = here == "M" and level == 0 and map["rails"].has(Vector2i(x, y))
	var unsure := {}   # tikkaat kahden rakennuksen välissä: alapää -> mahdolliset yläpäät
	for level in layers.size():
		for y in grid.size.y:
			for x in grid.size.x:
				if layers[level][y][x] == "H":
					var foot := Vector3i(x, y, level)
					var tops := Combat.ORTHOGONAL.map(func(d: Vector3i) -> Vector3i: return foot + d - Grid.BELOW).filter(func(top: Vector3i) -> bool: return grid.floors.has(top) and not grid.props.has(top))
					if not tops.is_empty():
						grid.ladders[foot] = tops[0]
						if tops.size() > 1:
							unsure[foot] = tops
	# Kahden katon välistä noustaan sille, jolle ei pääse muilla tikkailla.
	for foot: Vector3i in unsure:
		for top: Vector3i in unsure[foot]:
			var roof := _roof(grid, top)
			if not grid.ladders.keys().any(func(other: Vector3i) -> bool: return other != foot and (roof.has(grid.ladders[other]) or roof.has(other))):
				grid.ladders[foot] = top
				break
	for fire: Vector2i in map["fires"]:
		grid.blocked[Vector3i(fire.x, fire.y, 0)] = "Nuotio"
	grid.slopes = map.get("slopes", {})
	for herd: Dictionary in map.get("herds", []):
		for c: Vector3i in herd["cows"]:
			grid.blocked[c] = "Lehmä"
	if map.has("target") and not map.get("objective", "") in ["message", "canyon", "cavemouth", "tunnel"]:
		grid.blocked[map["target"]] = Rules.section("objectives")[map["objective"]]["label"]
	return spawns


## Saman kerroksen lattiat, joille pääsee ruudusta kävellen.
static func _roof(grid: Grid, from: Vector3i) -> Dictionary:
	var out := {from: true}
	var edge: Array[Vector3i] = [from]
	while not edge.is_empty():
		var c: Vector3i = edge.pop_back()
		for d in Combat.ORTHOGONAL:
			if grid.floors.has(c + d) and not grid.props.has(c + d) and not out.has(c + d):
				out[c + d] = true
				edge.append(c + d)
	return out


## Mallit kentälle. Palauttaa tikkaat: alapää -> malli.
static func add_models(grid: Grid, parent: Node3D) -> Dictionary:
	for prop: Prop in grid.floors.values() + grid.props.values():
		parent.add_child(prop.build_node())
	var nodes := {}
	for foot: Vector3i in grid.ladders:
		var d: Vector3i = grid.ladders[foot] - foot
		var node := Voxels.build(Voxels.stone_steps() if grid.slopes.has(foot) else Voxels.ladder())
		node.position = Vector3(foot.x + 0.5, foot.z * Prop.LEVEL_HEIGHT, foot.y + 0.5)
		node.rotation.y = atan2(-d.x, -d.y)
		parent.add_child(node)
		nodes[foot] = node
	return nodes


## Maan pinnat: lautalattia talojen kohdalla (myös seinien alla) ja tiet.
static func ground_kinds(map: Dictionary) -> Dictionary:
	var out := {}
	for c: Vector2i in map["roads"]:
		out[c] = Ground.Kind.ROAD
	var rows: Array = map["layers"][0]
	for y in rows.size():
		for x in rows[y].size():
			var here: String = rows[y][x]
			if here == "~":
				var flat := Vector2i(x, y)
				out[flat] = Ground.Kind.DEEP if map.get("deep", {}).has(flat) else Ground.Kind.GORGE if map.get("gorge", {}).has(flat) else Ground.Kind.CAVE if map.get("cave", {}).has(flat) else Ground.Kind.WATER
			elif map.get("stones", {}).has(Vector2i(x, y)):
				out[Vector2i(x, y)] = Ground.Kind.STONE
			elif here in [",", "W", "I"] or (here != "." and here != "H" and _count_near(rows, x, y) >= 2):
				out[Vector2i(x, y)] = Ground.Kind.PLANK
	return out


static func _count_near(rows: Array, x: int, y: int) -> int:
	return FLAT.filter(func(d: Vector2i) -> bool: return at(rows, x + d.x, y + d.y) == ",").size()


static func _links(rows: Array, x: int, y: int) -> Array:
	for group: Array in LINKED:
		if rows[y][x] in group:
			return FLAT.filter(func(d: Vector2i) -> bool: return at(rows, x + d.x, y + d.y) in group)
	return []


static func at(rows: Array, x: int, y: int) -> String:
	return rows[y][x] if y >= 0 and y < rows.size() and x >= 0 and x < rows[y].size() else "."


## Valitsee pelaajalle paikan kentän reunalta, kaukana vihollisista ja niiltä piilossa.
static func _place_player(map: Dictionary, rng: RandomNumberGenerator) -> bool:
	var grid := Grid.new()
	var enemies: Array = fill(map, grid)
	if not grid.unsupported().is_empty():
		return false
	# Aita tai muu myöhemmin lisätty este on voinut osua kohteen ruutuun.
	if map.has("target") and grid.props.has(map["target"]):
		return false
	# Kaikkien kohteiden pitää olla yhteydessä toisiinsa. Tarkistetaan kerran, ei joka arvauksella.
	var goals: Array = enemies.map(func(e: Array) -> Vector3i: return e[1])
	var group: String = Rules.section("objectives")[map["objective"]]["group"]
	for thing: Vector3i in ([map["safe"]] if map.has("safe") else []) + ([map["target"]] if map.has("target") else []) + map.get("supplies", []):
		var beside: Array = Combat.ORTHOGONAL.map(func(d: Vector3i) -> Vector3i: return thing + d).filter(
				func(n: Vector3i) -> bool: return grid.is_free(n))
		if beside.is_empty():
			return false
		goals.append(beside[0])
	# Haku alkaa maasta: katolta pääsisi alas hyppäämällä, vaikka ylös ei olisi reittiä.
	var ground := goals.filter(func(g: Vector3i) -> bool: return g.z == 0)
	var cost := grid.routes_to(goals[0] if ground.is_empty() else ground[0])
	if not goals.all(func(g: Vector3i) -> bool: return cost.has(g)):
		return false
	var edge: Array[Vector3i] = []
	for x in range(2, grid.size.x - 2):
		for y: int in [2, 3, grid.size.y - 4, grid.size.y - 3]:
			edge.append(Vector3i(x, y, 0))
	for y in range(4, grid.size.y - 4):
		for x: int in [2, 3, grid.size.x - 4, grid.size.x - 3]:
			edge.append(Vector3i(x, y, 0))
	if group == "defend":
		# Puolustettava kohde on keskempänä: pankissa tai missä tahansa kentällä.
		edge.clear()
		for i in 60:
			edge.append(Vector3i(rng.randi_range(8, grid.size.x - 9), rng.randi_range(8, grid.size.y - 9), 0))
		if map["objective"] == "guard":
			edge.assign(map["rooms"])
	if group == "ambush":
		edge = _ambush(map, grid, cost, rng)
		if edge.is_empty():
			return false
	if map.has("train"):
		edge.assign([map["train"]["start"]])
	if group == "passage":   # reitti eteenpäin on kentän toisessa päässä
		edge = edge.filter(func(c: Vector3i) -> bool: return Combat.distance(c, map["target"]) >= 30 and not map.get("gate", Rect2i()).has_point(Vector2i(c.x, c.y)))
	if map.has("entry"):
		edge.assign([map["entry"]])
	edge = edge.filter(func(c: Vector3i) -> bool: return not grid.water.has(c))
	if edge.is_empty():
		return false
	# Pomojen kentillä korkealta näkee kauas, mutta pelaajan huomaa vasta läheltä.
	var far := 20 if map.has("boss_unit") else (START_DISTANCE if map.has("train") or map.has("entry") else 999)
	for i in 60:
		var c := edge[rng.randi_range(0, edge.size() - 1)]
		if not grid.is_free(c) or grid.ladders.has(c) or not cost.has(c) or not (group == "ambush" or enemies.all(func(e: Array) -> bool:
				var away := Combat.distance(c, e[1])
				return away >= START_DISTANCE and (away > far or not Combat.can_see(grid, e[1], c)))):
			continue
		if group == "message":
			var ends := edge.filter(func(e: Vector3i) -> bool: return cost.has(e) and Combat.distance(e, c) >= int(Rules.section("missions")["message_distance"]))
			if ends.is_empty():
				continue
			map["target"] = ends[rng.randi_range(0, ends.size() - 1)]
		if ground.is_empty():
			var climb := grid.routes_to(c)
			if not goals.all(func(g: Vector3i) -> bool: return climb.has(g)):
				return false
		map["layers"][0][c.y][c.x] = "P"
		map["start"] = c
		_clear_kegs(map, group)
		return true
	return false


## Ruutitynnyri ei ole aivan lähtöpaikan, vangin tai suojeltavan vieressä: sen paikalla on laatikko (kohta 134).
static func _clear_kegs(map: Dictionary, group: String) -> void:
	var clear := float(Rules.weapon("keg")["clear"])
	var spots: Array = [[map["start"], clear * 2.0 if group == "defend" else clear]]   # suojeltava tulee lähtöpaikan lähelle
	if map["objective"] in ["rescue", "hanging"]:
		spots.append([map["target"], clear])
	for rows: Array in map["layers"]:
		for y in rows.size():
			for x in rows[y].size():
				if rows[y][x] == "D" and spots.any(func(s: Array) -> bool: return Vector2(x - s[0].x, y - s[0].y).length() <= s[1]):
					rows[y][x] = "B"


## Tehtävän kohteet, joita vartioidaan. Sillalla kumpikin pää on oma kohteensa.
static func guarded(map: Dictionary, difficulty: int) -> Array:
	if not Rules.section("objectives")[map["objective"]]["group"] in ["fetch", "destroy", "rescue"]:
		return []
	if map["objective"] == "demolition":
		var ends := {}
		for c: Vector3i in map["supplies"]:
			ends[c.x] = ends.get(c.x, Vector3i.ZERO) + c
		return ends.values().map(func(sum: Vector3i) -> Vector3i: return sum / 2)
	if map.has("supplies"):
		return map["supplies"].duplicate()
	var goal: Variant = map.get("safe", map.get("target"))
	if goal == null:
		return []
	return [goal, goal] if difficulty >= int(Rules.section("alert")["guard_skulls"]) else [goal]


## Siirtää kaukaisimpia vihollisia vartioimaan kohdetta, jos siellä ei ole jo ketään. map["guards"]: vartijan ruutu -> kohde.
## Enintään puolet vihollisista vartioi. Omat nopat, joten kenttä pysyy muuten samana.
static func _post_guards(map: Dictionary, difficulty: int, dice_seed: int) -> void:
	map["guards"] = {}
	var goals := guarded(map, difficulty)
	if goals.is_empty():
		return
	var grid := Grid.new()
	var foes := {}   # ruutu -> kirjain
	for s: Array in fill(map, grid):
		foes[s[1]] = s[0]
	var dice := RandomNumberGenerator.new()
	dice.seed = dice_seed
	var gap := int(Rules.section("campaign")["group_gap"])
	var reach := int(Rules.section("alert")["guard_range"])
	var taken: Array = [map.get("target")] + map.get("supplies", [])
	var plain := func(c: Vector3i) -> bool: return not ENEMIES[foes[c]].begins_with("boss") and ENEMIES[foes[c]] != "nemesis"
	var sees := func(c: Vector3i, goal: Vector3i) -> bool:
		return Combat.can_see(grid, c, goal) or Combat.ORTHOGONAL.any(func(d: Vector3i) -> bool: return grid.is_free(goal + d) and Combat.can_see(grid, c, goal + d))
	for goal: Vector3i in goals.slice(0, ceili(foes.size() / 2.0)):
		var free: Array = foes.keys().filter(func(c: Vector3i) -> bool: return plain.call(c) and not map["guards"].has(c))
		var near: Array = free.filter(func(c: Vector3i) -> bool: return Combat.distance(c, goal) <= reach and (c.z == goal.z or sees.call(c, goal)))
		if not near.is_empty():
			near.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return Combat.distance(a, goal) < Combat.distance(b, goal))
			map["guards"][near[0]] = goal
			continue
		if free.is_empty():
			return
		# Tarkka-ampuja jää paikalleen, jos muitakin on.
		var walkers: Array = free.filter(func(c: Vector3i) -> bool: return ENEMIES[foes[c]] != "sniper")
		if walkers.is_empty():
			walkers = free
		walkers.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return Combat.distance(a, goal) > Combat.distance(b, goal))
		var beside: Array = Combat.ORTHOGONAL.map(func(d: Vector3i) -> Vector3i: return goal + d).filter(func(c: Vector3i) -> bool: return grid.is_free(c))
		if beside.is_empty():
			return
		var cost := grid.routes_to(beside[0])
		var spots: Array = cost.keys().filter(func(c: Vector3i) -> bool:
			return c.z == goal.z and Combat.distance(c, goal) <= reach - 1 and grid.is_free(c) and not grid.ladders.has(c) and not c in taken \
					and c.x > 0 and c.y > 0 and c.x < grid.size.x - 1 and c.y < grid.size.y - 1 \
					and foes.keys().all(func(o: Vector3i) -> bool: return Combat.plan(c - o).length() >= 1.5) and sees.call(c, goal))
		if spots.is_empty():
			continue
		# Yksin tai vajaaseen ryhmään, jotta hälytys ei leviä ryhmästä toiseen. Kaukaisin, jonka siirto onnistuu niin.
		var from: Vector3i = walkers[0]
		var apart: Array = []
		for one: Vector3i in walkers:
			var others: Array = foes.keys().filter(func(c: Vector3i) -> bool: return c != one)
			apart = spots.filter(func(c: Vector3i) -> bool: return _chain(c, others, gap).size() <= 3)
			if not apart.is_empty():
				from = one
				break
		if not apart.is_empty():
			spots = apart
		var to: Vector3i = spots[dice.randi_range(0, spots.size() - 1)]
		var layers: Array = map["layers"]
		var inside := Combat.ORTHOGONAL.any(func(d: Vector3i) -> bool: return from.z == 0 and layers[0][from.y + d.y][from.x + d.x] == ",")
		layers[from.z][from.y][from.x] = "=" if from.z > 0 else ("," if inside else ".")
		layers[to.z][to.y][to.x] = foes[from]
		foes[to] = foes[from]
		foes.erase(from)
		map["guards"][to] = goal


## Ruutu ja kaikki, joihin siinä olevan hälytys leviäisi.
static func _chain(first: Vector3i, others: Array, gap: int) -> Array:
	var chain: Array = [first]
	var left := others.duplicate()
	for c: Vector3i in chain:
		for o: Vector3i in left.duplicate():
			if Combat.distance(c, o) <= gap:
				left.erase(o)
				chain.append(o)
	return chain


## Vaikean lisäviholliset valmiiseen kenttään: ensin vajaisiin ryhmiin, sitten uusiin. Jos tila loppuu, loput jäävät pois.
## Omat nopat, joten kenttä on muuten sama kuin muilla vaikeuksilla.
static func _add_foes(map: Dictionary, count: int, difficulty: int) -> void:
	var grid := Grid.new()
	var spawns := fill(map, grid)
	var start: Vector3i = map["start"]
	var cost := grid.routes_to(start)
	var dice := RandomNumberGenerator.new()
	dice.seed = hash([start, spawns.size(), "vaikea"])
	var gap := int(Rules.section("campaign")["group_gap"])
	var ambush: bool = Rules.section("objectives")[map["objective"]]["group"] == "ambush"
	var far := 20 if map.has("boss_unit") else (START_DISTANCE if map.has("train") or map.has("entry") else 999)
	var taken: Array = [map.get("target"), map.get("ambush")] + map.get("supplies", [])
	var fits := func(c: Vector3i) -> bool:
		if c.z != 0 or not cost.has(c) or not grid.is_free(c) or grid.ladders.has(c) or c in taken or c.x < 1 or c.y < 1 or c.x > grid.size.x - 2 or c.y > grid.size.y - 2:
			return false
		var away := Combat.distance(c, start)
		return ambush or (away >= START_DISTANCE and (away > far or not Combat.can_see(grid, c, start)))
	# Ryhmä = ketju, jossa hälytys leviää
	var groups: Array = []
	var left: Array = spawns.filter(func(s: Array) -> bool: return s[0] != "P").map(func(s: Array) -> Vector3i: return s[1])
	while not left.is_empty():
		var chain: Array = [left.pop_back()]
		for c: Vector3i in chain:
			for other: Vector3i in left.duplicate():
				if Combat.distance(c, other) <= gap:
					left.erase(other)
					chain.append(other)
		groups.append(chain)
	var room: Array = cost.keys().filter(fits)
	for i in count:
		var best := Vector3i(-1, -1, 0)
		var home: Array = []
		for group: Array in groups + [[]]:
			if group.size() >= 3:
				continue
			var spots: Array = room.filter(func(c: Vector3i) -> bool: return (group.is_empty() or Combat.plan(c - group[0]).length() <= 4.0) \
					and groups.all(func(g: Array) -> bool: return g.all(func(o: Vector3i) -> bool: return Combat.plan(c - o).length() >= 1.5 if is_same(g, group) else Combat.distance(c, o) > gap)))
			if not spots.is_empty():
				best = spots[dice.randi_range(0, spots.size() - 1)]
				home = group
				break
		if best.x < 0:
			return
		if home.is_empty():
			groups.append(home)
		home.append(best)
		var id := "shotgun_bandit" if dice.randf() < float(Rules.section("difficulty")[str(clampi(difficulty, 1, 5))]["shotguns"]) else "bandit"
		if map.get("gang", "") != "" and dice.randf() < 0.5:
			id = "gang_" + map["gang"]
		map["layers"][0][best.y][best.x] = ENEMIES.find_key(id)


## Väijytys: rosvojen kohde (map["ambush"]) kentän keskelle, suojapaikkojen lähelle.
## Palauttaa pelaajan mahdolliset aloituspaikat, tyhjä = sopivaa kohdetta ei ole.
static func _ambush(map: Dictionary, grid: Grid, cost: Dictionary, rng: RandomNumberGenerator) -> Array[Vector3i]:
	var rules := Rules.section("nature")
	var middle := Vector3i(grid.size.x / 2, grid.size.y / 2, 0)
	var reach := int(rules["ambush_middle"])
	var out: Array[Vector3i] = []
	for i in 40:
		var goal := middle + Vector3i(rng.randi_range(-reach, reach), rng.randi_range(-reach, reach), 0)
		if Combat.plan(goal - middle).length() > reach or not grid.is_free(goal) or not cost.has(goal):
			continue
		var covers := 0
		for x in range(-7, 8):
			for y in range(-7, 8):
				var c := goal + Vector3i(x, y, 0)
				if covers < int(rules["ambush_covers"]) and Vector2(x, y).length() >= 3.0 and grid.is_free(c) and cost.has(c) and Combat.cover_for(grid, c, goal) != null and Combat.can_see(grid, c, goal):
					covers += 1
		if covers < int(rules["ambush_covers"]):
			continue
		var steps := grid.routes_to(goal)
		for c: Vector3i in steps:
			if c.z == 0 and steps[c] >= float(rules["ambush_start"][0]) and steps[c] <= float(rules["ambush_start"][1]) and grid.is_free(c):
				out.append(c)
		if not out.is_empty():
			map["ambush"] = goal
			return out
	return out


# --- Kentän rakentaja ---

class Builder:
	const LEFT := Vector2i.LEFT
	const RIGHT := Vector2i.RIGHT
	const UP := Vector2i.UP
	const DOWN := Vector2i.DOWN

	var rng: RandomNumberGenerator
	var map: Dictionary
	var size: Vector2i
	var layers: Array
	var used: Array[Rect2i] = []
	var posts: Array[Vector3i] = []    # paikkoja vihollisille
	var high: Array[Vector3i] = []     # korkeat paikat, sopivat tarkka-ampujalle
	var rooms: Array[Rect2i] = []      # talot, joihin kassakaappi mahtuu
	var biome: Dictionary
	var reserved: Dictionary = {}      # näihin ei sijoiteta ketään
	var boss_at := Vector3i(-1, -1, 0)
	var crowded := false   # tila ei riittänyt: vain kolmen hengen tiiviitä ryhmiä

	func _init(source: RandomNumberGenerator, biome_id: String, map_size := SIZE) -> void:
		rng = source
		size = map_size
		biome = Biomes.of(biome_id)
		for level in 4:
			var rows: Array = []
			for y in size.y:
				var row: Array = []
				row.resize(size.x)
				row.fill(".")
				rows.append(row)
			layers.append(rows)
		map = {"layers": layers, "tones": {}, "signs": {}, "lights": [], "lanterns": [], "fires": [], "roads": {}, "rails": {}, "pens": [], "herds": [], "biome": biome_id}

	func build(kind: String, objective: String) -> void:
		if kind == "train":
			_train()
			map["rooms"] = []
			return
		if kind == "tunnel":
			_tunnel()
			map["rooms"] = []
			return
		var gate := Vector2i.ZERO
		if objective in ["canyon", "cavemouth"]:
			gate = pick([LEFT, RIGHT, UP, DOWN] if objective == "canyon" else [LEFT, UP])   # suuaukko aukeaa kameraan päin
			map["gate"] = {LEFT: Rect2i(0, 0, 9, size.y), RIGHT: Rect2i(size.x - 9, 0, 9, size.y), UP: Rect2i(0, 0, size.x, 9), DOWN: Rect2i(0, size.y - 9, size.x, 9)}[gate]
			used.append(map["gate"])
		match kind:
			"bandit_camp": _camp()
			"ghost_town": _ghost_town()
			"ranch": _ranch()
			"mine": _mine()
			"forest_camp": _forest()
			"hill_camp": _hills()
			"black_street": _black_street()
			"iron_mine": _iron_mine()
			"treetops": _treetops()
			"smoke_gorge": _smoke_gorge()
			"silver_fort": _silver_fort()
		map["rooms"] = rooms.map(func(r: Rect2i) -> Vector3i: return Vector3i(r.position.x + r.size.x / 2, r.position.y + r.size.y / 2 , 0))
		_put_target(objective)
		if BOSS_KINDS.has(kind):
			scatter(rng.randi_range(70, 100))
			return
		if kind == "forest_camp":
			for what: String in ["outcrop", "log_camp", "small_camp", "old_cabin"]:
				if rng.randf() < 0.6:
					_spot(what)
			_grow_trees()
			return
		# Vaihtelevat kohteet täyttävät ison kentän, joten jokainen kenttä on erilainen.
		var spots := ["graves", "wreck", "outcrop", "outcrop", "log_camp", "fort", "orchard", "old_cabin", "powder", "corral", "small_camp"]
		for i in rng.randi_range(6, 8):
			_spot(spots.pop_at(rng.randi_range(0, spots.size() - 1)))
		scatter(rng.randi_range(110, 150))
		if gate != Vector2i.ZERO:
			_open_gate(gate, objective)

	## Reitti seuraavaan osaan kentän reunalla: rotko ja silta tai kiviin tukkeutunut luolan suuaukko (kohta 183).
	func _open_gate(side: Vector2i, objective: String) -> void:
		var strip: Rect2i = map["gate"]
		if rooms.any(func(r: Rect2i) -> bool: return r.grow(1).intersects(strip)):
			return   # talo jäi reunalle, arvotaan uusi kenttä
		for x in range(strip.position.x, strip.end.x):
			for y in range(strip.position.y, strip.end.y):
				var c := Vector2i(x, y)
				for level in 4:
					put(c, ".", level)
				map["roads"].erase(c)
				map["rails"].erase(c)
		for list: Array in [posts, high]:
			for c: Vector3i in list.duplicate():
				if strip.has_point(Vector2i(c.x, c.y)):
					list.erase(c)
		var across := side.x == 0   # kulkeeko reuna vaakaan
		var length := size.x if across else size.y
		var middle := rng.randi_range(length / 3, length * 2 / 3)
		var at := func(u: int, v: int) -> Vector2i:   # u reunaa pitkin, v reunasta sisään
			var inward := v if side in [LEFT, UP] else (size.y if across else size.x) - 1 - v
			return Vector2i(u, inward) if across else Vector2i(inward, u)
		if objective == "canyon":
			map["gorge"] = {}
			for u in length:
				for v in range(3, 7):
					if absi(u - middle) <= 1:
						put(at.call(u, v), ",")
					else:
						put(at.call(u, v), "~")
						map["gorge"][at.call(u, v)] = true
			for v: int in [0, 1, 2, 7, 8]:
				for u in range(middle - 1, middle + 2):
					map["roads"][at.call(u, v)] = true
			var a: Vector2i = at.call(middle - 1, 3)
			var b: Vector2i = at.call(middle + 1, 6)
			map["bridges"] = [[Rect2i(a.min(b), (a - b).abs() + Vector2i.ONE), across, true]]
			map["target"] = Vector3i(at.call(middle, 1).x, at.call(middle, 1).y, 0)
			return
		map["cave"] = {}
		for u in range(middle - 5, middle + 6):
			for v in 5:
				var c: Vector2i = at.call(u, v)
				if u == middle and v in [2, 3]:
					put(c, "~")
					map["cave"][c] = true
				elif absi(u - middle) + maxi(0, v - 2) < 6:
					put(c, "X")
					if u != middle and absi(u - middle) + v < 7:
						put(c, "X", 1)
		for u: int in [middle - 1, middle + 1]:
			put(at.call(u, 5), "K")
		for v in range(5, 9):
			map["roads"][at.call(middle, v)] = true
		var mouth: Vector2i = at.call(middle, 4)
		map["mouth"] = Vector3i(mouth.x, mouth.y, 0)
		var front: Vector2i = at.call(middle, 5)
		map["target"] = Vector3i(front.x, front.y, 0)
		reserved[front] = true

	## Luola: kammioita peräkkäin, käytävät välissä ja kiertotie yhden ohi. Sisään vasemmalta, ulos oikealta.
	func _tunnel() -> void:
		var open := {}
		var dig := func(c: Vector2i, reach: float) -> void:
			for x in range(-6, 7):
				for y in range(-6, 7):
					var p := c + Vector2i(x, y)
					if Vector2(x, y).length() <= reach and p.x >= 2 and p.y >= 2 and p.x < size.x - 2 and p.y < size.y - 2:
						open[p] = true
		var walk := func(from: Vector2i, to: Vector2i) -> void:
			var steps := maxi(absi(to.x - from.x), absi(to.y - from.y))
			for i in steps + 1:
				dig.call(Vector2i(Vector2(from).lerp(Vector2(to), float(i) / maxi(1, steps)).round()), 1.5)
		var rooms_at: Array[Vector2i] = []
		for x: int in [4, 21, 33, 45, 58]:
			var c := Vector2i(x + (rng.randi_range(-1, 1) if x in range(10, 50) else 0), rng.randi_range(7, size.y - 8))
			if not rooms_at.is_empty():
				walk.call(rooms_at[-1], c)
			rooms_at.append(c)
			dig.call(c, 2.3 if x == 4 else rng.randf_range(3.5, 5.2))
		var skip := rng.randi_range(1, 2)
		var around := Vector2i(rooms_at[skip + 1].x, 4 if rooms_at[skip + 1].y > size.y / 2 else size.y - 5)
		walk.call(rooms_at[skip], around)
		walk.call(around, rooms_at[skip + 2])
		walk.call(rooms_at[-1], Vector2i(size.x - 4, rooms_at[-1].y))
		map["cave"] = {}
		for x in size.x:
			for y in size.y:
				var c := Vector2i(x, y)
				if open.has(c):
					continue
				if range(9).any(func(k: int) -> bool: return open.has(c + Vector2i(k % 3 - 1, k / 3 - 1))):
					put(c, "X")
				else:
					put(c, "~")
					map["cave"][c] = true
		map["entry"] = Vector3i(rooms_at[0].x - 1, rooms_at[0].y, 0)
		map["target"] = Vector3i(size.x - 4, rooms_at[-1].y, 0)
		reserved[Vector2i(size.x - 4, rooms_at[-1].y)] = true
		for i in range(1, rooms_at.size()):
			var c := rooms_at[i]
			if i == skip + 1 or rng.randf() < 0.3:
				fire(c)
			else:
				map["lanterns"].append(Vector3(c.x + 0.5, 0, c.y + 0.5))
				used.append(Rect2i(c, Vector2i.ONE))
			post(c + pick([LEFT, UP, DOWN]) * 2)
			var half := (rooms_at[i - 1] + c) / 2
			if i > 1:
				post(half)
			for k in rng.randi_range(3, 5):
				drop(c + Vector2i(rng.randi_range(-4, 4), rng.randi_range(-4, 4)), pick(["B", "p", "M", "B", "D", "R"]))
		post(around)

	func pick(options: Array) -> Variant:
		return options[rng.randi_range(0, options.size() - 1)]

	func get_at(c: Vector2i, level := 0) -> String:
		if c.x < 0 or c.y < 0 or c.x >= size.x or c.y >= size.y:
			return "."
		return layers[level][c.y][c.x]

	func put(c: Vector2i, what: String, level := 0) -> void:
		if c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y:
			layers[level][c.y][c.x] = what

	## Kuten put, mutta vain tyhjään maahan.
	func drop(c: Vector2i, what: String) -> void:
		if get_at(c) == "." and not c in map["fires"]:
			put(c, what)

	## Vapaa paikka suorakulmiolle niin, että ympärille jää väylä.
	func fit(dims: Vector2i, near := Vector2i(-1, -1), spread := 99) -> Rect2i:
		for i in 60:
			var c := Vector2i(rng.randi_range(2, size.x - dims.x - 3), rng.randi_range(2, size.y - dims.y - 3))
			if near.x >= 0:
				c = near + Vector2i(rng.randi_range(-spread, spread), rng.randi_range(-spread, spread)) - dims / 2
				c = c.clamp(Vector2i(2, 2), size - dims - Vector2i(3, 3))
			var rect := Rect2i(c, dims)
			if used.all(func(other: Rect2i) -> bool: return not rect.grow(1).intersects(other.grow(1))):
				used.append(rect)
				return rect
		return Rect2i()

	func post(c: Vector2i, level := 0) -> void:
		(high if level > 0 else posts).append(Vector3i(c.x, c.y, level))

	# --- Rakennukset ---

	## front: suunta, johon pääovi avautuu. options: role, tone, sign, porch, floors (1 tai 2), crates, ladder
	func house(r: Rect2i, front: Vector2i, options := {}) -> void:
		var role: String = options.get("role", "house")
		var last := r.end - Vector2i.ONE
		var middle := r.position + r.size / 2
		var tall: bool = options.get("floors", 1) == 2
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				var c := Vector2i(x, y)
				var wall := x in [r.position.x, last.x] or y in [r.position.y, last.y]
				put(c, "W" if wall else ",")
				put(c, ("W" if wall else "=") if tall else "=", 1)
				if tall:
					put(c, "=", 2)
				map["tones"][c] = options.get("tone", 1)
		var sides := {LEFT: Vector2i(r.position.x, middle.y), RIGHT: Vector2i(last.x, middle.y),
				UP: Vector2i(middle.x, r.position.y), DOWN: Vector2i(middle.x, last.y)}
		for side: Vector2i in sides:
			var c: Vector2i = sides[side]
			var along := Vector2i(absi(side.y), absi(side.x))
			var half := (r.size.x if along.x else r.size.y) / 2
			for level in (2 if tall else 1):
				if side == front:
					put(c, "," if level == 0 else "=", level)
					if role == "barn":
						put(c - along, ",")
				elif role != "barn":
					put(c, "I", level)
				var step := 2
				while step < half - 1 or (step == 2 and half > 2 and side == front):
					for spot: Vector2i in [c + along * step, c - along * step]:
						var corner := spot.x in [r.position.x, last.x] and spot.y in [r.position.y, last.y]
						if r.has_point(spot) and not corner and rng.randf() < 0.85:
							put(spot, "I", level)
					step += 2
		var openings: Array = map.get_or_add("openings", [])
		if role != "barn":
			for level in (2 if tall else 1):
				openings.append([Vector3i(sides[front].x, sides[front].y, level), front])
		if rng.randf() < 0.5:
			put(sides[-front], ",")   # takaovi
			openings.append([Vector3i(sides[-front].x, sides[-front].y, 0), -front])
		_furnish(r, role, front)
		if options.get("porch", false) or tall:
			_porch(r, front, tall)
		if options.has("sign"):
			_signboard(r, front, options["sign"], 2 if tall else 1)
		if options.get("ladder", not tall) and options.get("crates", true):
			var side := Vector2i(front.y, front.x) * (1 if rng.randf() < 0.5 else -1)
			put(sides[side] + side + front, "H")
			post(middle, 1)
		if options.get("crates", true):
			for i in rng.randi_range(1, 2):
				var c := Vector2i(rng.randi_range(r.position.x + 1, last.x - 1), rng.randi_range(r.position.y + 1, last.y - 1))
				if c != middle:
					put(c, "B", 2 if tall else 1)
		post(middle)
		if tall:
			post(middle, 1)
		if role != "barn":
			rooms.append(r)
		map["lights"].append([Vector3(middle.x + 0.5, 1.7, middle.y + 0.5), 5.0])
		map["lanterns"].append(Vector3(r.end.x - 0.5, 0, r.end.y + 0.08))

	## Kuisti ovien edessä. Kaksikerroksisessa talossa sen päällä on parveke, jolta pääsee katolle.
	func _porch(r: Rect2i, front: Vector2i, tall: bool) -> void:
		var along := Vector2i(absi(front.y), absi(front.x))
		var length := r.size.x if along.x else r.size.y
		var origin := Vector2i(r.position.x if front.x <= 0 else r.end.x - 1, r.position.y if front.y <= 0 else r.end.y - 1) + front
		for i in length:
			var c := origin + along * i
			put(c, ",")
			put(c, "=", 1)
			map["tones"][c] = map["tones"][c - front]
			if i in [0, length - 1] or (length > 7 and i in [length / 2 - 2, length / 2 + 2]):
				put(c, "K")
		if tall:
			# Tikkaat maasta kuistin päähän ja parvekkeelta katolle
			put(origin - along, "H")
			put(origin + along, "H", 1)
			post(origin + along * (length - 2), 1)

	func _signboard(r: Rect2i, front: Vector2i, text: String, level: int) -> void:
		if front.y == 0:
			return
		var y := r.end.y - 1 if front == DOWN else r.position.y
		var from := r.position.x + (r.size.x - text.length()) / 2
		for i in text.length():
			var c := Vector2i(from + i, y)
			var letter := text[i] if front == DOWN else text[text.length() - 1 - i].to_lower()
			put(c, "g", level)
			map["signs"][Vector3i(c.x, c.y, level)] = letter

	func _furnish(r: Rect2i, role: String, front: Vector2i) -> void:
		var inner := r.grow(-1)
		var middle := r.position + r.size / 2
		var back := middle - front * ((inner.size.y if front.y else inner.size.x) / 2)
		var along := Vector2i(absi(front.y), absi(front.x))
		var corners: Array[Vector2i] = [inner.position, inner.end - Vector2i.ONE,
				Vector2i(inner.end.x - 1, inner.position.y), Vector2i(inner.position.x, inner.end.y - 1)]
		var things: Dictionary = {
			"house": "kbs", "saloon": "bbbs", "bank": "sb", "store": "ssBB", "doctor": "kks", "barn": "OOOB", "mine": "BpDs", "camp": "kBb",
		}
		if role in ["saloon", "bank", "store"]:
			for i in range(-1, 2):   # tiski poikittain, päistä pääsee ohi
				if inner.has_point(middle - front * 2):
					put(middle + along * i - front, "c")
		for i in things.get(role, "kB").length():
			var c := corners[i % 4] if i < 4 else back
			if get_at(c) == ",":
				put(c, things.get(role, "kB")[i])

	## Kaksikerroksinen vartiotorni: alempi taso 4x3, ylempi 3x3. Tikkaat ovat alemman tason
	## ulokkeella, jotta niiden yllä ei ole lattiaa.
	func tower(near := Vector2i(-1, -1), spread := 99) -> void:
		var r := fit(Vector2i(4, 3), near, spread)
		if r.size.x == 0:
			return
		var ledge_left := rng.randf() < 0.5
		var ledge := r.position.x if ledge_left else r.position.x + 3
		var left := r.position.x + 1 if ledge_left else r.position.x
		var y := r.position.y
		for x in 4:
			for dy in 3:
				put(Vector2i(r.position.x + x, y + dy), "=", 1)
				map["tones"][Vector2i(r.position.x + x, y + dy)] = 2
		for x in 3:
			for dy in 3:
				put(Vector2i(left + x, y + dy), "=", 2)
		for dy: int in [0, 2]:
			for x: int in [r.position.x, r.position.x + 3]:
				put(Vector2i(x, y + dy), "K")
			for x: int in [left, left + 2]:
				put(Vector2i(x, y + dy), "K", 1)
		put(Vector2i(ledge, y - 1), "H")
		put(Vector2i(ledge, y + 1), "H", 1)
		var middle := Vector2i(left + 1, y + 1)
		put(middle + pick([UP, DOWN]), pick(["B", "w"]), 2)
		put(middle + (LEFT if ledge_left else RIGHT) * -1, pick(["B", "=", "w"]), 2)
		high.push_front(Vector3i(middle.x, middle.y, 2))
		map["lights"].append([Vector3(left + 1.5, 1.8, y + 1.5), 4.5])

	func fire(c: Vector2i) -> void:
		map["fires"].append(c)
		for seat: Vector2i in [Vector2i(-1, -2), Vector2i(1, -2), Vector2i(-1, 2), Vector2i(1, 2)]:
			if rng.randf() < 0.7:
				drop(c + seat, "L")
		post(c + pick([LEFT, RIGHT]) + pick([UP, DOWN]))

	func tent(near: Vector2i, spread: int) -> void:
		var r := fit(Vector2i(2, rng.randi_range(2, 3)), near, spread)
		for x in r.size.x:
			for y in r.size.y:
				put(r.position + Vector2i(x, y), "A")

	## Aita suorakulmion ympärille, aukkoja jää väliin.
	func ring(r: Rect2i, what: String, gap: float) -> void:
		var last := r.end - Vector2i.ONE
		var open := 0
		var cells: Array[Vector2i] = []
		for x in range(r.position.x, r.end.x):
			cells.append(Vector2i(x, r.position.y))
		for y in range(r.position.y + 1, r.end.y):
			cells.append(Vector2i(last.x, y))
		for x in range(last.x - 1, r.position.x - 1, -1):
			cells.append(Vector2i(x, last.y))
		for y in range(last.y - 1, r.position.y, -1):
			cells.append(Vector2i(r.position.x, y))
		var start := rng.randi_range(0, cells.size() - 1)
		for i in cells.size():
			if open > 0 or i < 2:
				open -= 1
			elif rng.randf() < gap:
				open = 2
			else:
				drop(cells[(start + i) % cells.size()], what)

	# --- Kenttätyypit ---

	func _camp() -> void:
		var middle := Vector2i(size.x / 2 + rng.randi_range(-7, 7), size.y / 2 + rng.randi_range(-6, 6))
		used.append(Rect2i(middle - Vector2i(2, 2), Vector2i(5, 5)))
		fire(middle)
		for i in rng.randi_range(1, 2):
			tower(middle, 13)
		for i in rng.randi_range(3, 4):
			var r := fit(Vector2i(rng.randi_range(5, 8), rng.randi_range(5, 6)), middle, 13)
			if r.size.x:
				house(r, _toward(r, middle), {"role": pick(["camp", "house", "store"]), "tone": pick([1, 2, 3])})
		for i in rng.randi_range(5, 8):
			tent(middle, 12)
		var second := middle + Vector2i(rng.randi_range(-9, 9), rng.randi_range(-9, 9))
		if fit(Vector2i(5, 5), second, 5).size.x:
			fire(used[-1].position + Vector2i(2, 2))
		ring(Rect2i(middle - Vector2i(16, 14), Vector2i(33, 29)).intersection(Rect2i(1, 1, size.x - 2, size.y - 2)), pick(["Y", "Y", "w"]), 0.16)

	## Leiri kukkuloiden välissä. Laelta näkee kauas, ja sinne noustaan kiviportaita (kohta 182).
	func _hills() -> void:
		var middle := size / 2 + Vector2i(rng.randi_range(-4, 4), rng.randi_range(-4, 4))
		used.append(Rect2i(middle - Vector2i(3, 3), Vector2i(7, 7)))
		fire(middle)
		map["hill"] = {}
		map["slopes"] = {}
		for i in rng.randi_range(4, 6):
			_hill(middle, 15 if i < 2 else 99)
		for i in rng.randi_range(2, 3):
			var r := fit(Vector2i(rng.randi_range(5, 7), rng.randi_range(5, 6)), middle, 14)
			if r.size.x:
				house(r, _toward(r, middle), {"role": pick(["camp", "house", "store"]), "tone": pick([1, 2, 3])})
		for i in rng.randi_range(4, 6):
			tent(middle, 12)

	## Pyöreähkö kukkula: yksi kerros, isoimmilla toinen laki. Jokaiseen kerrokseen vie vähintään kahdet portaat.
	func _hill(near: Vector2i, spread: int) -> void:
		var dims := Vector2i(rng.randi_range(9, 14), rng.randi_range(8, 12))
		var r := fit(dims, near, spread)
		if r.size.x == 0:
			return
		var mound := func(grow: float) -> Dictionary:
			var out := {}
			for x in dims.x:
				for y in dims.y:
					var d := ((Vector2(x + 0.5, y + 0.5) - Vector2(dims) / 2.0) / (Vector2(dims) / 2.0 - Vector2(grow, grow))).length()
					if d < 1.0:
						out[r.position + Vector2i(x, y)] = true
			return out
		var tiers: Array = [mound.call(1.0)]
		if dims.x >= 11 and dims.y >= 10:
			tiers.append(mound.call(3.2))
		for level in tiers.size():
			for c: Vector2i in tiers[level]:
				put(c, "^", level)
				put(c, "=", level + 1)
				map["hill"][c] = true
			# Portaat eri puolille: paikka on alemmalla tasolla kukkulan vieressä.
			var feet: Array = []
			for c: Vector2i in tiers[level]:
				for d: Vector2i in [LEFT, RIGHT, UP, DOWN]:
					var foot := c + d
					var ways := [LEFT, RIGHT, UP, DOWN].filter(func(e: Vector2i) -> bool: return tiers[level].has(foot + e)).size()
					if not tiers[level].has(foot) and ways == 1:
						feet.append(foot)
			_shuffle(feet)
			var chosen: Array = []
			for foot: Vector2i in feet:
				if chosen.size() < 3 - level and chosen.all(func(o: Vector2i) -> bool: return (o - foot).length() > 4.0):
					chosen.append(foot)
					put(foot, "H", level)
					map["slopes"][Vector3i(foot.x, foot.y, level)] = true
		var top: int = tiers.size()
		var center := r.position + dims / 2
		high.append(Vector3i(center.x, center.y, top))
		for k in rng.randi_range(3, 5):
			var c: Vector2i = tiers[0].keys()[rng.randi_range(0, tiers[0].size() - 1)]
			var level := 2 if top == 2 and tiers[1].has(c) else 1
			if c != center and get_at(c, level) == "=" and range(9).all(func(n: int) -> bool: return get_at(c + Vector2i(n % 3 - 1, n / 3 - 1), level) != "H" and get_at(c + Vector2i(n % 3 - 1, n / 3 - 1), level - 1) != "H"):
				put(c, pick(["R", "J", "v", "R", "B"]), level)

	## Leiri aukiolla tiheän metsän keskellä. Joki virtaa kentän poikki, ja sen yli pääsee kahdelta sillalta tai kahlaamalla (kohta 182).
	func _forest() -> void:
		var across := rng.randf() < 0.5   # virtaako joki vaakaan
		var side := 1 if rng.randf() < 0.5 else -1
		_river(across, side)
		var shift := Vector2i(rng.randi_range(-5, 5), -side * rng.randi_range(4, 7))
		var middle := size / 2 + (shift if across else Vector2i(shift.y, shift.x))
		used.append(Rect2i(middle - Vector2i(3, 3), Vector2i(7, 7)))
		fire(middle)
		if rng.randf() < 0.7:
			_lake(middle)
		for i in rng.randi_range(2, 3):
			var r := fit(Vector2i(rng.randi_range(5, 7), rng.randi_range(5, 6)), middle, 11)
			if r.size.x:
				house(r, _toward(r, middle), {"role": pick(["camp", "house", "store"]), "tone": pick([2, 3])})
		if rng.randf() < 0.6:
			tower(middle, 12)
		for i in rng.randi_range(4, 6):
			tent(middle, 9)
		for i in rng.randi_range(4, 7):
			drop(middle + Vector2i(rng.randi_range(-7, 7), rng.randi_range(-7, 7)), pick(["p", "p", "L", "B"]))
		for i in 4:
			var c := Vector2i(rng.randi_range(8, size.x - 9), rng.randi_range(8, size.y - 9))
			if get_at(c) == ".":
				post(c)

	## Mutkitteleva joki ja kaksi suoraa kohtaa silloille: toinen puuta, toinen kiveä.
	func _river(across: bool, side: int) -> void:
		var length := size.x if across else size.y
		var wide := size.y if across else size.x
		var line := wide / 2.0 + side * rng.randi_range(7, 11)
		var bend := rng.randf() * TAU
		var half := 1
		var at := func(i: int, j: int) -> Vector2i: return Vector2i(i, j) if across else Vector2i(j, i)
		var banks: Array = []
		for i in length:
			if i % 7 == 0:
				half = rng.randi_range(1, 2)
			var middle := roundi(line + sin(i * 0.16 + bend) * 3.0)
			banks.append([middle - half, middle + half - (1 if half == 2 else 0)])
		var wood := rng.randf() < 0.5
		map["bridges"] = []
		for i: int in [rng.randi_range(9, length / 2 - 6), rng.randi_range(length / 2 + 5, length - 11)]:
			var from: int = banks[i][0]
			var to: int = banks[i][1]
			for k in range(-1, 4):
				banks[i + k] = [from, to]
			map["bridges"].append([Rect2i(at.call(i, from), Vector2i(3, to - from + 1) if across else Vector2i(to - from + 1, 3)), across, wood])
			wood = not wood
		for i in length:
			for j in range(banks[i][0], banks[i][1] + 1):
				put(at.call(i, j), "~")
			used.append(Rect2i(at.call(i, banks[i][0]), Vector2i(1, banks[i][1] - banks[i][0] + 1) if across else Vector2i(banks[i][1] - banks[i][0] + 1, 1)))
		map["stones"] = {}
		for bridge: Array in map["bridges"]:
			for x in bridge[0].size.x:
				for y in bridge[0].size.y:
					var c: Vector2i = bridge[0].position + Vector2i(x, y)
					put(c, "," if bridge[2] else ".")
					if not bridge[2]:
						map["stones"][c] = true
						map["roads"][c] = true
			used.append(bridge[0].grow(1))

	## Järvi: reunoilla kahlataan, keskellä on liian syvää.
	func _lake(away: Vector2i) -> void:
		var dims := Vector2i(rng.randi_range(8, 12), rng.randi_range(7, 10))
		var r := fit(dims)
		if r.size.x == 0 or Rect2i(away - Vector2i(6, 6), Vector2i(13, 13)).intersects(r):
			used.erase(r)
			return
		var deep := {}
		for x in dims.x:
			for y in dims.y:
				var p := (Vector2(x + 0.5, y + 0.5) / Vector2(dims) - Vector2(0.5, 0.5)).length() * 2.0 + rng.randf() * 0.12
				if p < 1.0:
					put(r.position + Vector2i(x, y), "~")
				if p < 0.58:
					deep[r.position + Vector2i(x, y)] = true
		map["deep"] = deep

	## Tiheä metsä: puita kaikkialle paitsi leirin aukiolle. Puun vieressä on aina kulkutila.
	func _grow_trees() -> void:
		var camp := map["fires"][0] as Vector2i
		var kinds: String = biome["scatter"]
		var cells: Array = []
		for x in size.x:
			for y in size.y:
				cells.append(Vector2i(x, y))
		_shuffle(cells)
		var left := int(Rules.section("nature")["forest"]["trees"])
		for c: Vector2i in cells:
			if left <= 0:
				return
			if get_at(c) != "." or get_at(c, 1) != "." or map["roads"].has(c) or (c - camp).length() < 8.0 or posts.has(Vector3i(c.x, c.y, 0)) or reserved.has(c) \
					or map["fires"].any(func(f: Vector2i) -> bool: return (f - c).length() < 3.0):
				continue
			var near := 0
			for k in 9:
				var here := get_at(c + Vector2i(k % 3 - 1, k / 3 - 1))
				if here in [",", "H", "W", "I", "K"]:
					near = 9
				elif not here in [".", "~"]:
					near += 1
			if near > 1:
				continue
			put(c, kinds[rng.randi_range(0, kinds.length() - 1)])
			left -= 1

	func _ghost_town() -> void:
		var street := size.y / 2 + rng.randi_range(-5, 5)
		for x in size.x:
			for y in range(street - 2, street + 2):
				map["roads"][Vector2i(x, y)] = true
		used.append(Rect2i(0, street - 1, size.x, 2))
		var signs := ["SALOON", "BANK", "STORE", "HOTEL", "JAIL", "GUNS", "DOCTOR", "MAIL"]
		var roles := {"SALOON": "saloon", "BANK": "bank", "STORE": "store", "GUNS": "store", "DOCTOR": "doctor"}
		for side: Vector2i in [DOWN, UP]:   # pohjoispuolen talot avautuvat etelään ja päinvastoin
			var x := rng.randi_range(5, 9)
			while x < size.x - 14 and not signs.is_empty():
				var text: String = signs.pop_at(rng.randi_range(0, signs.size() - 1))
				var tall := text in ["HOTEL", "SALOON"]
				var dims := Vector2i(maxi(text.length() + (4 if tall else rng.randi_range(1, 3)), 6), rng.randi_range(6, 7))
				var r := Rect2i(Vector2i(x, street - 4 - dims.y if side == DOWN else street + 4), dims)
				used.append(r.grow(1))
				house(r, side, {"role": roles.get(text, "house"), "tone": rng.randi_range(0, 5), "sign": text,
						"porch": rng.randf() < 0.7, "floors": 2 if tall else 1})
				x += dims.x + rng.randi_range(4, 7)
		for i in rng.randi_range(7, 10):
			drop(Vector2i(rng.randi_range(3, size.x - 4), street + pick([-3, 2])), pick(["Z", "V", "B", "O", "B"]))
		drop(Vector2i(size.x / 2 + rng.randi_range(-8, 8), street), "n")
		for i in 2:
			post(Vector2i(rng.randi_range(14, size.x - 15), street + pick([-1, 1])))

	func _ranch() -> void:
		var middle := size / 2 + Vector2i(rng.randi_range(-6, 6), rng.randi_range(-5, 5))
		var barn := fit(Vector2i(rng.randi_range(8, 10), rng.randi_range(8, 9)), middle, 6)
		house(barn, pick([UP, DOWN]), {"role": "barn", "tone": 0, "sign": "RANCH"})
		for i in 2:
			var r := fit(Vector2i(rng.randi_range(6, 9), rng.randi_range(6, 7)), middle, 15)
			if r.size.x:
				house(r, pick([UP, DOWN, LEFT, RIGHT]), {"role": "house", "tone": pick([1, 4, 5]), "porch": true, "floors": pick([1, 1, 2])})
		for i in rng.randi_range(2, 3):
			var pen := fit(Vector2i(rng.randi_range(8, 12), rng.randi_range(6, 9)), middle, 18)
			if pen.size.x:
				ring(pen, "f", 0.06)
				map["pens"].append(pen)
				for j in rng.randi_range(3, 6):
					drop(pen.position + Vector2i(rng.randi_range(2, pen.size.x - 3), rng.randi_range(2, pen.size.y - 3)), pick(["O", "O", "Z"]))
				post(pen.position + pen.size / 2)
		var well := fit(Vector2i(3, 3), middle, 12)
		if well.size.x:
			drop(well.position + Vector2i.ONE, "n")
		if rng.randf() < 0.5:
			tower(middle, 16)
		for i in 8:
			drop(Vector2i(rng.randi_range(4, size.x - 5), rng.randi_range(4, size.y - 5)), "O")

	func _mine() -> void:
		# Kallioharjanne kentän poikki, siinä on kaksi tai kolme solaa.
		var x := size.x / 2 + rng.randi_range(-6, 6)
		var gaps: Array[int] = [rng.randi_range(6, 14), rng.randi_range(22, 30), rng.randi_range(38, 46)]
		for y in range(0, size.y):
			x = clampi(x + rng.randi_range(-1, 1), 14, size.x - 15)
			if gaps.any(func(g: int) -> bool: return absi(y - g) <= 2):
				continue
			for i in rng.randi_range(2, 4):
				put(Vector2i(x + i, y), "X")
			used.append(Rect2i(x - 1, y, 6, 1))
		var track := gaps[1]
		for tx in range(3, size.x - 3):
			map["rails"][Vector2i(tx, track)] = "rail_x"
		used.append(Rect2i(0, track, size.x, 1))
		for i in rng.randi_range(3, 5):
			drop(Vector2i(rng.randi_range(6, size.x - 7), track), "M")
		for near: Vector2i in [Vector2i(x - 14, track - 9), Vector2i(x + 14, track + 9), Vector2i(x - 13, track + 12), Vector2i(x + 14, track - 10)]:
			var r := fit(Vector2i(rng.randi_range(5, 8), rng.randi_range(5, 7)), near, 6)
			if r.size.x:
				house(r, _toward(r, Vector2i(x, track)), {"role": pick(["mine", "mine", "camp"]), "tone": pick([2, 3]), "porch": rng.randf() < 0.3})
			for i in 2:
				var pile := fit(Vector2i(2, 2), near, 8)
				if pile.size.x:
					drop(pile.position, pick(["p", "D", "B"]))
					drop(pile.position + Vector2i(1, 0), pick(["p", "p", "B"]))
		tower(Vector2i(x + pick([-9, 9]), track), 8)
		post(Vector2i(x + pick([-7, 8]), track + 1))

	## Talon ovi kohti annettua pistettä.
	func _toward(r: Rect2i, goal: Vector2i) -> Vector2i:
		var d := goal - (r.position + r.size / 2)
		return Vector2i(1 if d.x >= 0 else -1, 0) if absi(d.x) > absi(d.y) else Vector2i(0, 1 if d.y >= 0 else -1)

	# --- Yksittäiset kohteet ---

	func _spot(what: String) -> void:
		var dims: Vector2i = {
			"graves": Vector2i(7, 6), "wreck": Vector2i(5, 4), "outcrop": Vector2i(6, 6), "log_camp": Vector2i(7, 5),
			"fort": Vector2i(7, 6), "orchard": Vector2i(9, 7), "old_cabin": Vector2i(6, 6), "powder": Vector2i(5, 4),
			"corral": Vector2i(8, 7), "small_camp": Vector2i(8, 7),
		}[what]
		var r := fit(dims)
		if r.size.x == 0:
			return
		var p := r.position
		var middle := p + dims / 2
		match what:
			"graves":
				for x in range(0, 7, 2):
					for y in range(1, 6, 2):
						if rng.randf() < 0.8:
							drop(p + Vector2i(x, y), "t")
				drop(p + Vector2i(3, 0), "U")
			"wreck":
				drop(middle, "V")
				for i in 3:
					drop(p + Vector2i(rng.randi_range(0, 4), pick([0, 3])), pick(["B", "B", "D"]))
			"outcrop":
				for x in range(1, 5):
					for y in range(1, 5):
						if Vector2(x - 2.5, y - 2.5).length() < 1.3 + rng.randf() * 1.3:
							drop(p + Vector2i(x, y), "X")
				for i in 3:
					drop(p + Vector2i(pick([0, 5]), rng.randi_range(0, 5)), "R")
			"log_camp":
				for i in 5:
					drop(p + Vector2i(rng.randi_range(0, 6), pick([0, 2, 4])), pick(["p", "p", "L"]))
				post(middle + Vector2i(0, 1))
			"fort":
				ring(r, "w", 0.12)
				drop(middle, "B")
				post(middle + LEFT)
			"orchard":
				for x in range(0, 9, 3):
					for y in range(0, 7, 3):
						if rng.randf() < 0.85:
							drop(p + Vector2i(x, y), "J" if map["biome"] == "vuoristo" else "T")
			"old_cabin":
				house(r, pick([UP, DOWN, LEFT, RIGHT]), {"role": "house", "tone": rng.randi_range(1, 5)})
			"powder":
				for i in 3:
					drop(p + Vector2i(1 + i, 1 + i % 2), "D")
				drop(p + Vector2i(0, 3), "w")
				drop(p + Vector2i(1, 3), "w")
				post(p + Vector2i(4, 3))
			"corral":
				ring(r, "f", 0.08)
				map["pens"].append(r)
				drop(middle, "O")
				drop(middle + RIGHT, "Z")
			"small_camp":
				fire(middle)
				for c: Vector2i in [p, p + Vector2i(6, 0)]:
					for i in 4:
						drop(c + Vector2i(i % 2, i / 2), "A")

	## Kivet, puut ja pensaat. Naapuriruudut jätetään vapaiksi, joten väylät eivät tukkeudu.
	func scatter(wanted: int) -> void:
		var kinds: String = biome["scatter"] + "B"
		for i in wanted * 8:
			if wanted == 0:
				return
			var c := Vector2i(rng.randi_range(0, size.x - 1), rng.randi_range(0, size.y - 1))
			if map["roads"].has(c) or map["rails"].has(c):
				continue
			var room := true
			for dx in range(-1, 2):
				for dy in range(-1, 2):
					var near := c + Vector2i(dx, dy)
					room = room and get_at(near) == "." and not near in map["fires"]
			if room and not posts.has(Vector3i(c.x, c.y, 0)):
				put(c, kinds[rng.randi_range(0, kinds.length() - 1)])
				wanted -= 1

	# --- Pomojen kentät ---

	## Aavekaupungin pääkatu: pomo keskellä katua, jengi ikkunoissa.
	func _black_street() -> void:
		_ghost_town()
		var street := posts[-1].y
		boss_at = Vector3i(size.x / 2, street, 0)
		for y in size.y:
			for x in size.x:
				if get_at(Vector2i(x, y)) != "I":
					continue
				for d: Vector2i in [UP, DOWN]:
					if get_at(Vector2i(x, y) + d) == "," and get_at(Vector2i(x, y) - d) != ",":
						posts.append(Vector3i(x + d.x, y + d.y, 0))

	## Juna: takasilta, vaunut ja viimeisenä veturin takana kassakaapin vaunu. Muualla ei ole lattiaa, joten sinne putoaa.
	func _train() -> void:
		var mid := size.y / 2
		var cars := (size.x - 5) / 13
		var deck := {}
		var gaps: Array = []
		var flat := rng.randi_range(1, cars - 2)   # avovaunu ilman kattoa
		for x in [2, 3]:
			for y in range(mid - 1, mid + 2):
				deck[Vector2i(x, y)] = true
				put(Vector2i(x, y), ",")
		put(Vector2i(3, mid + 1), "H")
		for i in cars:
			var r := Rect2i(4 + i * 13, mid - 3, 12, 7)
			var last := r.end - Vector2i.ONE
			var tone := rng.randi_range(0, 4)
			for x in range(r.position.x, r.end.x):
				for y in range(r.position.y, r.end.y):
					var c := Vector2i(x, y)
					deck[c] = true
					map["tones"][c] = tone
					put(c, "W" if i != flat and (x in [r.position.x, last.x] or y in [r.position.y, last.y]) else ",")
					if i != flat:
						put(c, "=", 1)
			put(Vector2i(r.position.x, mid), ",")
			if i < cars - 1:
				put(Vector2i(last.x, mid), ",")
			var things := ["B", "B", "p", "O"]
			if i == flat:
				things = ["B", "B", "w", "p", "D"]
			elif i == cars - 1:
				things = ["B", "s"]
				put(Vector2i(last.x - 2, mid), "S")
				map["safe"] = Vector3i(last.x - 2, mid, 0)
				posts.push_front(Vector3i(last.x - 3, mid, 0))
			elif rng.randf() < 0.5:   # matkustajavaunu: ikkunat ja penkit
				things = ["b"]
				for x in range(r.position.x + 2, last.x, 2):
					put(Vector2i(x, r.position.y), "I")
					put(Vector2i(x, last.y), "I")
			else:                     # tavaravaunu: liukuovet auki molemmilla sivuilla
				for x in [r.position.x + 5, r.position.x + 6]:
					put(Vector2i(x, r.position.y), ",")
					put(Vector2i(x, last.y), ",")
			for k in 4 if i == cars - 1 else 7:
				var c := Vector2i(rng.randi_range(r.position.x + 1, last.x - 1), mid + pick([-2, -1, 1, 2]))
				if get_at(c) == "," and not Vector3i(c.x, c.y, 0) in posts and [Vector2i(1, 1), Vector2i(1, -1), Vector2i(-1, 1), Vector2i(-1, -1)].all(func(d: Vector2i) -> bool: return get_at(c + d) != "S" and get_at(c + d) in [",", "W", "I"]):
					put(c, pick(things))
			map["lights"].append([Vector3(r.position.x + 6.0, 1.7, mid + 0.5), 5.0])
			if i > 0:
				for k in 6:
					var c := Vector2i(rng.randi_range(r.position.x + 1, last.x - 1), mid + rng.randi_range(-2, 2))
					if get_at(c) == ",":
						post(c)
				if i != flat:
					for k in 2:
						post(Vector2i(rng.randi_range(r.position.x + 1, last.x - 1), mid + rng.randi_range(-2, 2)), 1)
			if i < cars - 1:
				var gap := r.end.x
				gaps.append(gap)
				for y in range(mid - 1, mid + 2):
					deck[Vector2i(gap, y)] = true
				put(Vector2i(gap, mid - 1), "j")
				put(Vector2i(gap, mid), ",")
				put(Vector2i(gap, mid + 1), "H")
				if i != flat and i + 1 != flat:
					put(Vector2i(gap, mid), "=", 1)
					map["tones"][Vector2i(gap, mid)] = 2
		map["deck"] = deck
		map["train"] = {"gaps": gaps, "mid": mid, "end": size.x - 1, "start": Vector3i(2, mid - 1, 0)}

	## Kaksi kerrosta korkea kallio, jonka päällä voi kulkea.
	func _mesa(r: Rect2i, ladder: bool) -> void:
		used.append(r.grow(1))
		var last := r.end - Vector2i.ONE
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				var c := Vector2i(x, y)
				put(c, "X")
				if x in [r.position.x, last.x] or y in [r.position.y, last.y]:
					put(c, "X", 1)
				put(c, "=", 2)
				map["tones"][c] = 2
		if ladder:
			# Uloke puolivälissä: tikkaat maasta ulokkeelle ja siitä laelle.
			var ledge := Vector2i(r.position.x - 1, r.position.y + r.size.y / 2)
			put(ledge, "X")
			put(ledge, "H", 1)
			put(ledge + LEFT, "H")
			map["tones"][ledge] = 2

	## Kuusi kalliota ja kapeat sillat kuilujen yli.
	func _iron_mine() -> void:
		var dims := Vector2i(9, 8)
		var gap := 5
		var corner := Vector2i((size.x - dims.x * 3 - gap * 2) / 2, (size.y - dims.y * 2 - gap) / 2)
		var tops: Array[Rect2i] = []
		for row in 2:
			for column in 3:
				tops.append(Rect2i(corner + Vector2i(column * (dims.x + gap), row * (dims.y + gap)), dims))
		for i in 6:
			_mesa(tops[i], i != 1)
			var middle := tops[i].position + dims / 2
			high.append(Vector3i(middle.x, middle.y, 2))
			for j in rng.randi_range(2, 4):
				var c := tops[i].position + Vector2i(rng.randi_range(1, dims.x - 2), rng.randi_range(1, dims.y - 2))
				if c != middle:
					put(c, pick(["B", "B", "M", "D", "p"]), 2)
		for i in 6:
			var middle := tops[i].position + dims / 2
			if i % 3 < 2:
				for x in gap:
					put(Vector2i(tops[i].end.x + x, middle.y), "=", 2)
			if i < 3:
				for y in gap:
					put(Vector2i(middle.x, tops[i].end.y + y), "=", 2)
		var top := tops[1].position + dims / 2
		boss_at = Vector3i(top.x, top.y, 2)
		for i in 12:
			var c := Vector2i(rng.randi_range(5, size.x - 6), pick([corner.y - 5, corner.y + 10, size.y - corner.y + 4]))
			if get_at(c) == ".":
				post(c)
		for i in 10:
			drop(Vector2i(rng.randi_range(4, size.x - 5), rng.randi_range(4, size.y - 5)), pick(["M", "p", "B"]))

	## Kuusi tasannetta jättipuiden latvoissa, riippusillat välissä. Kahteen pääsee tikkailla.
	func _treetops() -> void:
		var step := 8
		var corner := Vector2i(size.x / 2 - step, size.y / 2 - step / 2) + Vector2i(rng.randi_range(-5, 5), rng.randi_range(-5, 5))
		var trees: Array[Vector2i] = []
		for at: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(2, 0), Vector2i(2, 1), Vector2i(1, 1), Vector2i(0, 1)]:
			trees.append(corner + at * step)
		var climb := [rng.randi_range(0, 2), rng.randi_range(3, 5)]
		for i in 6:
			var m := trees[i]
			used.append(Rect2i(m - Vector2i(3, 2), Vector2i(6, 5)))
			for level in 3:
				put(m, "N", level)
			for x in range(-1, 2):
				for y in range(-1, 2):
					map["tones"][m + Vector2i(x, y)] = 2
					if Vector2i(x, y) != Vector2i(-1, 1):   # aukko tikkaille
						put(m + Vector2i(x, y), "=", 3)
			var ladder := i in climb
			put(m + LEFT, "H" if ladder else "=", 1)
			put(m + LEFT + DOWN, "H" if ladder else "=", 2)
			if ladder:
				put(m + LEFT * 2, "H")
			if rng.randf() < 0.6:
				put(m + RIGHT + UP, "B", 3)
			high.append(Vector3i(m.x, m.y, 3))
			post(m + Vector2i(rng.randi_range(-1, 3), 3))
			if i < 5:
				var d := (trees[i + 1] - m) / step
				for s in range(2, step - 1):
					put(m + d * s, "-", 3)
		boss_at = Vector3i(trees[1].x, trees[1].y, 3)
		for i in 6:
			var r := fit(Vector2i(4, 4), corner + Vector2i(step, step / 2), 20)
			if r.size.x:
				post(r.position + Vector2i(1, 1))
				drop(r.position + Vector2i(3, 2), pick(["B", "L", "p"]))
		for i in 26:
			drop(Vector2i(rng.randi_range(2, size.x - 3), rng.randi_range(2, size.y - 3)), "J")

	## Mutkitteleva rotko, jossa savu rajoittaa näkyvyyttä.
	func _smoke_gorge() -> void:
		map["sight"] = 6
		var y := float(size.y / 2 + rng.randi_range(-8, 8))
		var drift := 0.0
		for x in size.x:
			drift = clampf(drift + rng.randf_range(-0.35, 0.35), -0.8, 0.8)
			y = clampf(y + drift, 13.0, size.y - 14.0)
			var middle := roundi(y)
			for side: int in [-1, 1]:
				for i in 3:
					put(Vector2i(x, middle + side * (8 + i)), "X")
			for row in size.y:
				if absi(row - middle) > 10:
					reserved[Vector2i(x, row)] = true
			if x % 6 == 3 and x > 5 and x < size.x - 6:
				post(Vector2i(x, middle + rng.randi_range(-5, 5)))
			if x % 5 == 1:
				drop(Vector2i(x, middle + rng.randi_range(-6, 6)), pick(["R", "R", "B", "U", "w"]))
			if x % 17 == 8:
				var c := Vector2i(x, middle + rng.randi_range(-3, 3))
				if get_at(c) == ".":
					fire(c)
		boss_at = posts[posts.size() / 2]
		for i in 5:
			tent(Vector2i(posts[i].x, posts[i].y), 5)

	## Muurit, joiden päällä kuljetaan, kassaholvi ja ruutivarasto.
	func _silver_fort() -> void:
		var r := Rect2i(size.x / 2 - 16, size.y / 2 - 13, 32, 26)
		used.append(Rect2i(0, 0, 1, 1))
		var last := r.end - Vector2i.ONE
		var middle := r.position + r.size / 2
		for x in range(r.position.x, r.end.x):
			for y in range(r.position.y, r.end.y):
				if not (x in [r.position.x, last.x] or y in [r.position.y, last.y]):
					continue
				var c := Vector2i(x, y)
				map["tones"][c] = 4
				var gate := absi(x - middle.x) <= 1 if y in [r.position.y, last.y] else absi(y - middle.y) <= 1
				put(c, "," if gate else ("I" if (x + y) % 5 == 0 and not (x in [r.position.x, last.x] and y in [r.position.y, last.y]) else "W"))
				put(c, "=", 1)
		for corner: Vector2i in [r.position, Vector2i(last.x, r.position.y), last, Vector2i(r.position.x, last.y)]:
			post(corner, 1)
		for c: Vector2i in [r.position + Vector2i(5, 1), last - Vector2i(5, 1)]:
			put(c, "H")
			used.append(Rect2i(c, Vector2i.ONE))
		var inside := r.grow(-2)
		var keep := Rect2i(middle - Vector2i(5, 4), Vector2i(10, 8))
		used.append(keep)
		house(keep, DOWN, {"role": "bank", "tone": 4, "floors": 2, "porch": true})
		put(keep.position + Vector2i(2, 2), "S")
		boss_at = Vector3i(keep.position.x + 5, keep.position.y + 4, 0)
		var store := Rect2i(inside.position + Vector2i(1, 2), Vector2i(6, 5))
		used.append(store)
		house(store, DOWN, {"role": "camp", "tone": 2, "crates": false})
		for i in 3:
			put(store.position + Vector2i(1 + i, 1), "D")
		var barracks := Rect2i(inside.end - Vector2i(8, 7), Vector2i(7, 6))
		used.append(barracks)
		house(barracks, LEFT, {"role": "house", "tone": 3})
		for i in 6:
			var c := inside.position + Vector2i(rng.randi_range(1, inside.size.x - 2), rng.randi_range(1, inside.size.y - 2))
			if used.all(func(o: Rect2i) -> bool: return not o.grow(1).has_point(c)):
				put(c, pick(["w", "B", "V", "Z"]))
		for i in 4:
			post(Vector2i(middle.x + (-1 if i % 2 else 1) * rng.randi_range(8, 11), middle.y + (-1 if i / 2 else 1) * rng.randi_range(6, 9)))
		for at: Vector2i in [Vector2i(middle.x, r.position.y - 5), Vector2i(middle.x, r.end.y + 4), Vector2i(r.position.x - 5, middle.y), Vector2i(r.end.x + 4, middle.y)]:
			post(at)
			drop(at + Vector2i(1, 1), "w")
			drop(at + Vector2i(2, 1), "w")

	# --- Tehtävät ---

	func _put_target(objective: String) -> void:
		match objective:
			"loot", "bank": _put_safe()
			"info", "burn":
				var r: Rect2i = rooms[rng.randi_range(0, rooms.size() - 1)]
				var middle := r.position + r.size / 2
				put(middle, ",")
				_mark(Vector3i(middle.x, middle.y, 0))
			"demolition": _put_bridge()
			"horse", "treasure", "wagon", "rescue", "hanging":
				var c := _ground_post()
				if c.x >= 0:
					_mark(c)
			"supplies":
				map["supplies"] = []
				for i in 3:
					var c := _ground_post()
					if c.x >= 0:
						put(Vector2i(c.x, c.y), "B")
						reserved[Vector2i(c.x, c.y)] = true
						map["supplies"].append(c)

	## Vihollisten paikoista yksi maan tasalta tehtävän käyttöön.
	func _ground_post() -> Vector3i:
		var open := posts.filter(func(c: Vector3i) -> bool: return c.z == 0 and _can_stand(c) and get_at(Vector2i(c.x, c.y)) == "." and map["fires"].all(func(f: Vector2i) -> bool: return (f - Vector2i(c.x, c.y)).length() > 2.5))
		for i in 300 if open.is_empty() else 0:
			var c := Vector3i(rng.randi_range(12, size.x - 13), rng.randi_range(12, size.y - 13), 0)
			var at := Vector2i(c.x, c.y)
			if [Vector2i.ZERO, LEFT, RIGHT, UP, DOWN].all(func(d: Vector2i) -> bool: return get_at(at + d) == ".") and _can_stand(c) \
					and map["fires"].all(func(f: Vector2i) -> bool: return (f - at).length() > 2.5):
				open.append(c)
				break
		if open.is_empty():
			return Vector3i(-1, -1, 0)
		var c: Vector3i = open[rng.randi_range(0, open.size() - 1)]
		posts.erase(c)
		used.append(Rect2i(c.x, c.y, 1, 1))   # myöhemmät rakennukset väistävät kohdetta
		return c

	## Kohteen ruutu pidetään vapaana, ja sen vieressä on vartija.
	func _mark(c: Vector3i) -> void:
		map["target"] = c
		posts.erase(c)
		reserved[Vector2i(c.x, c.y)] = true
		map["roads"][Vector2i(c.x, c.y)] = true
		for d: Vector2i in [LEFT, RIGHT, UP, DOWN]:
			if _can_stand(Vector3i(c.x + d.x, c.y + d.y, 0)):
				posts.push_front(Vector3i(c.x + d.x, c.y + d.y, 0))
				break

	func _put_safe() -> void:
		var r: Rect2i = rooms[rng.randi_range(0, rooms.size() - 1)]
		var middle := r.position + r.size / 2
		put(middle, "S")
		map["safe"] = Vector3i(middle.x, middle.y, 0)
		posts.erase(Vector3i(middle.x, middle.y, 0))
		# Huoneessa on aina vartija kaapin vieressä.
		for d: Vector2i in [LEFT, RIGHT, UP, DOWN]:
			if get_at(middle + d) == ",":
				posts.push_front(Vector3i(middle.x + d.x, middle.y + d.y, 0))
				break

	## Sijoittaa vaikeuden mukaiset viholliset. Palauttaa false, jos paikat eivät riitä.
	func place_enemies(difficulty: int, objective: String, elite := false, named := false) -> bool:
		var level: Dictionary = Rules.section("difficulty")[str(clampi(difficulty, 1, 5))]
		var ids: Array = [map.get("boss_unit", "boss")] if objective == "boss" else (["nemesis"] if objective in ["nemesis", "hunt"] else [])
		var dice := RandomNumberGenerator.new()   # omat nopat, jotta vanhat siemenluvut antavat samat kentät
		dice.seed = hash([rng.seed, "puoskari ja jengi"])
		var gang: String = map.get("gang", "")
		var wanted := rng.randi_range(int(level["enemies"][0]), int(level["enemies"][1]))
		map["drawn"] = wanted
		if elite:
			wanted = Rules.elite_count(wanted)
		for i in mini(rng.randi_range(0, int(level["snipers"])), wanted - ids.size()):
			ids.append("sniper")
		while ids.size() < wanted:
			ids.append("shotgun_bandit" if rng.randf() < float(level["shotguns"]) else "bandit")
		# Dynamiittirosvo ja norsunmetsästäjä korvaavat tavallisen vihollisen.
		var roll := rng.randf() * (0.5 if gang == "hopea" else 1.0)   # Hopeahampaalla on enemmän dynamiittimiehiä, rajat ovat samat
		var throwers := 2 if roll < float(level["dynamite"][1]) else int(roll < float(level["dynamite"][0]) + float(level["dynamite"][1]))
		if map.get("boss_unit", "") == "boss_hopea":
			throwers = 2
		var special: Array = ["dynamiter", "dynamiter"].slice(0, throwers) + (["hunter"] if rng.randf() < float(level["elephant"]) else [])
		var cures := dice.randf()
		for i in 2 if cures < float(level["medic"][1]) else int(cures < float(level["medic"][0]) + float(level["medic"][1])):
			special.push_front("medic")
		for i in ids.size():
			if ids[-1 - i] in ["bandit", "shotgun_bandit"] and not special.is_empty() and ids.size() > 1:
				ids[-1 - i] = special.pop_back()
		if gang != "":
			var plain := range(ids.size()).filter(func(i: int) -> bool: return ids[i] in ["bandit", "shotgun_bandit"])
			for i in mini(plain.size(), roundi(ids.size() / 2.0)):
				ids[plain.pop_at(dice.randi_range(0, plain.size() - 1))] = "gang_" + gang
		# Nimetty korvaa tavallisen vihollisen. Yksinäinen etsintäkuulutettu ei voi olla nimetty: hän voisi karata.
		if named and (ids.size() > 1 or Rules.section("objectives")[objective]["group"] != "capture"):
			var plain := range(ids.size()).filter(func(i: int) -> bool: return ids[i] in ["bandit", "shotgun_bandit"] or ids[i].begins_with("gang_"))
			ids[plain[dice.randi_range(0, plain.size() - 1)] if not plain.is_empty() else ids.size() - 1] = "named"
		var guard := posts.slice(0, 1) if map.has("safe") or map.has("target") else []
		var free: Array = posts.slice(guard.size())
		_shuffle(free)
		free = guard + free
		_shuffle(high)
		# 2-3 hengen ryhmät. Pomo ja tarkka-ampujat ovat listan alussa, joten he johtavat ryhmiä.
		var others: Array[Vector3i] = []
		var count := ceili(ids.size() / 3.0) if rng.randf() < 0.5 or crowded else maxi(1, ids.size() / 2)
		var spread := 2 if crowded else 3
		for g in count:
			var id: String = ids[g]
			var pool: Array = high if (id in ["sniper", "gang_tex"] or rng.randf() < 0.25) and not high.is_empty() else free
			var leader := boss_at if g == 0 and id.begins_with("boss") else Vector3i(-1, -1, 0)
			while not pool.is_empty() and leader.x < 0:
				var c: Vector3i = pool.pop_front()
				if _can_stand(c) and _far_from(c, others):
					leader = c
			if crowded and not map.has("deck"):
				for i in 60:   # valmiit paikat loppuivat: mikä tahansa vapaa ruutu riittävän kaukana muista
					var c := Vector3i(rng.randi_range(2, size.x - 3), rng.randi_range(2, size.y - 3), 0)
					if leader.x < 0 and _can_stand(c) and _far_from(c, others):
						leader = c
			if leader.x < 0:
				return false
			var group: Array[Vector3i] = [leader]
			layers[leader.z][leader.y][leader.x] = ENEMIES.find_key(id)
			for m in range(count + g, ids.size(), count):
				var near: Array = []
				for x in range(-spread, spread + 1):
					for y in range(-spread, spread + 1):
						for z: int in [0, leader.z] if leader.z > 0 and map.has("boss_unit") else [0]:
							var c := Vector3i(leader.x + x, leader.y + y, z)
							if Vector2(x, y).length() >= 1.5 and _can_stand(c) and _far_from(c, others):
								near.append(c)
				if near.is_empty():
					return false
				var spot: Vector3i = near[rng.randi_range(0, near.size() - 1)]
				layers[spot.z][spot.y][spot.x] = ENEMIES.find_key(ids[m])
				group.append(spot)
			others.append_array(group)
		return true

	## Lankkusilta neljän merkityn tuen varassa. Yksi TNT yltää pään kumpaankin tukeen.
	func _put_bridge() -> void:
		map["supplies"] = []
		var r := fit(Vector2i(9, 5))
		if r.size.x == 0:
			return
		var p := r.position + Vector2i.ONE
		for x in 7:
			for y in 3:
				var c := p + Vector2i(x, y)
				put(c, "=", 1)
				map["tones"][c] = 2
				if x in [0, 6] and y != 1:
					put(c, "K")
					map["supplies"].append(Vector3i(c.x, c.y, 0))
		put(p + Vector2i(2, 1), "B", 1)
		put(p + Vector2i(4, 1), "D", 1)
		post(p + Vector2i(3, 1))
		post(p + Vector2i(3, -2))

	## Vesitorni, karjalaumat ja Rautakaivoksen kiskot. Omat nopat, joten kentät pysyvät muuten ennallaan.
	func put_extras(kind: String) -> void:
		var dice := RandomNumberGenerator.new()
		dice.seed = hash([rng.seed, "ympäristö"])
		var open := func(c: Vector2i) -> bool: return get_at(c) == "." and get_at(c, 1) == "." and not reserved.has(c) and not map["roads"].has(c) and not map["rails"].has(c) \
				and not posts.has(Vector3i(c.x, c.y, 0)) and map["fires"].all(func(f: Vector2i) -> bool: return (f - c).length() > 2.5)
		if dice.randf() < {"ranch": 1.0, "ghost_town": 0.7, "bandit_camp": 0.5}.get(kind, 0.0):
			for i in 80:
				var c := Vector2i(dice.randi_range(9, size.x - 10), dice.randi_range(9, size.y - 10))
				if range(9).all(func(k: int) -> bool: return open.call(c + Vector2i(k % 3 - 1, k / 3 - 1))):
					put(c, "x")
					break
		for pen: Rect2i in map["pens"]:
			var middle := pen.position + pen.size / 2
			var cows: Array = []
			for d: Vector2i in [Vector2i(-1, -1), Vector2i(1, -1), Vector2i(0, 1), Vector2i(2, 1), Vector2i(-2, 1)]:
				if cows.size() < 3 and pen.grow(-1).has_point(middle + d) and open.call(middle + d):
					cows.append(Vector3i(middle.x + d.x, middle.y + d.y, 0))
			if cows.size() >= 2:
				for c: Vector3i in cows:
					reserved[Vector2i(c.x, c.y)] = true
				map["herds"].append({"pen": pen, "cows": cows})
		if kind == "iron_mine":
			var track := size.y / 2 - 1
			for x in range(4, size.x - 4):
				if get_at(Vector2i(x, track)) in [".", "M"]:
					map["rails"][Vector2i(x, track)] = "rail_x"
			for i in 4:
				var c := Vector2i(dice.randi_range(8, size.x - 9), track)
				if open.call(c + UP) and open.call(c + DOWN) and get_at(c) == ".":
					put(c, "M")

	## Hälytyskello ja sen naru leirin keskelle, avoimeen paikkaan.
	func put_bell() -> void:
		var middle: Vector2i = map["fires"][0]
		for r in range(2, 10):
			for x in range(-r, r + 1):
				for y in range(-r, r + 1):
					var c := middle + Vector2i(x, y)
					if maxi(absi(x), absi(y)) != r or not range(-1, 3).all(func(dx: int) -> bool: return [-1, 0, 1].all(func(dy: int) -> bool:
							var near := c + Vector2i(dx, dy)
							return get_at(near) == "." and not reserved.has(near) and not near in map["fires"])):
						continue
					put(c, "l")
					put(c + RIGHT, "r")
					map["bell"] = Vector3i(c.x, c.y, 0)
					map["rope"] = Vector3i(c.x + 1, c.y, 0)
					return

	func _can_stand(c: Vector3i) -> bool:
		if c.z == 0 and (reserved.has(Vector2i(c.x, c.y)) or (map.has("deck") and not map["deck"].has(Vector2i(c.x, c.y)))):
			return false   # junan vieressä ei ole lattiaa
		var here := get_at(Vector2i(c.x, c.y), c.z)
		return here == "," or here == "=" or (here == "." and c.z == 0 and c.x > 0 and c.y > 0 and c.x < size.x - 1 and c.y < size.y - 1
				and not Vector2i(c.x, c.y) in map["fires"])

	## Ryhmien väli on suurempi kuin hälytyksen leviäminen, joten yksi ryhmä ei herätä muita.
	func _far_from(c: Vector3i, others: Array[Vector3i]) -> bool:
		return others.all(func(o: Vector3i) -> bool: return Combat.distance(c, o) > int(Rules.section("campaign")["group_gap"]))

	func _shuffle(list: Array) -> void:
		for i in range(list.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var other: Variant = list[i]
			list[i] = list[j]
			list[j] = other
