extends RefCounted
## Vihollisen päätökset. Jokainen ruutu saa pisteet: oma laukaus vastaan oma turvallisuus.
## Pelko kasvaa vaurioiden myötä, ja pahasti haavoittunut vihollinen perääntyy.
## Luvut ovat tiedoston rules.json kohdassa "ai".

const Rules := preload("res://scripts/rules.gd")
const Grid := preload("res://scripts/grid.gd")
const Unit := preload("res://scripts/unit.gd")
const Combat := preload("res://scripts/combat.gd")
const Prop := preload("res://scripts/prop.gd")


## Kaikkien näköetäisyys ruutuina. Kenttä voi muuttaa sitä.
static var view := 12
## Valaistut ruudut (yöllä lyhtyjen ympärillä) näkyvät päivän etäisyydeltä.
static var lit := {}
static var lit_view := 12
## Kuinka läheltä viholliset enintään huomaavat pelaajan.
static var notice := 99
## Pelaajan Paha maine: kuinka paljon aiemmin viholliset perääntyvät.
static var scare := 0.0


## Kuinka kauas laukaus kuuluu, ja kuinka kauas hiljennetty laukaus. Sää voi lyhentää niitä.
static var loud := 14
static var hushed := 7


## Näköetäisyys: pitkän kantaman ase kasvattaa sen optimietäisyyteensä.
static func sight(unit: Unit, c: Vector3i) -> int:
	var out := view + int(unit.stat("sight"))
	for gun: String in unit.weapons:
		out = maxi(out, _reach(unit, gun, c, unit.stats(gun)))
	return out


## Aseen näköetäisyys. Tavallinen vihollinen ei näe kauemmas kuin hänen laukauksensa kuuluu: vain Tex ampuu täysin piilosta.
static func _reach(unit: Unit, gun: String, c: Vector3i, stats: Dictionary) -> int:
	var eyes := view + int(unit.stat("sight"))
	if not Rules.has_tag(gun, "rifle"):
		return eyes
	var far := Combat.optimal_range(gun, c, stats)
	if unit.side == 1 and unit.unit_id != "boss_tex":
		far = mini(far, 0 if Rules.weapon(gun).get("silent", false) else hushed if Rules.mods(gun).has("quiet") else loud)
	return maxi(eyes, far)


## Yltääkö hahmon näkö ruudusta from ruutuun c. Esteitä ei katsota.
static func sees(unit: Unit, from: Vector3i, c: Vector3i) -> bool:
	return Combat.distance(from, c) <= maxi(sight(unit, from), lit_view + int(unit.stat("sight")) if lit.has(c) else 0)


static func sheltered(grid: Grid, c: Vector3i) -> bool:
	return Combat.ORTHOGONAL.any(func(d: Vector3i) -> bool: return grid.props.has(c + d))


## 0 = peloton, 1 = henkensä kaupalla.
static func fear(unit: Unit) -> float:
	var health := clampf(float(unit.hp) / unit.max_hp, 0.0, 1.0)
	return lerpf(1.0, float(unit.data.get("base_fear", 0.4)), health)


static func is_retreating(unit: Unit) -> bool:
	if unit.arms() == 0:
		return true   # ilman käsiä ei voi taistella
	# Loputon pakoilu ei johda mihinkään: hetken päästä haavoittunutkin palaa.
	if unit.idle_turns > int(Rules.section("ai")["retreat_turns"]):
		return false
	return is_wounded(unit)


static func is_wounded(unit: Unit) -> bool:
	return unit.hp <= unit.max_hp * (unit.retreat_at + (scare if unit.side == 1 else 0.0))


# --- Perääntyminen (kohta 122) ---

## Etäisyys lähimpään katsojaan.
static func gap(c: Vector3i, eyes: Array) -> float:
	return eyes.reduce(func(least: float, eye: Vector3i) -> float: return minf(least, Combat.plan(c - eye).length()), INF)


## Onko ruutu turvassa: kaukana kaikista katsojista eikä kenenkään näkyvissä.
static func is_away(grid: Grid, c: Vector3i, eyes: Array) -> bool:
	return gap(c, eyes) >= float(Rules.section("ai")["flight"]["distance"]) and eyes.all(func(eye: Vector3i) -> bool: return not Combat.can_see(grid, eye, c))


## Kuinka kauas tällä vuorolla pitää vähintään päästä: selvästi kauemmas kuin nyt, tai turvallisen matkan päähän.
static func _flee_least(unit: Unit, eyes: Array) -> float:
	var rules: Dictionary = Rules.section("ai")["flight"]
	return minf(gap(unit.cell, eyes) + float(rules["gain"]), float(rules["distance"]))


## Turvallinen paikka, johon kannattaa pyrkiä: lähimmistä se, joka on lisäpisteiltään paras. Oma ruutu = sellaista ei ole.
static func haven(grid: Grid, unit: Unit, eyes: Array, danger: Dictionary, pull: Callable) -> Vector3i:
	var routes: Dictionary = grid.routes_to(unit.cell)
	var least := float(Rules.section("ai")["flight"]["distance"])
	var far: Array = routes.keys().filter(func(c: Vector3i) -> bool: return c != unit.cell and not danger.has(c) and gap(c, eyes) >= least and grid.is_free(c))
	far.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return routes[a] < routes[b])
	var best := unit.cell
	var best_score := -INF
	var found := 0
	for c: Vector3i in far:
		if not is_away(grid, c, eyes):
			continue
		var score: float = pull.call(c) - routes[c]
		if score > best_score:
			best = c
			best_score = score
		found += 1
		if found >= 15:
			break
	return best


## Reitti pois annetuilla toiminnoilla. Joka vuorolla pitää päästä selvästi kauemmas, joten suojaan ei jäädä. Tyhjä = reittiä ei ole.
## pull = ruudun lisäpisteet: vihollinen hakeutuu omiensa luo, toveri pelaajan taakse.
static func flee_path(grid: Grid, unit: Unit, eyes: Array, danger: Dictionary, steps: int, pull: Callable) -> Array[Vector3i]:
	var ways := _roundabout(grid, unit, eyes, unit.move_range * steps)
	var reach: Dictionary = ways["reach"]
	var least := _flee_least(unit, eyes)
	var goal := haven(grid, unit, eyes, danger, pull)
	var rest: Dictionary = {} if goal == unit.cell else grid.routes_to(goal)
	var near: Dictionary = ways["near"]
	var best := unit.cell
	var best_score := -INF
	for c: Vector3i in reach["cost"]:
		var far := gap(c, eyes)
		if near.has(c) and near[c] <= 1.5:
			continue   # reitti veisi vastustajan viereen
		if c == unit.cell or danger.has(c) or (far < least and not is_away(grid, c, eyes)):
			continue
		if not rest.is_empty() and rest.get(c, INF) > rest.get(unit.cell, INF) - 1.0 and far >= float(Rules.section("ai")["flight"]["distance"]) and not is_away(grid, c, eyes):
			continue   # tarpeeksi kaukana: enää vain kohti piiloa
		var score: float = minf(far, 20.0) - 0.3 * reach["cost"][c] - 6.0 * exposure(grid, c, eyes)
		score += pull.call(c) if rest.is_empty() else -2.0 * minf(rest.get(c, 200.0), 200.0)
		if is_away(grid, c, eyes):
			score += 60.0
		if near.has(c):
			score -= 80.0
		if score > best_score:
			best = c
			best_score = score
	return _way(ways, best)


## Ruudut, jotka ovat lähempänä jotakuta vastustajaa kuin lähtöruutu.
static func nearer(cells: Array, from: Vector3i, eyes: Array) -> Dictionary:
	var now: Array = eyes.map(func(eye: Vector3i) -> float: return Combat.plan(from - eye).length() - 0.01)
	var out := {}
	for c: Vector3i in cells:
		if range(eyes.size()).any(func(i: int) -> bool: return Combat.plan(c - eyes[i]).length() < now[i]):
			out[c] = true
	return out


## Reitit, joilla ei käydä lähempänä ketään, jos niin pääsee; muihin ruutuihin halvin reitti. Palauttaa {reach, near}.
static func _roundabout(grid: Grid, unit: Unit, eyes: Array, budget: float) -> Dictionary:
	var reach := grid.flood(unit.cell, budget)
	var near := _nearing(reach, unit.cell, eyes)
	if near.is_empty():
		return {"reach": reach, "near": near}
	var before := grid.hot
	grid.hot = before.merged(nearer(reach["cost"].keys(), unit.cell, eyes))
	var clean := grid.flood(unit.cell, budget)
	grid.hot = before
	for c: Vector3i in clean["cost"]:
		near.erase(c)
	return {"reach": reach, "near": near, "clean": clean}


## Reitti ruutuun: kiertotie, jos se ei vie lähemmäs ketään.
static func _way(ways: Dictionary, c: Vector3i) -> Array[Vector3i]:
	return Grid.path_to(ways["clean"] if ways.has("clean") and ways["clean"]["cost"].has(c) else ways["reach"], c)


## Ruudut, joihin pääsee vain käymällä lähempänä jotakuta vastustajaa kuin nyt -> kuinka lähellä matkalla käydään (kohta 144).
static func _nearing(reach: Dictionary, from: Vector3i, eyes: Array) -> Dictionary:
	var now: Array = eyes.map(func(eye: Vector3i) -> float: return Combat.plan(from - eye).length() - 0.01)
	var out := {}
	var order: Array = reach["cost"].keys()
	order.sort_custom(func(a: Vector3i, b: Vector3i) -> bool: return reach["cost"][a] < reach["cost"][b])
	for c: Vector3i in order:
		var before: float = out.get(reach["from"].get(c, from), INF)
		if before < INF or range(eyes.size()).any(func(i: int) -> bool: return Combat.plan(c - eyes[i]).length() < now[i]):
			out[c] = minf(before, gap(c, eyes))
	return out


## Yhden toiminnon reitti kauempana olevaan suojaan, josta voi ampua jotakuta kohteista. Tyhjä = sellaista ei ole.
static func flee_cover(grid: Grid, unit: Unit, eyes: Array, danger: Dictionary, targets: Array) -> Array[Vector3i]:
	var ways := _roundabout(grid, unit, eyes, unit.move_range)
	var reach: Dictionary = ways["reach"]
	var least := gap(unit.cell, eyes) + float(Rules.section("ai")["flight"]["gain"])   # samaan suojaan ei jäädä
	var near: Dictionary = ways["near"]
	var best := unit.cell
	var best_score := -INF
	for c: Vector3i in reach["cost"]:
		if danger.has(c) or near.has(c) or gap(c, eyes) < least:
			continue
		for target: Vector3i in targets:
			var cover := Combat.cover_for(grid, c, target)
			var shot := shot_value(grid, unit, c, target) if cover != null else 0.0
			var score := 40.0 * shot + 2.0 * gap(c, eyes) - 20.0 * exposure(grid, c, eyes)
			if shot > 0.0 and score > best_score:
				best = c
				best_score = score
	return _way(ways, best)


## Kuinka hyvä laukaus ruudusta c on, 0..1. Nolla = ei kannata ampua.
## ready = aim_data(...), kun samaa kohdetta punnitaan monesta ruudusta: lukemat eivät riipu ruudusta.
static func shot_value(grid: Grid, unit: Unit, c: Vector3i, player: Vector3i, ready: Array = []) -> float:
	if ready.is_empty():
		ready = aim_data(grid, unit, player)
	var stats: Dictionary = ready[0]
	var defence: Dictionary = ready[1]
	if Rules.weapon(unit.weapons[0]).has("cone_deg"):
		if not Combat.in_cone(grid, c, player, player, stats):
			return 0.0
		return Combat.shotgun_share_unit(grid, c, player, player, defence, stats)
	var reach := _reach(unit, unit.weapons[0], c, stats)
	if Combat.distance(c, player) > maxi(reach, lit_view + int(unit.stat("sight")) if lit.has(player) else 0) or not Combat.can_see(grid, c, player):
		return 0.0
	return Combat.hit_info(grid, c, player, false, stats.merged(defence))["chance"]


## Korkea suoja, jonka haulikko voi ampua pois kohteen edestä (kohta 166). null = ei yllä, tai suoja kestäisi liikaa.
static func breach(grid: Grid, unit: Unit, c: Vector3i, target: Vector3i, stats: Dictionary) -> Prop:
	var gun: String = unit.weapons[0]
	var weapon := Rules.weapon(gun)
	if not weapon.has("cone_deg") or Combat.distance(c, target) > Combat.shotgun_range(c, stats) + 1 or not Combat.can_see(grid, c, target):
		return null
	var cover := Combat.cover_for(grid, target, c)
	if cover == null or cover.level != Prop.Level.FULL or not Combat.in_cone(grid, c, cover.cell, cover.cell, stats):
		return null
	var damage: Array = weapon["damage_both"]
	var each := (float(damage[0]) + float(damage[1])) / 2.0 * (1.0 + float(stats["damage"])) * Combat.shotgun_share(grid, c, cover.cell, cover.cell, stats)
	each *= float(weapon.get("metal_multiplier" if cover.material == "metalli" else "prop_multiplier", 1.0))
	return cover if each * float(Rules.section("ai")["breach_shots"]) >= cover.level_hp() else null


## Ampujan lukemat ja kohteen puolustus.
static func aim_data(grid: Grid, unit: Unit, player: Vector3i) -> Array:
	var target: Unit = grid.units.get(player)
	return [unit.stats(unit.weapons[0]), {} if target == null else target.defence_from(unit)]


## Kuinka vaarallinen ruutu on, jos pelaaja ampuu sinne nykyiseltä paikaltaan.
static func threat(grid: Grid, c: Vector3i, player: Vector3i) -> float:
	if not Combat.can_see(grid, player, c):
		return 0.0
	# Riippuu vain esteistä, joten tulos pysyy muistissa näkyvyyden kanssa. Negatiivinen avain = vaara.
	var key := -1 - ((player.x + player.y * 64 + player.z * 4096) * 65536 + c.x + c.y * 64 + c.z * 4096)
	if grid.sight.has(key):
		return grid.sight[key]
	var danger: float = Combat.hit_info(grid, player, c, false)["chance"]
	if Combat.distance(player, c) <= Combat.shotgun_range(player):
		danger = maxf(danger, 1.5 * Combat.shotgun_share(grid, player, c, c))
	grid.sight[key] = danger
	return danger


## Vaara kaikkien annettujen katsojien suhteen yhteensä.
static func exposure(grid: Grid, c: Vector3i, eyes: Array) -> float:
	var out := 0.0
	for eye: Vector3i in eyes:
		out += threat(grid, c, eye)
	return out


## Onko ruutu suojassa tai poissa näkyvistä kaikilta katsojilta.
static func hidden(grid: Grid, c: Vector3i, eyes: Array) -> bool:
	return eyes.all(func(eye: Vector3i) -> bool: return not Combat.can_see(grid, eye, c) or Combat.cover_for(grid, c, eye) != null)


## Pääseekö tällä vuorolla suojaan tai pois näkyvistä.
static func can_hide(grid: Grid, unit: Unit, eyes: Array, danger: Dictionary) -> bool:
	return grid.flood(unit.cell, unit.move_range * maxi(1, unit.actions))["cost"].keys().any(func(c: Vector3i) -> bool: return not danger.has(c) and hidden(grid, c, eyes))


## Yhden toiminnon reitti selvästi turvallisempaan ruutuun. Tyhjä = parempaa ei ole.
static func hide_path(grid: Grid, unit: Unit, eyes: Array, danger: Dictionary) -> Array[Vector3i]:
	var reach := grid.flood(unit.cell, unit.move_range)
	var now := exposure(grid, unit.cell, eyes) + (10.0 if danger.has(unit.cell) else 0.0)
	var best := unit.cell
	var best_score := now - float(Rules.section("ai")["step_gain"])
	for c: Vector3i in reach["cost"]:
		if c == unit.cell or danger.has(c):
			continue
		var score: float = exposure(grid, c, eyes) + 0.005 * reach["cost"][c]
		if score < best_score:
			best = c
			best_score = score
	return Grid.path_to(reach, best)


## Todennäköisyys, että osuma tappaa. share = kuinka suuri osa vauriosta osuu (haulikko).
static func kill_chance(gun: String, target: Unit, share := 1.0) -> float:
	var damage: Array = Rules.weapon(gun)["damage"]
	var low := float(damage[0]) * share
	var high := float(damage[1]) * share
	return clampf((high - target.hp + 1.0) / (high - low + 1.0), 0.0, 1.0)


## Laukauksen arvo kohteen kunnon mukaan: tappo ja haavoittunut houkuttelevat.
static func worth(unit: Unit, target: Unit, value: float) -> float:
	var ai := Rules.section("ai")
	var gun: String = unit.weapons[0]
	return value * (1.0 + float(ai["finish_kill"]) * kill_chance(gun, target, value if Rules.weapon(gun).has("cone_deg") else 1.0)
			+ float(ai["finish_hurt"]) * (1.0 - float(target.hp) / target.max_hp))


## Tarkka-ampujan uusi paikka laukauksen jälkeen: toinen tasanne, mieluiten piilossa kohteelta.
static func new_perch(grid: Grid, unit: Unit, player: Vector3i, danger: Dictionary) -> Array[Vector3i]:
	var reach := grid.flood(unit.cell, float(unit.data["relocate"]))
	var best := unit.cell
	var best_score := -INF
	for c: Vector3i in reach["cost"]:
		if c.z < unit.cell.z or danger.has(c) or not grid.floors.has(c) and unit.cell.z > 0 or (grid.floors.has(c) and grid.floors[c].kind == "-"):
			continue
		var score := minf(Combat.distance(c, unit.cell), 6.0) * 3.0 + Combat.distance(c, player) * 0.5
		score += 10.0 if not Combat.can_see(grid, player, c) else 0.0
		if score > best_score:
			best = c
			best_score = score
	return Grid.path_to(reach, best)


## Reitti parhaaseen ruutuun yhdellä toiminnolla. Tyhjä = nykyinen paikka on paras.
## mind = opitut käytökset (kohta 111): "flee" = perääntyykö, "hide" = vain suojaan tai piiloon ja koko vuoron matka,
## "breach" = voiko ampua kohteen suojaa, "careful" = suojasta suojaan, "eyes" = kaikkien nähtyjen vastustajien ruudut, "watched" = heidän vartioimansa ruudut.
static func best_path(grid: Grid, unit: Unit, player: Vector3i, danger: Dictionary, mind := {}) -> Array[Vector3i]:
	var ai := Rules.section("ai")
	var to_player: Dictionary = grid.routes_to(player)
	var bonus := float(Rules.section("abilities")["dash_bonus"]) if unit.stat("dash") > 0.0 and sheltered(grid, unit.cell) else 0.0
	var hide: bool = mind.get("hide", false)
	var eyes: Array = mind.get("eyes", [player])
	var watched: Dictionary = mind.get("watched", {})
	var reach := grid.flood(unit.cell, unit.move_range * (maxi(1, unit.actions) if hide else 1) + bonus)
	for c: Vector3i in reach["cost"].keys() if bonus > 0.0 else []:
		if reach["cost"][c] > unit.move_range + 0.001 and not sheltered(grid, c):
			reach["cost"].erase(c)
	var scared := fear(unit)
	var retreating: bool = mind.get("flee", is_retreating(unit))
	var rush: bool = unit.data.get("rush", false) and not retreating
	var keep_distance := float(unit.data.get("keep_distance", 4))
	# Odottelu tekee terveestä vihollisesta vähitellen rohkeamman.
	var eagerness := float(ai["approach"]) * (1.0 + 0.5 * unit.idle_turns)
	var careful: bool = mind.get("careful", false) and not rush and not retreating
	var best := unit.cell
	var best_score := -INF
	var ready := aim_data(grid, unit, player)
	for c: Vector3i in reach["cost"]:
		var score: float = -0.5 * reach["cost"][c]
		var shot := shot_value(grid, unit, c, player, ready)
		var distance := Combat.plan(c - player).length()
		if shot > 0.0:
			score += (30.0 + 100.0 * shot) * (1.0 - 0.6 * scared)
			if c.z > player.z:
				score += float(ai["high_ground"])
		elif mind.get("breach", false) and breach(grid, unit, c, player, ready[0]) != null:
			score += float(ai["breach"])   # täältä voi ampua suojan rikki: ei tarvitse tulla lähemmäs
		elif not retreating:
			score -= eagerness * minf(to_player.get(c, 100.0), 100.0)
		score -= float(ai["threat"]) * scared * exposure(grid, c, eyes)
		if watched.has(c) and c != unit.cell:
			score -= float(ai["threat"]) * scared * float(ai["watch_fear"])
		if hide and not hidden(grid, c, eyes):
			score -= float(ai["hide"])
		var cover := Combat.cover_for(grid, c, player)
		if cover != null:
			score += float(ai["full_cover"] if cover.level == Prop.Level.FULL else ai["half_cover"]) \
					* (scared if shot > 0.0 or retreating else float(ai["careful_cover"]) if careful and to_player.get(c, 100.0) < to_player.get(unit.cell, 100.0) - 0.5 else 0.2)
		if distance < keep_distance and not rush:
			score -= float(ai["too_close"]) * (0.5 + scared) * (keep_distance - distance)
		if rush:
			score += 300.0 if Combat.can_strike(grid, c, player) else -6.0 * minf(to_player.get(c, 100.0), 100.0)
		elif Combat.is_adjacent(c, player):
			score -= float(ai["adjacent"])
		if retreating:
			score += float(ai["flee"]) * minf(distance, 14.0)
		if danger.has(c):
			score -= 500.0
		if unit.data.has("relocate") and c.z < unit.cell.z:
			score -= 200.0   # ei laskeudu tasanteelta
		if score > best_score:
			best = c
			best_score = score
	return Grid.path_to(reach, best)
