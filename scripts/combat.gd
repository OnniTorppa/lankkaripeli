extends RefCounted
## Taistelun säännöt ilman grafiikkaa: näkyvyys, suoja, osumatodennäköisyys ja vauriot.

const Rules := preload("res://scripts/rules.gd")
const Grid := preload("res://scripts/grid.gd")
const Prop := preload("res://scripts/prop.gd")
const ORTHOGONAL: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0), Vector3i(0, -1, 0)]
## Viereiset ruudut kiertojärjestyksessä, kirveen kaarta varten.
const RING: Array[Vector3i] = [Vector3i(1, 0, 0), Vector3i(1, 1, 0), Vector3i(0, 1, 0), Vector3i(-1, 1, 0), Vector3i(-1, 0, 0), Vector3i(-1, -1, 0), Vector3i(0, -1, 0), Vector3i(1, -1, 0)]
const EYE := 1.3           # laukauksen korkeus seisomatasosta
const WALL_HEIGHT := 2.25


## Paikka ylhäältä katsottuna, ilman kerrosta.
static func plan(c: Vector3i) -> Vector2:
	return Vector2(c.x, c.y)


static func distance(a: Vector3i, b: Vector3i) -> int:
	return roundi(plan(a - b).length())


static func is_adjacent(a: Vector3i, b: Vector3i) -> bool:
	var d := (a - b).abs()
	return d.z == 0 and maxi(d.x, d.y) == 1


## Suoja, joka on kohteen vieressä hyökkääjän puolella. null = avoin.
static func cover_for(grid: Grid, target: Vector3i, from: Vector3i) -> Prop:
	var min_dot := cos(deg_to_rad(Rules.section("combat")["cover_angle_deg"])) - 0.001
	var direction := plan(from - target).normalized()
	var best: Prop = null
	var best_dot := 0.0
	for d in ORTHOGONAL:
		var dot := direction.dot(plan(d))
		var prop: Prop = grid.props.get(target + d)
		if prop == null or dot < min_dot:
			continue
		if best == null or prop.level > best.level or (prop.level == best.level and dot > best_dot):
			best = prop
			best_dot = dot
	return best


## Täyden suojan takaa voi kurkistaa sivulle, kuten XCOMissa.
static func can_see(grid: Grid, a: Vector3i, b: Vector3i) -> bool:
	var key := (a.x + a.y * 64 + a.z * 4096) * 65536 + b.x + b.y * 64 + b.z * 4096
	if not grid.sight.has(key):
		grid.sight[key] = _compute_sight(grid, a, b)
	return grid.sight[key]


static func _compute_sight(grid: Grid, a: Vector3i, b: Vector3i) -> bool:
	var targets: Array[Vector3i] = [b]
	if not grid.props.has(b):
		targets = _peek_cells(grid, b)
	for from in _peek_cells(grid, a):
		for to in targets:
			if _line_clear(grid, from, to, b):
				return true
	return false


# --- Lähitaistelu ---

## Osuma riippuu lyöjän nykyisestä HP:stä.
static func melee_bonus(hp: int) -> int:
	for step: Array in Rules.section("melee")["by_hp"]:
		if hp <= int(step[0]):
			return int(step[1])
	return int(Rules.section("melee")["above"])


## Viereiseen ruutuun yltää, ellei kulman kummallakin puolella ole estettä.
static func can_strike(grid: Grid, a: Vector3i, b: Vector3i) -> bool:
	if not is_adjacent(a, b):
		return false
	var d := b - a
	return d.x == 0 or d.y == 0 or not (grid.props.has(a + Vector3i(d.x, 0, 0)) and grid.props.has(a + Vector3i(0, d.y, 0)))


## Kirveen kaari: tähdätty ruutu ja sen kaksi naapuria lyöjän ympärillä.
static func sweep_cells(grid: Grid, from: Vector3i, aim: Vector3i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var i := RING.find(aim - from)
	for turn: int in [0, -1, 1]:
		var c := from + RING[posmod(i + turn, 8)]
		if i >= 0 and can_strike(grid, from, c):
			out.append(c)
	return out


# --- Etäisyydet, critti ja osuma ---

## Katolla aseen ihanteellinen etäisyys kasvaa kerrosta kohti.
## Silmävamma puolittaa sen, ja molempien silmien vamma vie sen nollaan.
static func optimal_range(id: String, from: Vector3i, stats := {}) -> int:
	var out := int(Rules.weapon(id).get("optimal_range", 1)) + from.z * int(Rules.section("combat")["height_range"]) + int(stats.get("range", 0))
	if stats.get("mode", "") == "fan":
		out = ceili(out / 2.0)
	return [out, out / 2, 0][clampi(stats.get("eyes", 0), 0, 2)]


## Haulikon kantama on sen ihanteellinen etäisyys, joten korkeus pidentää myös sitä.
static func shotgun_range(from: Vector3i, stats := {}) -> int:
	return int(Rules.weapon(stats.get("weapon", "shotgun"))["range"]) + from.z * int(Rules.section("combat")["height_range"]) + int(stats.get("range", 0))


## Critti on mahdollinen vain 1,5 x optimietäisyyden sisällä. Se heitetään vain osumista.
static func crit_chance(id: String, from: Vector3i, target: Vector3i, both := false, stats := {}) -> float:
	var weapon := Rules.weapon(id)
	var bonus := float(stats.get("crit", 0.0))
	if "melee" in weapon["tags"]:
		match stats.get("mode", ""):
			"sweep": return 0.0
			"throw", "rain": return float(weapon["throw_crit"]) + bonus
		return float(weapon["crit_chance"]) + bonus
	if float(weapon["crit_chance"]) <= 0.0 or distance(from, target) > float(optimal_range(id, from, stats)) * float(Rules.section("combat")["crit_range_factor"]):
		return 0.0
	return float(weapon["crit_chance_both"] if both else weapon["crit_chance"]) + bonus


## stats: hyökkääjän ase, perkit ja vammat (unit.stats) sekä kohteen suojautuminen (unit.defence).
## Jokainen disadvantage lisää yhden d20:n, ja huonoin noppa jää voimaan.
static func hit_info(grid: Grid, from: Vector3i, target: Vector3i, headshot: bool, stats := {}) -> Dictionary:
	var rules := Rules.section("combat")
	var id: String = stats.get("weapon", "revolver")
	var weapon := Rules.weapon(id)
	var melee: bool = "melee" in weapon["tags"]
	var strike: bool = melee and not stats.get("mode", "") in ["throw", "rain"]
	var disadvantage: int = stats.get("disadvantage", 0)
	var mods: Array = [["kunto", melee_bonus(stats.get("hp", 100))] if melee else ["perus", int(rules["base_bonus"])]]
	if int(weapon.get("hit", 0)) != 0:
		mods.append(["ase", int(weapon["hit"])])
	if stats.get("hit", 0) != 0:
		mods.append(["taito", stats["hit"]])
	if stats.get("steady", 0) != 0:
		mods.append(["vakaa käsi", stats["steady"]])
	if stats.get("extra", 0) != 0:
		mods.append(["tekniikka", stats["extra"]])
	if stats.get("legend", 0) != 0:
		mods.append(["legenda", int(stats["legend"])])
	if stats.get("surprise", 0) != 0:
		mods.append(["yllätys", int(stats["surprise"])])
	if stats.get("bounty", 0) != 0:
		mods.append(["palkkio", int(stats["bounty"])])
	var cover: Prop = null if strike or stats.get("open", false) else cover_for(grid, target, from)
	var level: int = Prop.Level.NONE if cover == null else cover.level
	var low := ""
	if not strike and _prone_helps(cover, from, target, stats):
		low = ", maassa"
		if level == Prop.Level.FULL:
			disadvantage += int(stats.get("hidden", false))
		else:
			level += 1
	if stats.get("cowed", 0) != 0:
		mods.append(["lamautus", int(stats["cowed"])])
	if stats.get("lying", false):
		mods.append(["maasta", int(Rules.section("abilities")["prone_shot"])])
	if level != Prop.Level.NONE:
		if stats.get("guard", 0) != 0:
			mods.append(["suojautuja", -int(stats["guard"])])
		if level == Prop.Level.FULL:
			mods.append(["korkea suoja" + low, int(rules["full_cover"])])
		else:
			mods.append(["matala suoja" + low, mini(0, int(rules["half_cover"]) + int(stats.get("steel", 0)))])
	if headshot:
		mods.append(["pää", int(rules["headshot"]) + int(stats.get("head", 0))])
		if not stats.get("aim", false):
			disadvantage += int(rules["headshot_disadvantage"])
	if not melee and is_adjacent(from, target):
		mods.append(["iholla", int(rules["point_blank"])])
	if from.z > target.z:
		mods.append(["korkeus", (from.z - target.z) * int(rules["height_bonus"])])
	elif from.z < target.z:
		mods.append(["ylöspäin", (target.z - from.z) * int(rules["height_penalty"])])
	if not melee:
		var far := distance(from, target) - optimal_range(id, from, stats)
		var near := int(weapon.get("optimal_min", 0)) - distance(from, target)
		var penalty := int(far * float(weapon["penalty_per_tile"]) * (1.0 - float(stats.get("far", 0.0)))) if far > 0 and far >= near else maxi(near, 0) * int(weapon["penalty_per_tile"])
		if penalty != 0:
			mods.append(["etäisyys", penalty])
	var total := 0
	for mod: Array in mods:
		total += mod[1]
	var needed := int(rules["hit_target"]) - total
	return {
		"cover": cover, "mods": mods, "total": total, "needed": needed, "dice": 1 + disadvantage,
		"chance": pow(clampf((21 - needed) / 20.0, 0.0, 1.0), 1 + disadvantage),
		"crit": crit_chance(id, from, target, false, stats),
	}


## Overwatchin alue: 60 astetta, pituus aseen optimietäisyys.
static func in_watch(grid: Grid, from: Vector3i, aim: Vector3i, c: Vector3i, stats: Dictionary) -> bool:
	if plan(c) == plan(from) or plan(aim) == plan(from) or distance(from, c) > optimal_range(stats["weapon"], from, stats):
		return false
	var angle := absf(plan(aim - from).angle_to(plan(c - from)))
	return angle <= deg_to_rad(Rules.section("techniques")["overwatch_deg"]) / 2.0 + 0.001 and can_see(grid, from, c)


## Osuuko luoti, joka jatkaa kohteen a läpi, ruutuun c.
static func passes_through(grid: Grid, from: Vector3i, a: Vector3i, c: Vector3i) -> bool:
	if c == a or distance(from, c) <= distance(from, a) or not can_see(grid, a, c):
		return false
	var far := from + (a - from) * ceili(float(distance(from, c) + 1) / maxf(1.0, distance(from, a)))
	return _passes(from, far, c) if from.z == a.z and c.z == a.z else false


## Listan ruudut, joihin kohteen at ohi lentävä luoti osuisi, lähin ensin (kohta 176).
static func beyond(list: Dictionary, size: Vector2i, from: Vector3i, at: Vector3i) -> Array[Vector3i]:
	if from.z != at.z or from == at:
		return []
	var far := from + (at - from) * ceili(float(maxi(size.x, size.y)) / maxi(absi(at.x - from.x), absi(at.y - from.y)))
	var away := plan(at - from).length()
	var out := _line_cells(list, from, far).filter(func(c: Vector3i) -> bool: return c != at and plan(c - from).length() > away and _passes(from, far, c))
	out.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return plan(a - from).length() < plan(b - from).length())
	return out


## Maassa makaaminen ei auta läheltä avoimessa maastossa.
static func _prone_helps(cover: Prop, from: Vector3i, target: Vector3i, defence: Dictionary) -> bool:
	return defence.get("prone", false) and (cover != null or distance(from, target) > int(Rules.section("abilities")["prone_near"]))


## Haulikon osuus vauriosta, kun kohde voi maata maassa: suoja on tasoa parempi.
static func shotgun_share_unit(grid: Grid, from: Vector3i, c: Vector3i, aim: Vector3i, defence: Dictionary, stats := {}) -> float:
	var share := shotgun_share(grid, from, c, aim, stats)
	var cover := cover_for(grid, c, from)
	if defence.get("open", false) and cover != null:
		return 1.0   # kaksintaistelussa suoja ei auta
	var level: int = Prop.Level.NONE if cover == null else cover.level
	if level == Prop.Level.FULL or not _prone_helps(cover, from, c, defence):
		return share
	return share * _pass_level(level + 1, stats) / _pass_level(level, stats)


## Osuuko haulikon kartio ruutuun, kun tähdätään ruutuun aim.
static func in_cone(grid: Grid, from: Vector3i, aim: Vector3i, c: Vector3i, stats := {}) -> bool:
	var weapon := Rules.weapon(stats.get("weapon", "shotgun"))
	if c.z != aim.z or plan(c) == plan(from) or plan(aim) == plan(from) or distance(from, c) > shotgun_range(from, stats):
		return false
	var angle := absf(plan(aim - from).angle_to(plan(c - from)))
	return angle <= deg_to_rad(weapon["cone_deg"]) / 2.0 + 0.001 and can_see(grid, from, c)


## Osuus haulikon vauriosta, joka menee suojan läpi.
static func shotgun_pass(cover: Prop, stats := {}) -> float:
	return _pass_level(Prop.Level.NONE if cover == null else cover.level, stats)


static func _pass_level(level: int, stats: Dictionary) -> float:
	var spread := float(stats.get("spread", 0.0))
	match level:
		Prop.Level.FULL: return spread
		Prop.Level.HALF: return 1.0 - float(Rules.weapon(stats.get("weapon", "shotgun"))["half_cover_absorb"]) + spread
	return 1.0


## Osuus vauriosta, joka yltää ruutuun c: jokainen esine ampumalinjalla on suoja sen takana olevalle.
static func shotgun_share(grid: Grid, from: Vector3i, c: Vector3i, aim: Vector3i, stats := {}) -> float:
	var cover: Prop = null if grid.props.has(c) else cover_for(grid, c, from)
	var best := 0.0
	for origin in _peek_cells(grid, from):
		var edge := _edge(grid, origin, c)
		if _floor_between(grid, origin, c, edge):
			continue
		var share := shotgun_pass(cover, stats)
		for p in _line_props(grid, origin, c):
			var prop: Prop = grid.props[p]
			if p != c and prop != cover and not _leans_over(grid, from, p, aim, c) and _passes(origin, c, p, edge):
				share *= shotgun_pass(prop, stats)
		best = maxf(best, share)
	return best

## Kaikki esteet, joihin haulikko osuu: {ruutu: osuus vauriosta}.
static func shotgun_props(grid: Grid, from: Vector3i, aim: Vector3i, stats := {}) -> Dictionary:
	var out := {}
	var reach := shotgun_range(from, stats)
	for p in _props_near(grid, from, reach, aim.z):
		if in_cone(grid, from, aim, p, stats) and not is_own_cover(from, p, aim):
			var share := shotgun_share(grid, from, p, aim, stats)
			if share > 0.0:
				out[p] = share
	return out


static func _props_near(grid: Grid, c: Vector3i, reach: int, level: int) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	for x in range(c.x - reach, c.x + reach + 1):
		for y in range(c.y - reach, c.y + reach + 1):
			if grid.props.has(Vector3i(x, y, level)):
				out.append(Vector3i(x, y, level))
	return out


## Korkean viljan ruudut linjalla, myös kummankin pään oma ruutu, joten näkyvyys on sama molempiin suuntiin.
static func _crop_between(grid: Grid, from: Vector3i, to: Vector3i) -> int:
	return _line_cells(grid.crop, from, to).filter(func(c: Vector3i) -> bool: return c == from or c == to or _passes(from, to, c)).size()


## Esteet, joiden läpi linja voi kulkea.
static func _line_props(grid: Grid, from: Vector3i, to: Vector3i) -> Array[Vector3i]:
	return _line_cells(grid.props, from, to)


## Listan ruudut linjan varrella. Käy vain linjan viereiset ruudut, joten kentän koko ei hidasta.
static func _line_cells(list: Dictionary, from: Vector3i, to: Vector3i) -> Array[Vector3i]:
	var out: Array[Vector3i] = []
	var d := to - from
	var steps := maxi(absi(d.x), absi(d.y))
	var along_x := absi(d.x) >= absi(d.y)
	var slope := float(d.y if along_x else d.x) / maxi(steps, 1)
	var forward := signi(d.x if along_x else d.y)
	for i in steps + 1:
		var minor := slope * i
		for side in ([floori(minor), ceili(minor)] if floori(minor) != ceili(minor) else [floori(minor)]):
			for z in range(mini(from.z, to.z), maxi(from.z, to.z) + 1):
				var c := Vector3i(from.x + i * forward, from.y + side, z) if along_x else Vector3i(from.x + side, from.y + i * forward, z)
				if list.has(c):
					out.append(c)
	return out


## Ampujan oma suoja: viereinen este kohteen suunnassa. Haulikko ei vaurioita sitä, ellei tähdätä siihen itseensä.
static func is_own_cover(from: Vector3i, p: Vector3i, aim: Vector3i) -> bool:
	return p != aim and is_adjacent(from, p) and plan(p - from).normalized().dot(plan(aim - from).normalized()) >= cos(deg_to_rad(Rules.section("combat")["cover_angle_deg"])) - 0.001


## Ampuja nojaa puolikkaan oman suojansa yli. Heti sen takana oleva hahmo on silti suojassa.
static func _leans_over(grid: Grid, from: Vector3i, p: Vector3i, aim: Vector3i, c: Vector3i) -> bool:
	if grid.props[p].level != Prop.Level.HALF or not is_own_cover(from, p, aim):
		return false
	var back := (aim if grid.props.has(c) else c) - p
	return not ((back in ORTHOGONAL or back == p - from) and _passes(from, p + back, p))


static func blast_cells(grid: Grid, center: Vector3i, id := "tnt") -> Array[Vector3i]:
	var radius: float = Rules.section("weapons")[id]["blast_diameter"] / 2.0
	var out: Array[Vector3i] = []
	for x in range(-ceili(radius), ceili(radius) + 1):
		for y in range(-ceili(radius), ceili(radius) + 1):
			var c := center + Vector3i(x, y, 0)
			if Vector2(x, y).length() <= radius and grid.standable(c):
				out.append(c)
	return out


static func roll(rng: RandomNumberGenerator, limits: Array) -> int:
	return rng.randi_range(int(limits[0]), int(limits[1]))


static func roll_d20(rng: RandomNumberGenerator, dice: int) -> Array[int]:
	var out: Array[int] = []
	for i in dice:
		out.append(rng.randi_range(1, 20))
	return out


static func _peek_cells(grid: Grid, c: Vector3i) -> Array[Vector3i]:
	var out: Array[Vector3i] = [c]
	for d in ORTHOGONAL:
		var prop: Prop = grid.props.get(c + d)
		if prop == null or prop.level != Prop.Level.FULL:
			continue
		for side: Vector3i in [Vector3i(d.y, d.x, 0), Vector3i(-d.y, -d.x, 0)]:
			var s := c + side
			if grid.standable(s) and not grid.props.has(s) and not s in out:
				out.append(s)
	return out


static func _line_clear(grid: Grid, from: Vector3i, to: Vector3i, ignored: Vector3i) -> bool:
	var edge := _edge(grid, from, to)
	if _floor_between(grid, from, to, edge):
		return false
	if not grid.smoke.is_empty() and not is_adjacent(from, to):
		for c: Vector3i in grid.smoke:
			if c == from or c == to or _passes(from, to, c, edge):
				return false
	if not grid.crop.is_empty() and from.z == 0 and to.z == 0 and not is_adjacent(from, to) and _crop_between(grid, from, to) > int(Rules.section("nature")["crop"]["see"]):
		return false
	for c in _line_props(grid, from, to):
		if c != ignored and grid.props[c].level == Prop.Level.FULL and _passes(from, to, c, edge):
			return false
	return true


static func _eye(c: Vector3i) -> float:
	return c.z * Prop.LEVEL_HEIGHT + EYE


## Onko katto tai lattia ruutujen välissä. Kurkistus katon reunan yli on otettu huomioon.
static func roof_between(grid: Grid, a: Vector3i, b: Vector3i) -> bool:
	return _floor_between(grid, a, b, _edge(grid, a, b))


## Katon reunalta kurkistetaan yli: jos ylemmän oma katto katkaisisi viivan ja reunaan on enintään
## yksi ruutu, viiva kulkee ensin vaakaan reunalle ja vasta siitä alas. Palauttaa reunan kohdan
## matkalla ylemmästä alempaan (0-1), 0 = suora viiva. Toimii molempiin suuntiin.
static func _edge(grid: Grid, from: Vector3i, to: Vector3i) -> float:
	if from.z == to.z:
		return 0.0
	var top := from if from.z > to.z else to
	var low := to if from.z > to.z else from
	var start := plan(top)
	var way := plan(low - top)
	if not grid.floors.has(_cell_at(start + way * EYE / (_eye(top) - _eye(low)), top.z)):
		return 0.0
	var steps := maxf(absf(way.x), absf(way.y))
	for i in 11:
		var off := 0.55 + i * 0.1
		if off >= steps:
			break
		if not grid.floors.has(_cell_at(start + way * off / steps, top.z)):
			return off / steps
	return 0.0


static func _cell_at(at: Vector2, level: int) -> Vector3i:
	return Vector3i(floori(at.x + 0.5), floori(at.y + 0.5), level)


## Kulkeeko laukaus lattian tai katon läpi. edge: katso _edge.
static func _floor_between(grid: Grid, from: Vector3i, to: Vector3i, edge := 0.0) -> bool:
	if from.z < to.z:
		return _floor_between(grid, to, from, edge)
	for z in range(to.z + 1, from.z + 1):
		var t := edge + (1.0 - edge) * (z * Prop.LEVEL_HEIGHT - _eye(from)) / (_eye(to) - _eye(from))
		var at := plan(from).lerp(plan(to), t)
		if grid.floors.has(_cell_at(at, z)):
			return true
	return false


## Kulkeeko laukaus esteruudun läpi sen korkeudella. Pelkkä kulman hipaisu ei estä.
static func _passes(from: Vector3i, to: Vector3i, c: Vector3i, edge := 0.0) -> bool:
	if edge > 0.0 and from.z < to.z:
		return _passes(to, from, c, edge)
	if from.z == to.z and c.z != from.z:
		return false
	var start := plan(from - c)
	var delta := plan(to - from)
	var enter := 0.0
	var leave := 1.0
	for axis in 2:
		if absf(delta[axis]) < 0.0001:
			if absf(start[axis]) >= 0.45:
				return false
		else:
			var t1 := (-0.45 - start[axis]) / delta[axis]
			var t2 := (0.45 - start[axis]) / delta[axis]
			enter = maxf(enter, minf(t1, t2))
			leave = minf(leave, maxf(t1, t2))
	if enter >= leave:
		return false
	var h1 := lerpf(_eye(from), _eye(to), maxf(0.0, enter - edge) / (1.0 - edge))
	var h2 := lerpf(_eye(from), _eye(to), maxf(0.0, leave - edge) / (1.0 - edge))
	var bottom := c.z * Prop.LEVEL_HEIGHT
	return maxf(h1, h2) > bottom and minf(h1, h2) < bottom + WALL_HEIGHT
