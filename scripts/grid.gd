extends RefCounted
## Ruudukon logiikka ilman grafiikkaa: esteet, kerrokset, hahmojen paikat ja reitinhaku.
## Ruutu on Vector3i(x, y, kerros). Kerros 0 on maa, ylempänä voi seistä vain lattialla.

const Rules := preload("res://scripts/rules.gd")
const Prop := preload("res://scripts/prop.gd")
const DIRS: Array[Vector3i] = [
	Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0),
	Vector3i(1, 1, 0), Vector3i(1, -1, 0), Vector3i(-1, 1, 0), Vector3i(-1, -1, 0),
]
const BELOW := Vector3i(0, 0, -1)
const MAX_SPAN := 6   # näin pitkän välin lattia kantaa kahden tuen välissä

var size: Vector2i
var props: Dictionary = {}   # ruutu -> Prop
var floors: Dictionary = {}  # ruutu (kerros 1+) -> Prop, jonka päällä seistään
var doors: Dictionary = {}   # ruutu -> ovi (Prop). Suljettu ovi on myös esteissä, avoin ei (kohta 175)
var ladders: Dictionary = {} # alapää -> yläpää
var hung: Dictionary = {}    # alapää -> ruutu, jossa tikkaat riippuvat, jos ne eivät ole alapään kohdalla
var units: Dictionary = {}   # ruutu -> hahmo
var blocked: Dictionary = {} # ruutu -> nimi, esim. nuotio: ei voi seistä, ei anna suojaa
var smoke: Dictionary = {}   # savun peittämät ruudut: ei näe läpi
var crop: Dictionary = {}    # korkea vilja: näkölinja kulkee vain parin ruudun läpi
var slopes: Dictionary = {}  # tikkaat, jotka ovat kukkulan kiviportaat
var water: Dictionary = {}   # matala vesi: yksi ruutu vie koko toiminnon (kohta 182)
var pace := 1.0              # pelaajan liikkeen kerroin, sama kuin liikealueen laskussa
var hot: Dictionary = {}     # palavat ruudut tekoälyn vuorolla: niihin ei kävellä. Pelaajan vuorolla tyhjä
var sight: Dictionary = {}   # näkyvyyden ja vaaran välimuisti (enemy_ai.gd, threat)
var deck: Dictionary = {}    # junan lattia: Vector2i -> true. Tyhjä = maata on kaikkialla
var capped := false          # tunneli: katolla ei liikuta eikä sinne nousta, tikkaita pääsee alas
var _routes: Dictionary = {} # ruutu -> etäisyydet muualta


## Kutsu aina, kun esteet tai lattiat muuttuvat.
func changed() -> void:
	sight.clear()
	_routes.clear()


## Kulku muuttui, mutta näkyvyys ei.
func forget_routes() -> void:
	_routes.clear()


## Etäisyydet ruudusta c kaikkialle, muista hahmoista välittämättä. Pysyy muistissa.
func routes_to(c: Vector3i) -> Dictionary:
	if not _routes.has(c):
		if _routes.size() > 6:
			_routes.clear()
		_routes[c] = flood(c, INF, true)["cost"]
	return _routes[c]


func in_bounds(c: Vector3i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y


## Onko ruudussa jotain, minkä päällä seistä. Kerros -1 on radan varsi, jonne junasta pudotaan.
func standable(c: Vector3i) -> bool:
	if c.z < 0:
		return true
	return in_bounds(c) and (floors.has(c) or (c.z == 0 and (deck.is_empty() or deck.has(Vector2i(c.x, c.y)))))


func is_free(c: Vector3i) -> bool:
	return not props.has(c) and _passable(c, false)


## Suljettu ovi: reitti kulkee siitä läpi, mutta siihen ei voi pysähtyä avaamatta.
func is_shut(c: Vector3i) -> bool:
	return doors.has(c) and props.has(c)


## Veteen astumisen hinta: liikkujan koko toiminto.
func _wade(start: Vector3i) -> float:
	var unit: Object = units.get(start)
	if unit == null:
		return 3.0
	return maxf(1.0, unit.move_range * (pace if unit.side == 0 else 1.0)) - 0.001


## Halvimmat reitit ruudusta start. Palauttaa {cost: ruutu->hinta, from: ruutu->edellinen, jump: ruutu->kerrokset}.
## ignore_units: laske etäisyydet kuin muita hahmoja ei olisi.
## Tunnelin raja koskee vain oikeita liikkeitä, ei ignore_units-laskuja.
## high_jumps: ota mukaan yli yhden kerroksen hypyt, jotka satuttavat. Hyppy päättää liikkeen,
## ja sitä käytetään vain ruutuihin, joihin ei pääse turvallisesti.
func flood(start: Vector3i, budget: float, ignore_units := false, high_jumps := false) -> Dictionary:
	var rules := Rules.section("movement")
	var diagonal: float = rules["diagonal_cost"]
	var ladder: float = rules["ladder_cost"]
	var drop: float = rules["drop_cost"]
	var climbs := {}  # ruutu -> tikkaiden toinen pää
	for foot: Vector3i in ladders:
		climbs[foot] = ladders[foot]
		climbs[ladders[foot]] = foot
	var cost := {start: 0.0}
	var from := {}
	var low := capped and not ignore_units
	var wet := not water.is_empty()
	var wade := _wade(start) if wet else 0.0
	# Jono on lokeroitu hinnan mukaan puolen ruudun tarkkuudella, joten pienintä ei tarvitse etsiä.
	var buckets := {0: [start], "last": 0}
	var free := {}   # ruutu -> mahtuuko siihen; samaa kysytään monesta suunnasta
	var last := 0
	var at := 0
	while at <= last:
		var bucket: Array = buckets.get(at, [])
		for cur: Vector3i in bucket:
			var here: float = cost[cur]
			if ceili(here * 2.0) != at:
				continue  # ruutuun löytyi jo halvempi reitti
			if low and cur.z > 0:
				for foot: Vector3i in ladders:
					var top: Vector3i = ladders[foot]
					var away := Vector2(top.x - cur.x, top.y - cur.y).length()
					var c := here + away + ladder
					if top.z == cur.z and away < 1.5 and _passable(foot, false) and (top == cur or _passable(top, false)) and c <= budget and c < cost.get(foot, INF):
						cost[foot] = c
						if top != cur:
							from[top] = cur
						from[foot] = top
						var slot := ceili(c * 2.0)
						if not buckets.has(slot):
							buckets[slot] = []
						buckets[slot].append(foot)
						last = maxi(last, slot)
				continue
			var open: Array[bool] = []
			for i in 4:
				var next := cur + DIRS[i]
				var fits: Variant = free.get(next)
				if fits == null:
					fits = _passable(next, ignore_units)
					free[next] = fits
				open.append(fits)
				if fits:
					var step := wade if wet and water.has(next) else 1.0
					# Ensimmäinen vesiruutu onnistuu aina, vaikka liike olisi lyhentynyt.
					_reach(next, minf(step, maxf(budget, 1.0)) if cur == start else here + step, cur, budget, low, cost, from, buckets)
				elif cur.z > 0 and not floors.has(next) and _passable(next + BELOW, ignore_units):
					_reach(next + BELOW, here + drop, cur, budget, low, cost, from, buckets)  # hyppy reunalta alas
			for i in range(4, 8):
				var d := DIRS[i]
				# Kulman saa oikaista, mutta kahden vinottaisen esteen välistä ei mahdu.
				if open[0 if d.x > 0 else 1] or open[2 if d.y > 0 else 3]:
					var next := cur + d
					var c := here + diagonal
					if wet and water.has(next):
						c = minf(wade, maxf(budget, diagonal)) if cur == start else here + wade
					if c >= cost.get(next, INF):
						continue
					var fits: Variant = free.get(next)
					if fits == null:
						fits = _passable(next, ignore_units)
						free[next] = fits
					if fits:
						_reach(next, c, cur, budget, low, cost, from, buckets)
			if climbs.has(cur) and _passable(climbs[cur], ignore_units):
				_reach(climbs[cur], here + ladder, cur, budget, low, cost, from, buckets)
			last = maxi(last, buckets["last"])
		at += 1
	var jump := {}
	if high_jumps and not low:
		for cur: Vector3i in cost.keys():
			for i in 4:
				var to := cur + DIRS[i]
				if cur.z < 2 or jump.has(cur) or floors.has(to) or not in_bounds(to):
					continue
				while not standable(to):
					to += BELOW
				var levels := cur.z - to.z
				var c: float = cost[cur] + drop * levels
				if levels > 1 and c <= budget and _passable(to, ignore_units) \
						and (not cost.has(to) or (jump.has(to) and c < cost[to])):
					cost[to] = c
					from[to] = cur
					jump[to] = levels
	return {"cost": cost, "from": from, "jump": jump}


## Merkitsee ruudun, jos siihen löytyi entistä halvempi reitti.
func _reach(next: Vector3i, c: float, cur: Vector3i, budget: float, low: bool, cost: Dictionary, from: Dictionary, buckets: Dictionary) -> void:
	if c > budget or c >= cost.get(next, INF) or (low and next.z > 0):
		return
	cost[next] = c
	from[next] = cur
	var slot := ceili(c * 2.0)
	if not buckets.has(slot):
		buckets[slot] = []
	buckets[slot].append(next)
	if slot > buckets["last"]:
		buckets["last"] = slot


## Reitti ilman lähtöruutua.
static func path_to(flood_result: Dictionary, target: Vector3i) -> Array[Vector3i]:
	var path: Array[Vector3i] = []
	var cur := target
	while flood_result["from"].has(cur):
		path.push_front(cur)
		cur = flood_result["from"][cur]
	return path


## Lattiat, joita mikään ei enää kannata. Lattia kestää seinän tai tolpan päällä
## tai kahden kestävän kohdan välissä samalla suoralla.
func unsupported() -> Array[Vector3i]:
	var held := {}
	for f: Vector3i in floors:
		var under: Prop = props.get(f + BELOW)
		if (under != null and under.supports()) or on_branch(f):
			held[f] = true
	var changed := true
	while changed:
		changed = false
		for f: Vector3i in floors:
			if held.has(f):
				continue
			for d: Vector3i in [Vector3i(1, 0, 0), Vector3i(0, 1, 0)]:
				if _reaches(f, d, held) and _reaches(f, -d, held):
					held[f] = true
					changed = true
					break
	var out: Array[Vector3i] = []
	for f: Vector3i in floors:
		if not held.has(f):
			out.append(f)
	return out


## Jättipuun oksat kannattavat lattiaa rungon ympärillä.
func on_branch(f: Vector3i) -> bool:
	for d in DIRS:
		var trunk: Prop = props.get(f + BELOW + d)
		if trunk != null and trunk.kind == "N" and trunk.level == Prop.Level.FULL:
			return true
	return false


## Lähin vapaa ruutu samassa kerroksessa (c itse, jos se on vapaa). Jos lähellä ei ole tilaa, haetaan koko kentästä,
## ylempää vasta viimeisenä, joten varattua ruutua ei koskaan palauteta eikä kukaan putoa ylöspäin.
func nearest_free(c: Vector3i) -> Vector3i:
	var best := c
	var best_distance := INF
	for x in range(-4, 5):
		for y in range(-4, 5):
			var other := c + Vector3i(x, y, 0)
			var distance := Vector2(x, y).length()
			if distance < best_distance and is_free(other):
				best = other
				best_distance = distance
	if best_distance < INF:
		return best
	var spots: Array = floors.keys()
	for x in size.x:
		for y in size.y:
			spots.append(Vector3i(x, y, 0))
	for other: Vector3i in spots:
		var distance := Vector3(other.x - c.x, other.y - c.y, (other.z - c.z) * 2).length() + (1000.0 if other.z > c.z else 0.0)
		if distance < best_distance and is_free(other):
			best = other
			best_distance = distance
	return best


func _reaches(f: Vector3i, d: Vector3i, held: Dictionary) -> bool:
	for i in range(1, MAX_SPAN + 1):
		var c := f + d * i
		if held.has(c):
			return true
		if not floors.has(c):
			return false
	return false


func _passable(c: Vector3i, ignore_units: bool) -> bool:
	return c.z >= 0 and standable(c) and (not props.has(c) or doors.has(c)) and not blocked.has(c) and not hot.has(c) and (ignore_units or not units.has(c))
