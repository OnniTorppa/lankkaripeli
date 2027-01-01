extends RefCounted
## Lisää esteiden ja maan koristeiden voxel-malleja. Perusosat ovat tiedostossa voxels.gd.

const Voxels := preload("res://scripts/voxels.gd")
const N := Voxels.N
const KINDS := "oyCOVMDSUJXZwfbsckpvntgN-lrxj"

const WOOD := Color("8a6440")
const DARK := Color("5f4028")
const STONE := Color("8b8078")
const STEEL := Color("8d939c")
const IRON := Color("4a4a50")
const BRASS := Color("d9a83c")


static func _box(v: Dictionary, from: Vector3i, dims: Vector3i, color: Color) -> void:
	Voxels.box(v, from, dims, color)


## links: suunnat, joissa sama este jatkuu. letter: kyltin kirjain, pieni = kyltti katsoo pohjoiseen.
static func build(kind: String, rng: RandomNumberGenerator, letter: String, links: Array) -> Dictionary:
	var v := {}
	match kind:
		"o": _door(v, links)
		"C": _cactus(v, rng)
		"O": _hay(v)
		"y": _sheaf(v)
		"V": _cart(v)
		"M": _mine_cart(v)
		"j":   # vaunujen välinen kytkin
			_box(v, Vector3i(0, 0, 4), Vector3i(12, 3, 4), IRON)
			_box(v, Vector3i(4, 0, 2), Vector3i(4, 6, 8), STEEL.darkened(0.2))
			_box(v, Vector3i(5, 6, 5), Vector3i(2, 5, 2), IRON)
			_box(v, Vector3i(4, 11, 4), Vector3i(4, 1, 4), Color("b8402c"))
		"D": _keg(v)
		"S": _safe(v)
		"U": _dead_tree(v, rng)
		"J": _pine(v, rng)
		"X": _cliff(v, rng, links)
		"Z": _trough(v)
		"w": _sandbags(v, links)
		"f": _rail_fence(v, links)
		"b": _table(v, rng)
		"s": _shelf(v, rng)
		"c": _counter(v, links)
		"k": _bed(v, rng)
		"p": _logs(v)
		"v": _bush(v, rng)
		"n": _well(v)
		"l": _bell(v)
		"r": _bell_rope(v)
		"x": _tower(v)
		"t": _grave(v, rng)
		"g": _sign(v, letter)
		"N": _giant(v)
		"-": _rope_bridge(v, links)
	return v


## Lankkuovi: pystylaudat, vinotuki, saranat ja kahva molemmin puolin.
static func _door(v: Dictionary, links: Array) -> void:
	var along_x: bool = links.is_empty() or links[0].x != 0
	var plank := Color("9a5f34")
	for i in N:
		for y in range(0, 27):
			for d in range(4, 8):
				var face: bool = d in [4, 7]
				var color := plank.darkened(0.22) if i % 3 == 2 else plank.lightened(0.05 * float(i / 3 % 2))
				if face:
					var brace: bool = y in [3, 4, 22, 23] or (y > 4 and y < 22 and absi(i - roundi((y - 4) * 11.0 / 18.0)) <= 1)
					if i == 9 and y in [12, 13]:
						color = BRASS
					elif i < 5 and y in [7, 19]:
						color = IRON
					elif brace:
						color = DARK
					else:
						continue
				v[Vector3i(i, y, d) if along_x else Vector3i(d, y, i)] = color


## Jättipuun runko kerroksen korkuisena.
static func _giant(v: Dictionary) -> void:
	var bark := Color("6a4630")
	for y in 29:
		for x in N:
			for z in N:
				var r := Vector2(x - 5.5, z - 5.5).length()
				if r <= 5.9 and r > 3.6:
					var groove := (x * 3 + z * 5 + absi(hash(Vector2i(x, z))) % 2) % 4 == 0
					v[Vector3i(x, y, z)] = bark.darkened(0.3) if groove else (bark.lightened(0.08) if (y + x) % 7 == 0 else bark)


## Lankkuja köysien varassa. Köydet kulkevat sillan suuntaan.
static func _rope_bridge(v: Dictionary, links: Array) -> void:
	var along_x := links.any(func(d: Vector2i) -> bool: return d.x != 0) or links.is_empty()
	var rope := Color("c8a868")
	for i in N:
		for j in range(1, 11):
			if i % 4 != 3:
				v[Vector3i(i, 1, j) if along_x else Vector3i(j, 1, i)] = WOOD if (i / 4) % 2 == 0 else WOOD.lightened(0.12)
		for j: int in [0, 11]:
			v[Vector3i(i, 1, j) if along_x else Vector3i(j, 1, i)] = rope
			v[Vector3i(i, 9 - (1 if i in [4, 5, 6, 7] else 0), j) if along_x else Vector3i(j, 9 - (1 if i in [4, 5, 6, 7] else 0), i)] = rope
			if i % 6 == 0:
				for y in range(2, 9):
					v[Vector3i(i, y, j) if along_x else Vector3i(j, y, i)] = rope


## Hevonen, pöydällinen papereita tai aarteen paikka: tehtävän kohde kentällä.
static func thing(kind: String) -> Dictionary:
	var v := {}
	match kind:
		"horse":
			var coat := Color("7a4a2c")
			_box(v, Vector3i(3, 9, 0), Vector3i(6, 7, 14), coat)
			for x: int in [3, 7]:
				for z: int in [0, 12]:
					_box(v, Vector3i(x, 0, z), Vector3i(2, 9, 2), coat.darkened(0.2))
					_box(v, Vector3i(x, 0, z), Vector3i(2, 2, 2), IRON)
			_box(v, Vector3i(4, 14, -3), Vector3i(4, 8, 4), coat)
			_box(v, Vector3i(4, 19, -7), Vector3i(4, 4, 6), coat.lightened(0.08))
			_box(v, Vector3i(5, 15, 0), Vector3i(2, 9, 2), Color("2c2018"))
			_box(v, Vector3i(5, 7, 14), Vector3i(2, 8, 2), Color("2c2018"))
			_box(v, Vector3i(3, 16, 5), Vector3i(6, 1, 5), Color("a03a2a"))
			_box(v, Vector3i(4, 17, 6), Vector3i(4, 1, 3), DARK)
		"rider":   # tumma ratsastaja taivasta vasten
			for c: Vector3i in thing("horse"):
				v[c] = Color("0c0a0e")
			for part: Array in [[Vector3i(4, 17, 5), Vector3i(4, 9, 4)], [Vector3i(4, 26, 5), Vector3i(4, 4, 4)], [Vector3i(2, 30, 3), Vector3i(8, 1, 8)], [Vector3i(4, 31, 5), Vector3i(4, 3, 4)], [Vector3i(2, 18, 3), Vector3i(2, 6, 3)], [Vector3i(8, 18, 3), Vector3i(2, 6, 3)]]:
				_box(v, part[0], part[1], Color("0c0a0e"))
		"fish":   # kultakala maljassa
			_box(v, Vector3i(2, 0, 2), Vector3i(8, 6, 8), WOOD)
			_box(v, Vector3i(3, 6, 3), Vector3i(6, 1, 6), Color("8fc4d8"))
			for y in range(7, 12):
				for x in range(3, 9):
					for z in range(3, 9):
						if (x in [3, 8]) != (z in [3, 8]) and (x + z + y) % 3 == 0:
							v[Vector3i(x, y, z)] = Color("bfe4f0")
			_box(v, Vector3i(5, 8, 5), Vector3i(3, 2, 2), Color("ff8a1c"))
			_box(v, Vector3i(4, 8, 5), Vector3i(1, 3, 2), Color("ffb040"))
		"rocker":   # keinutuoli
			_box(v, Vector3i(2, 0, 1), Vector3i(1, 1, 10), DARK)
			_box(v, Vector3i(9, 0, 1), Vector3i(1, 1, 10), DARK)
			for x: int in [2, 9]:
				for z: int in [2, 8]:
					_box(v, Vector3i(x, 1, z), Vector3i(1, 5, 1), DARK)
			_box(v, Vector3i(2, 6, 2), Vector3i(8, 1, 7), WOOD)
			_box(v, Vector3i(2, 7, 2), Vector3i(8, 9, 1), WOOD)
		"flowers":
			for spot: Array in [[2, 3, "e85a7a"], [5, 5, "ffd040"], [8, 3, "f0f0f0"], [4, 8, "f0f0f0"], [7, 8, "e85a7a"], [9, 6, "ffd040"]]:
				_box(v, Vector3i(spot[0], 0, spot[1]), Vector3i(1, 3, 1), Color("4a7a3a"))
				_box(v, Vector3i(spot[0], 3, spot[1]), Vector3i(2, 2, 2), Color(spot[2]))
		"info":
			_box(v, Vector3i(1, 0, 2), Vector3i(10, 9, 8), WOOD)
			_box(v, Vector3i(0, 9, 1), Vector3i(12, 1, 10), DARK)
			_box(v, Vector3i(2, 10, 3), Vector3i(4, 1, 5), Color("f0e4c4"))
			_box(v, Vector3i(6, 10, 4), Vector3i(4, 2, 4), Color("a84030"))
		"treasure":
			_box(v, Vector3i(1, 0, 1), Vector3i(10, 1, 10), Color("6a4a2c"))
			_box(v, Vector3i(3, 1, 3), Vector3i(6, 1, 6), Color("7a5834"))
			for i in 8:
				v[Vector3i(2 + i, 2, 2 + i)] = Color("c83a2a")
				v[Vector3i(9 - i, 2, 2 + i)] = Color("c83a2a")
		"signpost":   # tienviitta: kaksi nuolenmuotoista lautaa
			_box(v, Vector3i(5, 0, 5), Vector3i(2, 24, 2), DARK)
			for board: Array in [[16, 1], [11, -1]]:
				for i in 12:
					var tall := 4 if i < 9 else 4 - (i - 8)
					var x := 5 + (i - 3) * int(board[1])
					_box(v, Vector3i(x, board[0] + (4 - tall) / 2, 7), Vector3i(1, tall, 1), WOOD.lightened(0.12 if (i + board[0]) % 4 else 0.0))
		"gate":   # hautausmaan portti: tolpat, orsi ja risti
			for x: int in [-9, 19]:
				_box(v, Vector3i(x, 0, 5), Vector3i(3, 27, 3), DARK)
				_box(v, Vector3i(x - 1, 0, 4), Vector3i(5, 3, 5), STONE)
			_box(v, Vector3i(-12, 25, 5), Vector3i(37, 3, 3), WOOD)
			_box(v, Vector3i(-3, 20, 6), Vector3i(1, 5, 1), DARK)
			_box(v, Vector3i(15, 20, 6), Vector3i(1, 5, 1), DARK)
			_box(v, Vector3i(-5, 16, 6), Vector3i(23, 5, 1), WOOD.lightened(0.1))
			_box(v, Vector3i(5, 28, 6), Vector3i(3, 11, 1), STONE)
			_box(v, Vector3i(2, 33, 6), Vector3i(9, 3, 1), STONE)
			for x: int in [-1, 6, 13]:   # luut kyltissä
				_box(v, Vector3i(x, 18, 7), Vector3i(3, 1, 1), Color("e8e0c8"))
		"wagon": _cart(v)
		"cow":
			var hide := Color("8a5a3a")
			_box(v, Vector3i(3, 5, 0), Vector3i(6, 7, 12), hide)
			_box(v, Vector3i(3, 8, 3), Vector3i(6, 4, 4), Color("e8dcc4"))
			for x: int in [3, 7]:
				for z: int in [0, 10]:
					_box(v, Vector3i(x, 0, z), Vector3i(2, 5, 2), hide.darkened(0.25))
			_box(v, Vector3i(4, 9, -4), Vector3i(4, 4, 4), hide.lightened(0.1))
			_box(v, Vector3i(4, 9, -5), Vector3i(4, 2, 1), Color("e0b8a0"))
			_box(v, Vector3i(2, 13, -3), Vector3i(8, 1, 1), Color("efe6cc"))
		"gallows":
			_box(v, Vector3i(-2, 0, 5), Vector3i(2, 34, 2), DARK)
			_box(v, Vector3i(-2, 32, 5), Vector3i(10, 2, 2), WOOD)
			_box(v, Vector3i(5, 26, 5), Vector3i(1, 6, 1), Color("d8c8a0"))
			for i in 7:
				_box(v, Vector3i(-1 + i, 25 + i, 5), Vector3i(1, 1, 2), DARK)
		"burn":
			_box(v, Vector3i(3, 0, 3), Vector3i(6, 2, 6), DARK)
			_box(v, Vector3i(4, 2, 4), Vector3i(4, 3, 4), Color("c8a848"))
		"vault": _safe(v)
		"cart": _cart(v)
	return v


static func _cactus(v: Dictionary, rng: RandomNumberGenerator) -> void:
	var green := Color("5c8446")
	var h := rng.randi_range(14, 24)
	_box(v, Vector3i(4, 0, 4), Vector3i(4, h, 4), green)
	var low := rng.randi_range(5, 8)
	_box(v, Vector3i(1, low, 5), Vector3i(3, 2, 2), green)
	_box(v, Vector3i(1, low, 5), Vector3i(2, 7, 2), green)
	if rng.randf() < 0.7:
		_box(v, Vector3i(8, low + 3, 5), Vector3i(3, 2, 2), green)
		_box(v, Vector3i(9, low + 3, 5), Vector3i(2, 6, 2), green)
	for p: Vector3i in v.keys():
		if (p.x + p.z) % 2 == 0:
			v[p] = green.darkened(0.18) if absi(hash(p)) % 7 else Color("e6dcae")
	if rng.randf() < 0.6:
		_box(v, Vector3i(5, h, 5), Vector3i(2, 1, 2), Color("d8607a"))


## Pystyyn sidottu viljalyhde.
static func _sheaf(v: Dictionary) -> void:
	for y in 14:
		var wide := 3.9 - 1.9 * sin(clampf(y / 7.0, 0.0, 1.0) * PI / 2.0) if y <= 6 else 2.0 + (y - 6) * 0.38
		for x in 12:
			for z in 12:
				if Vector2(x - 5.5, z - 5.5).length() <= wide and (y < 12 or (x + z + y) % 2 == 0):
					v[Vector3i(x, y, z)] = Color("8a5f30") if y in [6, 7] else (Color("e9c65a") if y > 9 else Color("cda544")).darkened(absi(hash(Vector2i(x, z))) % 4 * 0.06)


static func _hay(v: Dictionary) -> void:
	for x in range(0, 12):
		for y in 10:
			for z in range(2, 10):
				var shade := absi(hash(Vector3i(x, y / 2, z))) % 4
				v[Vector3i(x, y, z)] = Color("8a5f30") if x in [3, 8] else Color("d8b356").darkened(shade * 0.07)


static func _wheel(v: Dictionary, x: int, cy: int, cz: int, r: int, color: Color) -> void:
	for y in range(-r, r + 1):
		for z in range(-r, r + 1):
			var d := Vector2(y, z).length()
			if d <= r + 0.3 and (d > r - 1.3 or y == 0 or z == 0):
				v[Vector3i(x, cy + y, cz + z)] = color.darkened(0.35) if d > r - 0.7 else color


static func _cart(v: Dictionary) -> void:
	_box(v, Vector3i(2, 5, 0), Vector3i(8, 1, 12), WOOD)
	for x: int in [2, 9]:
		_box(v, Vector3i(x, 6, 0), Vector3i(1, 4, 12), WOOD.lightened(0.12))
	for z: int in [0, 11]:
		_box(v, Vector3i(2, 6, z), Vector3i(8, 4, 1), WOOD.darkened(0.1))
	_box(v, Vector3i(3, 6, 1), Vector3i(4, 5, 5), Color("c8b48a"))
	_box(v, Vector3i(4, 6, 7), Vector3i(4, 3, 3), Color("a3703f"))
	for x: int in [1, 10]:
		_wheel(v, x, 4, 6, 4, DARK)


## Kulkee x-suuntaan: pyörät kiskojen kohdalla z 3 ja 8 (tuft "rail_x"). Allas levenee vasta pyörien yläpuolella, jotta ne näkyvät.
static func _mine_cart(v: Dictionary) -> void:
	var long := {}   # rakennetaan pitkä sivu z-suunnassa ja käännetään lopuksi
	_box(long, Vector3i(4, 2, 0), Vector3i(4, 3, 12), IRON)
	for z: int in [2, 9]:
		for x: int in [3, 8]:
			_wheel(long, x, 2, z, 2, STEEL)
	_box(long, Vector3i(3, 5, 1), Vector3i(6, 1, 10), IRON)
	for z in 12:
		for x: int in [2, 9]:
			_box(long, Vector3i(x, 5, z), Vector3i(1, 5, 1), IRON if z % 5 == 0 else STEEL.darkened(0.3))
		if z in [0, 11]:
			_box(long, Vector3i(2, 5, z), Vector3i(8, 5, 1), STEEL.darkened(0.35))
	for x in range(3, 9):
		for z in range(1, 11):
			var tall := absi(hash(Vector2i(x / 2, z / 2))) % 4
			_box(long, Vector3i(x, 6, z), Vector3i(1, 2 + tall, 1),
					BRASS if absi(hash(Vector2i(x, z))) % 9 == 0 else STONE.darkened(tall * 0.1))
	for p: Vector3i in long:
		v[Vector3i(p.z, p.y, p.x)] = long[p]


static func _keg(v: Dictionary) -> void:
	Voxels.barrel(v)
	for p: Vector3i in v.keys():
		if p.y in [5, 6, 7]:
			v[p] = Color("b8321f")
		elif p.y == 11:
			v[p] = Color("1f1814")
	_box(v, Vector3i(5, 11, 5), Vector3i(1, 3, 1), Color("efe6cf"))


static func _safe(v: Dictionary) -> void:
	var steel := Color("4f5a5e")
	_box(v, Vector3i(1, 1, 1), Vector3i(10, 15, 10), steel)
	for x: int in [1, 9]:
		for z: int in [1, 9]:
			_box(v, Vector3i(x, 0, z), Vector3i(2, 1, 2), IRON)
	for z: int in [0, 11]:   # ovi molemmin puolin, jotta sen näkee joka suunnasta
		_box(v, Vector3i(2, 2, z), Vector3i(8, 13, 1), steel.lightened(0.12))
		_box(v, Vector3i(5, 8, z), Vector3i(3, 1, 1), BRASS)
		_box(v, Vector3i(6, 7, z), Vector3i(1, 3, 1), BRASS)
		_box(v, Vector3i(3, 11, z), Vector3i(1, 2, 1), BRASS.darkened(0.2))


static func _dead_tree(v: Dictionary, rng: RandomNumberGenerator) -> void:
	var bark := Color("8f8070")
	_box(v, Vector3i(3, 0, 3), Vector3i(5, 2, 5), bark.darkened(0.3))
	for y in 26:
		_box(v, Vector3i(4 + int(sin(y * 0.3) * 1.3), y, 4), Vector3i(3, 1, 3), bark.darkened(0.12 * (y % 3)))
	for i in 5:
		var p := Vector3i(5, rng.randi_range(12, 23), 5)
		var way: Vector3i = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK][i % 4]
		for step in rng.randi_range(5, 9):
			p += way
			_box(v, p, Vector3i(1, 2, 1), bark.darkened(0.15))
			if step % 2 == 0:
				p += Vector3i.UP


static func _pine(v: Dictionary, rng: RandomNumberGenerator) -> void:
	var h := rng.randi_range(36, 46)
	_box(v, Vector3i(4, 0, 4), Vector3i(3, h - 4, 3), Color("6a452e"))
	for y in range(9, h):
		var r := (h - y) * 0.2 + float((h - y) % 6) * 0.42
		for x in range(-3, 15):
			for z in range(-3, 15):
				var d := Vector2(x - 5, z - 5).length()
				if d <= r and not v.has(Vector3i(x, y, z)):
					v[Vector3i(x, y, z)] = Color("3f6238").darkened(0.22 if (h - y) % 6 == 5 else 0.1 * (absi(hash(Vector3i(x, y, z))) % 2))


## Kallioseinämä. Vierekkäiset ruudut kasvavat yhteen.
static func _cliff(v: Dictionary, rng: RandomNumberGenerator, links: Array) -> void:
	var strata: Array[Color] = [Color("a8644a"), Color("bf7d57"), Color("94543a"), Color("cf9468")]
	var top := rng.randi_range(24, 31)
	for x in N:
		for z in N:
			var inset := 0
			for side: Array in [[Vector2i.LEFT, x], [Vector2i.RIGHT, 11 - x], [Vector2i.UP, z], [Vector2i.DOWN, 11 - z]]:
				if not side[0] in links and side[1] < 3:
					inset += (3 - side[1]) * 3
			var h := top - inset - absi(hash(Vector2i(x / 3, z / 3 + top))) % 5
			for y in maxi(3, h):
				v[Vector3i(x, y, z)] = strata[(y / 3 + int(x + z > 13)) % 4]


static func _trough(v: Dictionary) -> void:
	_box(v, Vector3i(0, 2, 3), Vector3i(12, 1, 6), DARK)
	for z: int in [3, 8]:
		_box(v, Vector3i(0, 2, z), Vector3i(12, 6, 1), WOOD)
	for x: int in [0, 11]:
		_box(v, Vector3i(x, 0, 3), Vector3i(1, 8, 6), WOOD.darkened(0.2))
	_box(v, Vector3i(1, 6, 4), Vector3i(10, 1, 4), Color("6fa6b0"))


static func _along_z(links: Array) -> bool:
	return (Vector2i.UP in links or Vector2i.DOWN in links) and not (Vector2i.LEFT in links or Vector2i.RIGHT in links)


## Laatikko, jonka pituussuunta on a.
static func _run(v: Dictionary, along_z: bool, a: int, y: int, depth: int, dims: Vector3i, color: Color) -> void:
	if along_z:
		_box(v, Vector3i(depth, y, a), Vector3i(dims.z, dims.y, dims.x), color)
	else:
		_box(v, Vector3i(a, y, depth), dims, color)


static func _sandbags(v: Dictionary, links: Array) -> void:
	var along := _along_z(links)
	for row in 3:
		for a in 12:
			var bag := (a + row * 3) / 6
			for y in 3:
				var color := Color("c2a878").darkened(0.12 * ((bag + row) % 2) + (0.25 if (a + row * 3) % 6 == 0 or y == 0 else 0.0))
				_run(v, along, a, row * 3 + y, 2 + row, Vector3i(1, 1, 8 - row * 2), color)


static func _rail_fence(v: Dictionary, links: Array) -> void:
	var arms := links if not links.is_empty() else [Vector2i.LEFT, Vector2i.RIGHT]
	_box(v, Vector3i(5, 0, 5), Vector3i(2, 12, 2), WOOD.darkened(0.2))
	for y: int in [4, 9]:
		for arm: Vector2i in arms:
			match arm:
				Vector2i.LEFT: _box(v, Vector3i(0, y, 5), Vector3i(5, 2, 1), WOOD)
				Vector2i.RIGHT: _box(v, Vector3i(7, y, 5), Vector3i(5, 2, 1), WOOD)
				Vector2i.UP: _box(v, Vector3i(5, y, 0), Vector3i(1, 2, 5), WOOD)
				Vector2i.DOWN: _box(v, Vector3i(5, y, 7), Vector3i(1, 2, 5), WOOD)


static func _table(v: Dictionary, rng: RandomNumberGenerator) -> void:
	for x in N:
		for z in N:
			if Vector2(x - 5.5, z - 5.5).length() < 5.7:
				_box(v, Vector3i(x, 8, z), Vector3i(1, 1, 1), WOOD.lightened(0.1 if z % 3 else -0.1))
	_box(v, Vector3i(5, 0, 5), Vector3i(2, 8, 2), DARK)
	_box(v, Vector3i(3, 0, 3), Vector3i(6, 1, 6), DARK)
	for i in 3:
		var at := Vector3i(rng.randi_range(2, 8), 9, rng.randi_range(2, 8))
		if i == 0:
			_box(v, at, Vector3i(1, 3, 1), Color("4f7a4a"))                 # pullo
		else:
			v[at] = Color("f2ead0")                                          # pelikortti


static func _shelf(v: Dictionary, rng: RandomNumberGenerator) -> void:
	for y: int in [0, 7, 14, 21]:
		_box(v, Vector3i(0, y, 2), Vector3i(12, 1, 8), WOOD.darkened(0.15))
	for x: int in [0, 11]:
		_box(v, Vector3i(x, 0, 2), Vector3i(1, 22, 8), DARK)
	_box(v, Vector3i(1, 0, 5), Vector3i(10, 22, 1), DARK.darkened(0.2))
	var goods: Array[Color] = [Color("b8432e"), Color("3f6b7a"), Color("d9a83c"), Color("5f7f48"), Color("e0d2b0"), Color("7a4a68")]
	for y: int in [1, 8, 15]:
		for z: int in [2, 7]:
			for x in range(1, 11, 2):
				_box(v, Vector3i(x, y, z), Vector3i(rng.randi_range(1, 2), rng.randi_range(2, 5), 2), goods[rng.randi_range(0, 5)])


static func _counter(v: Dictionary, links: Array) -> void:
	var along := _along_z(links)
	_run(v, along, 0, 0, 3, Vector3i(12, 10, 6), Color("7a4a2c"))
	for a in range(0, 12, 4):
		_run(v, along, a, 1, 2, Vector3i(3, 7, 1), Color("8f5a36"))
	_run(v, along, 0, 10, 2, Vector3i(12, 1, 8), Color("5a3420"))
	_run(v, along, 3, 11, 5, Vector3i(1, 3, 1), Color("4f7a4a"))
	_run(v, along, 7, 11, 4, Vector3i(1, 2, 1), Color("c8d8d8"))


static func _bed(v: Dictionary, rng: RandomNumberGenerator) -> void:
	var cloth: Color = [Color("a8402e"), Color("4a6a80"), Color("6d7f48")][rng.randi_range(0, 2)]
	_box(v, Vector3i(1, 2, 0), Vector3i(10, 2, 12), DARK)
	_box(v, Vector3i(1, 4, 1), Vector3i(10, 2, 11), Color("e8dcc0"))
	_box(v, Vector3i(1, 5, 4), Vector3i(10, 2, 8), cloth)
	_box(v, Vector3i(1, 6, 6), Vector3i(10, 1, 1), cloth.lightened(0.25))
	_box(v, Vector3i(2, 6, 1), Vector3i(8, 1, 2), Color("f6eedc"))
	_box(v, Vector3i(1, 0, 0), Vector3i(10, 11, 1), WOOD)
	for x: int in [1, 10]:
		_box(v, Vector3i(x, 0, 11), Vector3i(1, 6, 1), WOOD)


static func _logs(v: Dictionary) -> void:
	for row in 3:
		for i in 3 - row:
			var center := Vector2(2.0 + row * 2.0 + i * 4.0, 2.0 + row * 3.5)
			for y in range(0, 12):
				for x in N:
					var r := Vector2(x - center.x, y - center.y).length()
					if r <= 2.3:
						for z in N:
							var color := Color("6e4e36").darkened(0.15 * ((x + y) % 2))
							v[Vector3i(x, y, z)] = Color("c79a62") if z in [0, 11] and r < 1.6 else color


static func _bush(v: Dictionary, rng: RandomNumberGenerator) -> void:
	var leaf: Color = [Color("7d8f45"), Color("8f8a4a"), Color("5f7a3c")][rng.randi_range(0, 2)]
	_box(v, Vector3i(5, 0, 5), Vector3i(2, 4, 2), DARK)
	for x in N:
		for z in N:
			for y in range(1, 11):
				var d := Vector3((x - 5.5) / 5.8, (y - 5.0) / 5.0, (z - 5.5) / 5.8).length()
				if d < 1.0 and d > 0.6 and absi(hash(Vector3i(x, y, z))) % 5 > 0:
					v[Vector3i(x, y, z)] = leaf.darkened(0.12 * (absi(hash(Vector3i(z, x, y))) % 3))


static func _well(v: Dictionary) -> void:
	for x in N:
		for z in N:
			var d := Vector2(x - 5.5, z - 5.5).length()
			if d > 3.8 and d < 6.0:
				for y in 9:
					v[Vector3i(x, y, z)] = STONE.darkened(0.12 * (absi(hash(Vector3i(x / 2, y / 2, z / 2))) % 3))
			elif d <= 3.8:
				v[Vector3i(x, 3, z)] = Color("3f6b7a")
	for x: int in [0, 11]:
		_box(v, Vector3i(x, 0, 5), Vector3i(1, 20, 2), WOOD)
	_box(v, Vector3i(0, 17, 5), Vector3i(12, 1, 1), DARK)
	for i in 5:   # harjakatto
		_box(v, Vector3i(-1, 20 + i, 1 + i), Vector3i(14, 1, 10 - i * 2), WOOD.darkened(0.1 * (i % 2)))
	_box(v, Vector3i(5, 10, 5), Vector3i(1, 7, 1), Color("d8c8a0"))
	_box(v, Vector3i(4, 8, 4), Vector3i(3, 3, 3), DARK)


## Leirin hälytyskello puutelineessä. Naru on viereisessä ruudussa.
static func _bell(v: Dictionary) -> void:
	for z: int in [1, 9]:
		_box(v, Vector3i(5, 0, z), Vector3i(2, 21, 2), WOOD)
	_box(v, Vector3i(5, 20, 0), Vector3i(2, 2, 12), DARK)
	_box(v, Vector3i(7, 20, 5), Vector3i(5, 1, 2), WOOD.darkened(0.15))
	var brass := Color("c8963c")
	for part: Array in [[17, 3, 1.6], [14, 3, 2.4], [11, 3, 3.0], [10, 1, 3.7]]:
		for x in N:
			for z in N:
				if Vector2(x - 5.5, z - 5.5).length() <= part[2]:
					for i in part[1]:
						v[Vector3i(x, part[0] + i, z)] = brass if part[0] > 10 else brass.darkened(0.25)
	_box(v, Vector3i(5, 8, 5), Vector3i(2, 2, 2), DARK)


## Vesitorni: neljä jalkaa ruudussa ja niiden päällä leveämpi säiliö.
static func _tower(v: Dictionary) -> void:
	for x: int in [0, 10]:
		for z: int in [0, 10]:
			_box(v, Vector3i(x, 0, z), Vector3i(2, 30, 2), DARK)
	for i in 10:
		for y: int in [2, 16]:
			for z: int in [0, 11]:
				v[Vector3i(1 + i, y + i, z)] = WOOD
				v[Vector3i(z, y + i, 10 - i)] = WOOD
	_box(v, Vector3i(-3, 30, -3), Vector3i(18, 2, 18), WOOD)
	for y in range(32, 56):
		for x in range(-3, 15):
			for z in range(-3, 15):
				var p := Vector2(x - 5.5, z - 5.5)
				var r := 8.6 if y < 48 else 9.4 - (y - 48) * 1.15
				if p.length() > r or (y < 48 and p.length() < r - 1.7) or (y > 48 and p.length() < r - 2.4):
					continue
				var color := WOOD.lightened(0.12) if int((p.angle() + PI) / TAU * 24.0) % 2 == 0 else WOOD
				if y >= 48:
					color = Color("6b4630") if y % 2 == 0 else Color("7a5238")
				elif y in [34, 40, 46]:
					color = IRON
				v[Vector3i(x, y, z)] = color


static func _bell_rope(v: Dictionary) -> void:
	_box(v, Vector3i(0, 20, 5), Vector3i(6, 1, 2), WOOD.darkened(0.15))
	_box(v, Vector3i(5, 5, 5), Vector3i(1, 16, 1), Color("d8c8a0"))
	_box(v, Vector3i(4, 3, 4), Vector3i(3, 3, 3), Color("b83a2a"))


## Palaneen rakennuksen jäänteet: hiiltyneet seinäntyngät, kaatuneet hirret ja tuhkaa. Suorakulmion kulma on nollassa.
static func ruin(plot: Rect2i) -> Dictionary:
	var v := {}
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(plot)
	var coal: Array[Color] = [Color("1c1816"), Color("2a2320"), Color("38302a"), Color("4a3c30")]
	var wide := plot.size * 12
	for x in wide.x:
		for z in wide.y:
			if rng.randf() < 0.5 and absf(sin(x * 0.21) + cos(z * 0.17 + x * 0.06)) < 0.9:
				v[Vector3i(x, 0, z)] = Color("5a5450") if rng.randf() < 0.4 else coal[rng.randi_range(1, 3)]
	for side in 4:
		var length := wide.x if side < 2 else wide.y
		var tall := 6
		for i in range(0, length, 3):
			tall = clampi(tall + rng.randi_range(-4, 4), 1, 15)
			if i < 3 or i > length - 6:
				tall = rng.randi_range(14, 21)
			for a in 3:
				for deep in 3:
					var at: Vector2i = [Vector2i(i + a, 4 + deep), Vector2i(i + a, wide.y - 7 + deep), Vector2i(4 + deep, i + a), Vector2i(wide.x - 7 + deep, i + a)][side]
					if at.x < 4 or at.y < 4 or at.x > wide.x - 5 or at.y > wide.y - 5:
						continue
					for y in tall - (a + deep) % 2:
						v[Vector3i(at.x, y, at.y)] = coal[mini(3, (i / 3 + y / 5) % 3 + int(y < 2))]
	for beam in 5:
		var from := Vector2(rng.randf_range(12, wide.x - 12), rng.randf_range(12, wide.y - 12))
		var way := Vector2.RIGHT.rotated(rng.randf() * TAU)
		for i in rng.randi_range(18, 34):
			var at := Vector2i(from + way * i)
			if at.x > 6 and at.y > 6 and at.x < wide.x - 8 and at.y < wide.y - 8:
				_box(v, Vector3i(at.x, 1 + i / 9, at.y), Vector3i(2, 2, 2), coal[rng.randi_range(0, 2)])
	return v


static func _grave(v: Dictionary, rng: RandomNumberGenerator) -> void:
	_box(v, Vector3i(2, 0, 3), Vector3i(8, 2, 9), Color("8a6440"))
	if rng.randf() < 0.5:
		_box(v, Vector3i(2, 0, 1), Vector3i(8, 9, 2), STONE)
		_box(v, Vector3i(3, 9, 1), Vector3i(6, 2, 2), STONE)
		for y: int in [5, 7]:
			_box(v, Vector3i(4, y, 3), Vector3i(4, 1, 1), STONE.darkened(0.4))
	else:
		_box(v, Vector3i(5, 0, 1), Vector3i(2, 13, 2), WOOD)
		_box(v, Vector3i(2, 8, 1), Vector3i(8, 2, 2), WOOD.lightened(0.1))


## Katon reunalla oleva nimikyltti.
static func _sign(v: Dictionary, letter: String) -> void:
	var north := letter != letter.to_upper()
	var face := 3 if north else 10
	_box(v, Vector3i(0, 0, 4 if north else 8), Vector3i(12, 14, 2), Color("2f4a3e"))
	for y: int in [0, 13]:
		_box(v, Vector3i(0, y, face), Vector3i(12, 1, 1), BRASS)
	var rows: Array = Voxels.LETTERS.get(letter.to_upper(), [])
	for row in rows.size():
		for x in 5:
			if rows[row][x] == "#":
				_box(v, Vector3i(9 - x * 2 if north else 1 + x * 2, 10 - row * 2, face), Vector3i(2, 2, 1), Color("f2e2ba"))


# --- Maan koristeet, ei vaikutusta sääntöihin ---

static func tuft(kind: String, variant: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(kind) + variant
	var v := {}
	match kind:
		"grass", "dry":
			var color := Color("8a9a48") if kind == "grass" else Color("b89a50")
			for i in 6:
				_box(v, Vector3i(rng.randi_range(1, 10), 0, rng.randi_range(1, 10)), Vector3i(1, rng.randi_range(2, 4), 1), color.darkened(rng.randf() * 0.25))
		"flower":
			for i in 4:
				var at := Vector3i(rng.randi_range(1, 10), 0, rng.randi_range(1, 10))
				_box(v, at, Vector3i(1, 2, 1), Color("6d8a40"))
				v[at + Vector3i(0, 2, 0)] = [Color("e8c840"), Color("d86a8a"), Color("f0ead8")][variant % 3]
		"pebble":
			for i in 4:
				_box(v, Vector3i(rng.randi_range(0, 9), 0, rng.randi_range(0, 9)), Vector3i(rng.randi_range(1, 3), 1, rng.randi_range(1, 2)), STONE.darkened(rng.randf() * 0.3))
		"bone":
			var bone := Color("ece2c8")
			_box(v, Vector3i(4, 0, 3), Vector3i(4, 2, 5), bone)
			_box(v, Vector3i(1, 1, 6), Vector3i(10, 1, 1), bone)
			v[Vector3i(1, 2, 6)] = bone
			v[Vector3i(10, 2, 6)] = bone
			for x: int in [4, 7]:
				v[Vector3i(x, 1, 5)] = Color("3a2c20")
		"snow":
			for x in N:
				for z in N:
					if Vector2(x - 5.5, z - 5.5).length() < 3.0 + absi(hash(Vector2i(x / 3 + variant, z / 3))) % 3:
						v[Vector3i(x, 0, z)] = Color("eef2f6")
		"rail_x", "rail_z":
			for a: int in [1, 7]:
				_box(v, Vector3i(a, 0, 1) if kind == "rail_x" else Vector3i(1, 0, a), Vector3i(3, 1, 10) if kind == "rail_x" else Vector3i(10, 1, 3), DARK)
			for side: int in [3, 8]:
				_box(v, Vector3i(0, 1, side) if kind == "rail_x" else Vector3i(side, 1, 0), Vector3i(12, 1, 1) if kind == "rail_x" else Vector3i(1, 1, 12), STEEL)
	return v
