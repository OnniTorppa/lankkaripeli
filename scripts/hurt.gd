extends RefCounted
## Vammojen, arpien ja raajojen näkyvät muutokset hahmon voxeleihin (kohta 184).

const Rules := preload("res://scripts/rules.gd")
const Voxels := preload("res://scripts/voxels.gd")
const CLOTH := Color("e9e2d2")
const BLOOD := Color("9c1f1a")
const WOOD := Color("c9975a")
const BURN := Color("7a3526")


## Pää ja vartalo. skin = ihon väri.
static func body(from: Dictionary, injuries: Array, scars: Array, skin: Color) -> Dictionary:
	var b := from.duplicate()
	var pale := skin.lerp(Color("f4c0b0"), 0.55)
	for id: String in scars:
		match id:
			"silma":
				for y: int in [25, 27, 28]:
					_paint(b, Vector3i(7, y, 3), pale)
			"kallo", "aivo":
				_paint(b, Vector3i(5, 28, 3), pale)
				_paint(b, Vector3i(6, 27, 3), pale)
			"leuka":
				_paint(b, Vector3i(6, 23, 3), pale)
				_paint(b, Vector3i(7, 24, 3), pale)
			"korva": _paint(b, Vector3i(3, 25, 5), pale)
			"palo":
				_paint(b, Vector3i(4, 24, 3), skin.lerp(BURN, 0.35))
				_paint(b, Vector3i(4, 25, 3), skin.lerp(BURN, 0.35))
	for id: String in ["vatsa", "rinta", "kylki", "keuhko", "haava"]:
		if id in injuries:
			_wrap(b, {"vatsa": 14, "rinta": 19, "kylki": 15, "keuhko": 18, "haava": 17}[id], 2, 7 if id == "kylki" else 5)
	if "kallo" in injuries or "aivo" in injuries:
		for at: Vector3i in b.keys():
			if at.y == 28 and at.z <= 8:
				b[at] = CLOTH
		_paint(b, Vector3i(6, 28, 3), BLOOD)
	if "leuka" in injuries:
		for x in range(4, 8):
			b[Vector3i(x, 23, 2)] = CLOTH
	var eyes := injuries.count("silma")
	if eyes > 0:
		for x in range(3, 9):
			if b.has(Vector3i(x, 27, 3)):
				b[Vector3i(x, 27, 3)] = Color("17120f")
		b[Vector3i(7, 26, 2)] = Color("17120f")
		if eyes > 1:
			b[Vector3i(4, 26, 2)] = Color("17120f")
	for i in injuries.count("korva"):
		_paint(b, Vector3i(3 if i == 0 else 8, 25, 5), BLOOD)
	if "palo" in injuries:
		for at: Vector3i in [Vector3i(4, 23, 3), Vector3i(4, 24, 3), Vector3i(4, 25, 3), Vector3i(5, 24, 3), Vector3i(3, 25, 5), Vector3i(4, 22, 4)]:
			_paint(b, at, BURN)
	return b


## Olkavarsi ja kyynärvarsi. state: "" = oma, "kasi_pois" tai "puukasi". order: monesko oma käsi.
static func arm(upper: Dictionary, fore: Dictionary, state: String, order: int, injuries: Array, scars: Array, skin: Color) -> Array:
	var up := upper.duplicate()
	var low := fore.duplicate()
	if state == "kasi_pois":
		for at: Vector3i in up.keys():
			if at.y == -5 or at.y == -4:
				up[at] = CLOTH if at.y == -4 else BLOOD
		return [up, {}]
	if state == "puukasi":
		for at: Vector3i in low.keys():
			low[at] = WOOD.darkened(0.12 * float((at.y + 8) % 3 == 0))
		return [up, low]
	if injuries.count("olka") > order:
		_wrap(up, -2, 2, 0)
	if injuries.count("kasi") > order:
		_wrap(low, -3, 2, 0)
	if injuries.count("kammen") > order:
		low.erase(Vector3i(-1, -7, -1))
		low.erase(Vector3i(0, -7, -1))
		_paint(low, Vector3i(-1, -6, -1), BLOOD)
	elif order == 0 and ("kasi" in scars or "kammen" in scars):
		_paint(low, Vector3i(0, -6, -1), skin.lerp(Color("f4c0b0"), 0.55))
	return [up, low]


static func leg(from: Dictionary, state: String, hurt: bool) -> Dictionary:
	var out := from.duplicate()
	if state == "":
		if hurt:
			_wrap(out, 7, 2, 0)
		return out
	var left := 99
	var right := -99
	for at: Vector3i in from:
		if at.y == 6:
			left = mini(left, at.x)
			right = maxi(right, at.x)
	for at: Vector3i in from:
		if at.y < 6:
			out.erase(at)
		elif at.y < 8:
			out[at] = CLOTH if state == "jalka_pois" else Voxels.LEATHER
	if state == "jalka_pois":
		_paint(out, Vector3i(left + 1, 6, 4), BLOOD)
	else:
		var middle := (left + right) / 2
		Voxels.box(out, Vector3i(middle, 1, 5), Vector3i(1 + int(right - left > 1), 5, 2), WOOD)
		Voxels.box(out, Vector3i(middle, 0, 5), Vector3i(1 + int(right - left > 1), 1, 2), WOOD.darkened(0.4))
	return out


static func _paint(b: Dictionary, at: Vector3i, color: Color) -> void:
	if b.has(at):
		b[at] = color


## Side: vaalea vyöhyke, jonka edessä on veritahra.
static func _wrap(b: Dictionary, y: int, high: int, spot: int) -> void:
	var front := {}
	for at: Vector3i in b.keys():
		if at.y >= y and at.y < y + high:
			b[at] = CLOTH
			front[at.y] = mini(front.get(at.y, 99), at.z)
	for at: Vector3i in b.keys():
		if front.has(at.y) and at.z == front[at.y] and absi(at.x - spot) <= int(at.y == y):
			b[at] = BLOOD
