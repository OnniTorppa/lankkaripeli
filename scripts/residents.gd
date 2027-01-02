extends Node3D
## Vapautetut elävät kaupungissa: kävelevät, istuvat kuistilla, juttelevat ja käyvät sisällä. He eivät varaa ruutuja.

const Rules := preload("res://scripts/rules.gd")
const Dice := preload("res://scripts/dice.gd")
const Grid := preload("res://scripts/grid.gd")
const Unit := preload("res://scripts/unit.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Looks := preload("res://scripts/looks.gd")
const Ui := preload("res://scripts/ui.gd")
const Board := preload("res://scripts/board.gd")

const WALK := 0.6 / Unit.STEP_TIME
const PORCHES := ["saloon", "store", "doctor"]
const HOMES := ["saloon", "store", "doctor", "guns", "map"]
const TIMES := {"stand": [2.0, 6.0], "sit": [10.0, 25.0], "talk": [5.0, 10.0], "in": [8.0, 25.0]}
const ASIDE := 0.8                   # näin läheltä pelaajaa ei kävellä
const PATIENCE := 1.5

var folk: Array[Dictionary] = []     # {unit, mood, left, path, then, look_at, waited, home, mate}
var player: Unit
var _grid: Grid
var _map: Dictionary
var _night := false
var _dice := RandomNumberGenerator.new()
var _streets: Array[Vector3i] = []
var _ways := AStarGrid2D.new()       # kaupunki ei muutu, joten kävelykelpoiset ruudut merkitään kerran


## people: [{"name", "woman", "look"}]. Joukko vaihtuu päivittäin, jos kaikki eivät mahdu kadulle.
func setup(grid: Grid, map: Dictionary, people: Array, day: int, hour: float, who: Unit) -> void:
	_grid = grid
	_map = map
	player = who
	_night = hour < 6.0 or hour >= 20.0
	Dice.wake(_dice)
	_ways.region = Rect2i(0, 0, grid.size.x, grid.size.y)
	_ways.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	_ways.update()
	for x in grid.size.x:
		for y in grid.size.y:
			_ways.set_point_solid(Vector2i(x, y), not grid.is_free(Vector3i(x, y, 0)))
	for at: Vector2i in map["roads"]:
		var c := Vector3i(at.x, at.y, 0)
		if grid.is_free(c) and at.x > 1 and at.x < grid.size.x - 2 and at.y > 3 and at.y < grid.size.y - 1:
			_streets.append(c)
	for person: Dictionary in today(people, day):
		var unit := Unit.new()
		unit.setup("civilian", _street(), Voxels.person(Looks.marked("civilian", person)), Ui.PAPER)
		unit.display_name = person["name"]
		add_child(unit)
		unit.hide_marker()
		var one := {"unit": unit, "mood": "stand", "left": 0.0, "path": [], "then": "stand", "look_at": null, "waited": 0.0, "home": "", "mate": null}
		folk.append(one)
		_settle(one)


static func today(people: Array, day: int) -> Array:
	var most := int(Rules.section("deeds")["street"])
	if people.size() <= most:
		return people
	var out := []
	for i in most:
		out.append(people[(day * most + i) % people.size()])
	return out


## Kaupunkiin tultaessa jokainen on jo tekemässä jotain.
func _settle(one: Dictionary) -> void:
	_choose(one)
	if one["mood"] == "walk" and one["then"] != "talk":
		var way: Array = one["path"]
		if one["then"] == "stand":   # matkan varrella
			way = way.slice(_dice.randi_range(0, way.size() - 1))
			one["unit"].position = way[0]
			one["path"] = way
		else:
			one["unit"].position = way[-1]
			one["path"] = []
			_arrive(one)
			one["left"] = _dice.randf_range(1.0, one["left"])
		_place(one["unit"])


func _process(delta: float) -> void:
	var step := minf(delta, 0.1)
	for one in folk:
		if one["mood"] == "walk":
			_walk(one, step)
			continue
		one["left"] -= step
		if one["left"] <= 0.0:
			_choose(one)


func _choose(one: Dictionary) -> void:
	var unit: Unit = one["unit"]
	if one["mood"] == "in":
		if _night and _dice.randf() < 0.75:
			_stay(one, "in")
			return
		unit.show()
	one["mate"] = null
	var roll := _dice.randf()
	if roll < (0.75 if _night else 0.2):
		one["home"] = HOMES[_dice.randi_range(0, HOMES.size() - 1)]
		if _go(one, _inside(one["home"]), "in"):
			return
	elif roll < 0.4 or _night:
		var seat := _seat()
		if seat.z >= 0 and _go(one, seat, "sit"):
			return
	elif roll < 0.6:
		var mates := folk.filter(func(other: Dictionary) -> bool: return other != one and other["mood"] in ["stand", "sit"])
		if not mates.is_empty():
			var mate: Dictionary = mates[_dice.randi_range(0, mates.size() - 1)]
			var beside := _beside(mate["unit"].cell)
			if beside.z >= 0 and _go(one, beside, "talk"):
				one["mate"] = mate
				mate["left"] = maxf(mate["left"], 12.0)   # odottaa juttukaveria
				return
	if not _go(one, _street(), "stand"):
		_stay(one, "stand")


func _go(one: Dictionary, to: Vector3i, then: String) -> bool:
	var unit: Unit = one["unit"]
	var path := Array(_ways.get_id_path(Vector2i(unit.cell.x, unit.cell.y), Vector2i(to.x, to.y)))
	if path.is_empty():
		return false
	one["path"] = path.map(func(c: Vector2i) -> Vector3: return Unit.cell_to_world(Vector3i(c.x, c.y, 0)))
	one["mood"] = "walk"
	one["then"] = then
	unit.stand_up()
	return true


func _walk(one: Dictionary, delta: float) -> void:
	var unit: Unit = one["unit"]
	var to: Vector3 = one["path"][0] - unit.position
	to.y = 0.0
	var by := to.limit_length(WALK * delta)
	var gap := player.position - unit.position
	if one["waited"] < PATIENCE and gap.length() < ASIDE and gap.dot(by) > 0.0:
		one["waited"] += delta   # antaa pelaajan mennä ensin
		unit.stand()
		return
	unit.roam(by, delta)
	if to.length() <= WALK * delta:
		one["path"].pop_front()
		one["waited"] = 0.0
		if one["path"].is_empty():
			_arrive(one)


func _arrive(one: Dictionary) -> void:
	var unit: Unit = one["unit"]
	unit.stand()
	_place(unit)
	match one["then"]:
		"in":
			unit.hide()
		"sit":
			unit.face(unit.cell + Vector3i(0, 1, 0))
			unit.sit()
		"talk":
			var mate: Dictionary = one["mate"]
			if mate["mood"] in ["stand", "sit"] and mate["unit"].position.distance_to(unit.position) < 2.0:
				_stay(one, "talk")
				mate["left"] = one["left"]
				unit.face(mate["unit"].cell)
				if mate["mood"] == "stand":
					mate["mood"] = "talk"
					mate["unit"].face(unit.cell)
				return
			one["then"] = "stand"
	_stay(one, one["then"])


func _stay(one: Dictionary, mood: String) -> void:
	one["mood"] = mood
	one["left"] = _dice.randf_range(TIMES[mood][0], TIMES[mood][1])


func _place(unit: Unit) -> void:
	unit.cell = Vector3i(floori(unit.position.x), floori(unit.position.z), 0)


func _street() -> Vector3i:
	return _streets[_dice.randi_range(0, _streets.size() - 1)]


## Ruutu oven sisäpuolella.
func _inside(id: String) -> Vector3i:
	var door: Vector3i = _map["doors"][id]
	var plot: Rect2i = _map["buildings"][id]
	var c := Vector3i(door.x, plot.end.y - 3 if door.y >= plot.end.y else plot.position.y + 1, 0)
	return c if _grid.is_free(c) else door


## Vapaa paikka kuistin reunalta, ei oven edestä. z = -1, jos kaikki on varattu.
func _seat() -> Vector3i:
	var free: Array[Vector3i] = []
	for id: String in PORCHES:
		var plot: Rect2i = _map["buildings"][id]
		for x in range(plot.position.x, plot.end.x):
			var c := Vector3i(x, plot.end.y - 1, 0)
			if absi(x - _map["doors"][id].x) > 1 and _grid.is_free(c) and _alone(c) and not _hidden(c):
				free.append(c)
	return Vector3i(0, 0, -1) if free.is_empty() else free[_dice.randi_range(0, free.size() - 1)]


## Ilmoitustaulun takana istuja jäisi piiloon.
static func _hidden(c: Vector3i) -> bool:
	return Rect2(Board.SPOT.position.x, Board.SPOT.position.z - 2.0, Board.SPOT.size.x, Board.SPOT.size.z + 2.0).has_point(Vector2(c.x + 0.5, c.y + 0.5))


func _beside(c: Vector3i) -> Vector3i:
	var free := [Vector3i(1, 0, 0), Vector3i(-1, 0, 0), Vector3i(0, 1, 0)].map(func(d: Vector3i) -> Vector3i: return c + d).filter(func(at: Vector3i) -> bool: return _grid.is_free(at) and _alone(at))
	return Vector3i(0, 0, -1) if free.is_empty() else free[_dice.randi_range(0, free.size() - 1)]


func _alone(c: Vector3i) -> bool:
	return not folk.any(func(other: Dictionary) -> bool: return other["unit"].cell == c or (not other["path"].is_empty() and other["path"][-1] == Unit.cell_to_world(c)))


## Hiiren alla oleva asukas.
func at(mouse: Vector2, camera: Camera3D) -> Unit:
	var best: Unit = null
	for one in folk:
		var unit: Unit = one["unit"]
		if not unit.visible or [0.0, 1.8].any(func(up: float) -> bool: return camera.to_local(unit.position + Vector3(0, up, 0)).z > -1.0):   # kameran takana tai aivan edessä
			continue
		var foot := camera.unproject_position(unit.position)
		var top := camera.unproject_position(unit.position + Vector3(0, 1.8, 0))
		var wide := maxf(12.0, foot.distance_to(top) * 0.3)
		if Rect2(top.x - wide, top.y, wide * 2.0, foot.y - top.y).abs().has_point(mouse) and (best == null or camera.position.distance_to(unit.position) < camera.position.distance_to(best.position)):
			best = unit
	return best
