extends RefCounted
## Maailmankartta (kohta 188): maastot, tiet, joet ja liikkuvat ryhmät. Ei grafiikkaa, se on tiedostossa travel_map.gd.
## Maailma on aina sama. Pelaajan paikka, kello ja ryhmät ovat seikkailun tallennuksessa.

const Rules := preload("res://scripts/rules.gd")
const Dice := preload("res://scripts/dice.gd")
const Campaign := preload("res://scripts/campaign.gd")

const SIZE := Vector2i(84, 64)
const TOWN := Vector2i(42, 31)
const FARM := Vector2i(51, 27)
const BRIDGES: Array[int] = [30]                       # joen rivit, joilla on silta
const FORDS: Array[int] = [14, 47]                    # joen rivit, joilta voi kahlata
const RUINS := {"kaivos": Vector2i(20, 8), "asema": Vector2i(66, 18), "kappeli": Vector2i(8, 33), "karavaani": Vector2i(28, 54), "linnake": Vector2i(74, 36),
		"mylly": Vector2i(34, 14), "leiri": Vector2i(64, 56), "majatalo": Vector2i(18, 42)}
const ROADS: Array = [[TOWN, Vector2i(4, 24)], [TOWN, Vector2i(79, 30)], [TOWN, Vector2i(40, 60)], [TOWN, Vector2i(44, 4)], [Vector2i(20, 30), Vector2i(12, 56)], [Vector2i(66, 30), Vector2i(74, 54)], [Vector2i(66, 30), Vector2i(72, 8)], [Vector2i(22, 29), Vector2i(12, 8)]]

static var _land: Dictionary = {}          # ruutu -> maaston tunnus
static var _river: Dictionary = {}
static var _road: Dictionary = {}
static var _rail: Dictionary = {}
static var _cross: Dictionary = {}         # sillat ja kahlaamot: ruutu -> "bridge" tai "ford"
static var _star: AStarGrid2D
static var _hill: FastNoiseLite
static var _routes: Dictionary = {}        # ryhmän reitti: id -> ruudut


# --- Maailma ---

static func build() -> void:
	if _star != null:
		return
	var ground := _noise(7, 0.055)
	_hill = _noise(19, 0.07)
	var woods := _noise(31, 0.09)
	for x in SIZE.x:
		for y in SIZE.y:
			var c := Vector2i(x, y)
			var g := ground.get_noise_2d(x, y)
			var h := _hill.get_noise_2d(x, y)
			var id := "preeria"
			if h > 0.17:
				id = "vuoristo" if g > -0.08 else "punakallio"
			elif g < -0.1:
				id = "aavikko"
			elif woods.get_noise_2d(x, y) > 0.1:
				id = "metsa"
			_land[c] = id
	for x in range(-5, 6):   # kaupungin ja farmin ympärillä on avointa
		for y in range(-4, 5):
			for home: Vector2i in [TOWN, FARM]:
				if Vector2(x, y).length() < 5.2:
					_land[home + Vector2i(x, y)] = "preeria"
	for y in SIZE.y:
		var middle := 57.0 + sin(y * 0.16) * 4.0 + sin(y * 0.43) * 1.4
		var wide := 2 + int(y % 9 > 5)
		for i in wide:
			_river[Vector2i(roundi(middle) + i, y)] = true
		if y in BRIDGES:
			for i in wide:
				_cross[Vector2i(roundi(middle) + i, y)] = "bridge"
		if y in FORDS or y - 1 in FORDS:
			for i in wide:
				_cross[Vector2i(roundi(middle) + i, y)] = "ford"
	for x in range(0, 58):   # sivujoki lännestä
		var at := Vector2i(x, roundi(49.0 + sin(x * 0.2) * 2.5))
		for i in 2:
			if not _river.has(at + Vector2i(0, i)):
				_river[at + Vector2i(0, i)] = true
				if x in [30, 31]:
					_cross[at + Vector2i(0, i)] = "ford"
	_star = AStarGrid2D.new()
	_star.region = Rect2i(Vector2i.ZERO, SIZE)
	_star.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_star.default_compute_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_star.default_estimate_heuristic = AStarGrid2D.HEURISTIC_OCTILE
	_star.update()
	for c: Vector2i in _land:   # tienrakentaja kiertää vuoret ja ylittää joen suoraan
		_star.set_point_weight_scale(c, (0.4 if _cross.get(c, "") == "bridge" else 9.0) if _river.has(c) else {"vuoristo": 4.0, "punakallio": 3.0, "metsa": 2.0}.get(_land[c], 1.0))
	for way: Array in ROADS:
		var path := _star.get_id_path(way[0], way[1])
		for c: Vector2i in path:
			_road[c] = true
			_star.set_point_weight_scale(c, 0.4)
			if _river.has(c) and _cross.get(c, "") != "ford":
				_cross[c] = "bridge"
	for x in SIZE.x:
		var y := roundi(22.0 + sin(x * 0.07) * 3.0)
		_rail[Vector2i(x, y)] = true
	for c: Vector2i in _land:
		_star.set_point_solid(c, _river.has(c) and not _cross.has(c))
		_star.set_point_weight_scale(c, 1.0 / pace(c))


static func _noise(salt: int, frequency: float) -> FastNoiseLite:
	var out := FastNoiseLite.new()
	out.seed = salt
	out.frequency = frequency
	out.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	out.fractal_octaves = 2
	return out


static func height(x: float, y: float) -> float:
	build()
	return _hill.get_noise_2d(x, y)


static func biome(c: Vector2i) -> String:
	build()
	return _land.get(c.clamp(Vector2i.ZERO, SIZE - Vector2i.ONE), "preeria")


## Nopeus maastossa: tie 1, preeria ja aavikko 0,8, metsä 0,5, vuoret 0,4.
static func pace(c: Vector2i) -> float:
	var rules: Dictionary = Rules.section("world")["pace"]
	if _road.has(c):
		return float(rules["road"])
	if _river.has(c):
		return float(rules["ford"])
	return float(rules[_land[c]])


static func is_open(c: Vector2i) -> bool:
	build()
	return _star.region.has_point(c) and not _star.is_point_solid(c)


## Lyhin reitti ajassa. Alku ei ole mukana. Tyhjä = ei pääse.
static func route(from: Vector2i, to: Vector2i) -> Array[Vector2i]:
	build()
	var out: Array[Vector2i] = []
	if not is_open(from) or not is_open(to):
		return out
	out = _star.get_id_path(from, to)
	out.pop_front()
	return out


static func hours(from: Vector2i, path: Array[Vector2i]) -> float:
	var out := 0.0
	for c in path:
		out += step_hours(from, c)
		from = c
	return out


static func step_hours(from: Vector2i, to: Vector2i) -> float:
	return Vector2(to - from).length() * float(Rules.section("world")["hours"]) / pace(to)


## Lähin avoin ruutu, jonne pääsee kaupungista. want = maasto tai "".
static func nearest(at: Vector2i, want := "", fits := Callable()) -> Vector2i:
	build()
	var best := Vector2i(-1, -1)
	var best_way := INF
	for c: Vector2i in _land:
		if not is_open(c) or _river.has(c) or (want != "" and _land[c] != want) or (fits.is_valid() and not fits.call(c)):
			continue
		var way := Vector2(c - at).length()
		if way < best_way:
			best = c
			best_way = way
	return best


# --- Tehtävien paikat ---

static func cell_of(mission: Dictionary) -> Vector2i:
	return Vector2i(int(float(mission["x"]) * SIZE.x), int(float(mission["y"]) * SIZE.y)).clamp(Vector2i.ZERO, SIZE - Vector2i.ONE)


## Siirtää tehtävät oikeaan maastoon lähelle omaa paikkaansa, kauas kaupungista ja toisistaan. Koskee myös vanhoja tallennuksia.
static func settle(missions: Array) -> void:
	build()
	var used: Array = missions.filter(func(m: Dictionary) -> bool: return m.get("settled", false)).map(cell_of)
	for m: Dictionary in missions:
		if m.get("settled", false):
			continue
		var apart := func(c: Vector2i, gap: float) -> bool:
			return c.x > 4 and c.y > 3 and c.x < SIZE.x - 5 and c.y < SIZE.y - 4 and Vector2(c - TOWN).length() > 9.0 and Vector2(c - FARM).length() > 6.0 \
					and used.all(func(o: Vector2i) -> bool: return absi(o.x - c.x) >= 11 * gap or absi(o.y - c.y) >= 7 * gap)
		var spot := Vector2i(-1, -1)
		for gap: float in [1.0, 0.7, 0.4]:
			if spot.x < 0:
				spot = nearest(cell_of(m), m["biome"], apart.bind(gap))
		if spot.x < 0:
			spot = nearest(cell_of(m))
		m["x"] = (spot.x + 0.5) / SIZE.x
		m["y"] = (spot.y + 0.5) / SIZE.y
		m["settled"] = true
		used.append(spot)


# --- Pelaaja ---

static func here() -> Vector2i:
	var at: Array = Campaign.state.get("at", [TOWN.x, TOWN.y])
	return Vector2i(int(at[0]), int(at[1]))


static func is_away() -> bool:
	return Campaign.state.has("at")


static func clock() -> float:
	return float(Campaign.state.get("clock", float(Rules.section("world")["morning"])))


## Tunteja seikkailun alusta.
static func now() -> float:
	return Campaign.number("day") * 24.0 + clock()


static func is_dark() -> bool:
	return Campaign.is_night(clock())


static func sight() -> int:
	return int(Rules.section("world")["night_sight" if is_dark() else "sight"])


## Pelaajan voima pääkalloina: ryhmät vertaavat itseään tähän.
static func power() -> int:
	return clampi(1 + Campaign.number("level") / int(Rules.section("world")["levels_per_skull"]), 1, 5)


# --- Liikkuvat ryhmät ---

## Ryhmä: {"id", "kind": "bandits" | "traders" | "law" | "boss" | "gang", "x", "y", "goal", "skulls", "seed"}.
static func bands() -> Array:
	return Campaign.state.get_or_add("bands", [])


static func fill_bands() -> void:
	build()
	var luck := _dice()
	for kind: String in Rules.section("world")["bands"]:
		var most := int(Rules.section("world")["bands"][kind])
		if kind == "boss" and Campaign.hidden_bosses().is_empty():
			most = 0
		while bands().filter(func(b: Dictionary) -> bool: return b["kind"] == kind).size() < most:
			_spawn(luck, kind, _far_spot(luck))


static func _dice() -> RandomNumberGenerator:
	var out := RandomNumberGenerator.new()
	Dice.wake(out)
	return out


static func _spawn(luck: RandomNumberGenerator, kind: String, at: Vector2i) -> Dictionary:
	var skulls := 0
	match kind:
		"bandits": skulls = clampi(power() + luck.randi_range(-1, 1), 1, 5)
		"boss": skulls = clampi(power() + 1, int(Rules.section("nemesis")["hunt_skulls"]), 5)
		"gang": skulls = int(Rules.section("road")["skulls"])
	var band := {"id": luck.randi_range(1, 999999), "kind": kind, "x": float(at.x), "y": float(at.y), "goal": [], "skulls": skulls, "seed": luck.randi_range(1, 99999)}
	if kind == "boss":
		var pool := Campaign.hidden_bosses()
		band["boss"] = pool[luck.randi_range(0, pool.size() - 1)]["name"]
	bands().append(band)
	return band


static func _far_spot(luck: RandomNumberGenerator) -> Vector2i:
	for i in 200:
		var c := Vector2i(luck.randi_range(3, SIZE.x - 4), luck.randi_range(3, SIZE.y - 4))
		if is_open(c) and Vector2(c - TOWN).length() > 14.0 and Vector2(c - here()).length() > 13.0:
			return c
	return ROADS[0][1]


## Jengi, joka lähtee perään matkalla muualle (entinen väijytys tiellä).
static func send_gang(mission: Dictionary) -> void:
	var gang := Campaign.gang_due(mission)
	if gang == "":
		return
	var goal := route(here(), cell_of(mission))
	var spot := nearest(goal[mini(goal.size() - 1, 9)] if not goal.is_empty() else here(), "", func(c: Vector2i) -> bool: return Vector2(c - here()).length() > 6.0)
	_spawn(_dice(), "gang", spot)["gang"] = gang


## Joku yrittää siepata kuljetuksen matkalla, enintään kerran tehtävää kohti (kohta 194).
static func hunt_cargo() -> void:
	var luck := _dice()
	if luck.randf() >= float(Rules.section("missions")["cargo_hunt"]):
		return
	var spot := nearest(here(), "", func(c: Vector2i) -> bool: return Vector2(c - here()).length() > 8.0 and Vector2(c - TOWN).length() > float(Rules.section("world")["safe"]))
	_spawn(luck, "bandits", spot)["cargo"] = true
	Campaign.state["calm"] = maxf(float(Campaign.state.get("calm", 0.0)), now() + 1.0)


static func cell(band: Dictionary) -> Vector2i:
	return Vector2i(roundi(float(band["x"])), roundi(float(band["y"])))


static func gap(band: Dictionary, at: Vector2) -> float:
	return Vector2(float(band["x"]), float(band["y"])).distance_to(at)


## Näkeekö pelaaja ryhmän: läheltä, tai kun seriffin miehet ovat kertoneet niistä.
static func is_seen(band: Dictionary, at: Vector2) -> bool:
	return gap(band, at) <= sight()


## Rauhassa pelaajaa ei ajeta takaa: juuri taistelun jälkeen ja kaupungin lähellä.
static func _is_calm(at: Vector2) -> bool:
	return now() < float(Campaign.state.get("calm", 0.0)) or at.distance_to(Vector2(TOWN)) < float(Rules.section("world")["safe"])


## "chase", "flee" tai "" sen mukaan, mitä ryhmä aikoo.
static func mood(band: Dictionary, at: Vector2) -> String:
	if not band["kind"] in ["bandits", "boss", "gang"] or _is_calm(at):
		return ""
	var near := gap(band, at)
	var far := float(Rules.section("world")["give_up"]) if band.get("mood", "") == "chase" else float(sight()) * 0.8
	if band["kind"] == "gang" or (band.has("cargo") and not Campaign.state.get("cargo", []).is_empty()):
		return "chase"
	if near > far:
		return ""
	return "flee" if int(band["skulls"]) <= power() - 2 else "chase"


## Ryhmät liikkuvat ajan verran. at = pelaajan paikka. Palauttaa ryhmän, joka kohtasi pelaajan, tai {}.
static func move(time: float, at: Vector2) -> Dictionary:
	var rules := Rules.section("world")
	for band: Dictionary in bands():
		var plan := mood(band, at)
		var speed := float(rules["speed"][band["kind"]])
		if plan != band.get("mood", ""):
			band["mood"] = plan
			_routes.erase(int(band["id"]))
		_go(band, plan, at, time * speed)
		if gap(band, at) < 1.1 and not (now() < float(Campaign.state.get("calm", 0.0))) and now() >= float(band.get("met", 0.0)):
			return band
	return {}


static func _go(band: Dictionary, plan: String, at: Vector2, left: float) -> void:
	var id := int(band["id"])
	var from := cell(band)
	var target := Vector2i(at.round())
	var way: Array = _routes.get(id, [])
	if plan == "chase" and (way.is_empty() or Vector2(way[-1] - target).length() > 1.5):
		way = route(from, target)
	elif way.is_empty():
		way = route(from, _goal(band, plan, at))
	while left > 0.0 and not way.is_empty():
		var next: Vector2i = way[0]
		var here_now := Vector2(float(band["x"]), float(band["y"]))
		var far := here_now.distance_to(Vector2(next))
		var need := far * float(Rules.section("world")["hours"]) / pace(next)
		if need <= left:
			left -= need
			here_now = Vector2(next)
			way.pop_front()
		else:
			here_now = here_now.move_toward(Vector2(next), far * left / need)
			left = 0.0
		band["x"] = here_now.x
		band["y"] = here_now.y
	_routes[id] = way


static func _goal(band: Dictionary, plan: String, at: Vector2) -> Vector2i:
	var luck := _dice()
	if plan == "flee":
		var best := cell(band)
		for i in 12:
			var c := (cell(band) + Vector2i(Vector2.from_angle(i * TAU / 12.0) * 9.0)).clamp(Vector2i(2, 2), SIZE - Vector2i(3, 3))
			if is_open(c) and Vector2(c).distance_to(at) > Vector2(best).distance_to(at):
				best = c
		return best
	if band["kind"] in ["traders", "law"]:   # teiden päästä päähän
		var ends: Array = ROADS.map(func(r: Array) -> Vector2i: return r[1]) + [TOWN]
		return ends[luck.randi_range(0, ends.size() - 1)]
	return _far_spot(luck)


## Ryhmä häviää tai väistyy kohtaamisen jälkeen. Pelaaja saa hetken rauhaa.
static func part_from(band: Dictionary, beaten: bool) -> void:
	_routes.erase(int(band["id"]))
	Campaign.state["calm"] = now() + float(Rules.section("world")["calm"])
	if beaten or band.has("cargo"):
		bands().erase(band)
		return
	band["met"] = now() + 24.0
	band["mood"] = ""


static func find_band(id: int) -> Dictionary:
	for band: Dictionary in bands():
		if int(band["id"]) == id:
			return band
	return {}


# --- Hylätyt paikat ---

static func seen() -> Array:
	return Campaign.state.get_or_add("seen", [])


## Löytääkö pelaaja paikan nyt. Palauttaa löydetyn tunnuksen tai "".
static func discover(at: Vector2) -> String:
	for id: String in RUINS:
		if not id in seen() and Vector2(RUINS[id]).distance_to(at) <= sight() * 0.7:
			seen().append(id)
			return id
	return ""


## Taistelun tulos ryhmää vastaan.
static func settle_band(id: int, beaten: bool) -> void:
	var band := find_band(id)
	if not band.is_empty():
		part_from(band, beaten)
