extends RefCounted
## Voxel-mallit. Malli on Dictionary (Vector3i -> Color). Väri, jonka alpha on alle 1, hehkuu.

const Biomes := preload("res://scripts/biomes.gd")
const N := 12              # voxelia per ruutu
const SIZE := 1.0 / N
const WALL_HEIGHT := 27
const COVERED_HEIGHT := 18     # kallion naapuri on aina vähintään näin korkea
const PERSON_SIZE := 0.055
const HIP := 12
const CENTERED := Vector3(-N / 2.0, 0.0, -N / 2.0)

const SIDES: Array[Vector3i] = [
	Vector3i.UP, Vector3i.DOWN, Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK,
]
const LETTERS := {
	"S": ["#####", "#....", "#####", "....#", "#####"],
	"A": [".###.", "#...#", "#####", "#...#", "#...#"],
	"L": ["#....", "#....", "#....", "#....", "#####"],
	"O": ["#####", "#...#", "#...#", "#...#", "#####"],
	"N": ["#...#", "##..#", "#.#.#", "#..##", "#...#"],
	"B": ["####.", "#...#", "####.", "#...#", "####."],
	"K": ["#..#.", "#.#..", "##...", "#.#..", "#..#."],
	"T": ["#####", "..#..", "..#..", "..#..", "..#.."],
	"E": ["#####", "#....", "####.", "#....", "#####"],
	"R": ["####.", "#...#", "####.", "#.#..", "#..#."],
	"H": ["#...#", "#...#", "#####", "#...#", "#...#"],
	"J": ["..###", "...#.", "...#.", "#..#.", ".##.."],
	"I": [".###.", "..#..", "..#..", "..#..", ".###."],
	"G": [".####", "#....", "#..##", "#...#", ".####"],
	"U": ["#...#", "#...#", "#...#", "#...#", ".###."],
	"D": ["####.", "#...#", "#...#", "#...#", "####."],
	"C": [".####", "#....", "#....", "#....", ".####"],
	"M": ["#...#", "##.##", "#.#.#", "#...#", "#...#"],
}
const IRON := Color("4a4a50")
const STEEL := Color("8d939c")
const BRASS := Color("d9a83c")
const LEATHER := Color("5a3520")
const SILVER := Color("e2e6ea")
const GOLD := Color("e0b840")
const BONE := Color("f2ecda")
const LINING := Color("a81e1e")

static var _lit: StandardMaterial3D
static var _glowing: StandardMaterial3D


static func build(voxels: Dictionary, voxel_size := SIZE, offset := CENTERED, grounded := true) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = build_mesh(voxels, voxel_size, offset, [], grounded)
	return node


## Vain näkyvät pinnat piirretään, jotta peli pyörii myös kevyellä näytönohjaimella.
## closed: suunnat, joissa naapuri peittää kyljen. Peitettyjä pintoja ei piirretä.
## grounded: malli on maassa, joten pohjaa ei piirretä. Aseet ja hahmon osat kääntyvät, joten niiden pohja näkyy.
static func build_mesh(voxels: Dictionary, voxel_size := SIZE, offset := CENTERED, closed: Array = [], grounded := true) -> ArrayMesh:
	if DisplayServer.get_name() == "headless":
		return ArrayMesh.new()  # kuvattomat testit nopeutuvat
	var solid := Surface.new()
	var glow := Surface.new()
	for v: Vector3i in voxels:
		var color: Color = voxels[v]
		var surface := solid
		if color.a < 1.0:
			surface = glow
			color.a = 1.0
		else:
			color = _vary(color, v)
		for s in SIDES:
			if voxels.has(v + s) or (grounded and s == Vector3i.DOWN and v.y <= 0):
				continue
			if v.y < COVERED_HEIGHT and s in closed and ((v + s).x in [-1, N] or (v + s).z in [-1, N]):
				continue
			surface.add_face(Vector3(v) + offset, Vector3(s), color, voxel_size)
	var mesh := ArrayMesh.new()
	solid.commit(mesh, lit_material())
	glow.commit(mesh, glow_material())
	return mesh


## Varjoa varten: samat ääriviivat, mutta vierekkäiset pinnat on yhdistetty suuriksi suorakaiteiksi. Kolmioiden kärjet.
static func shade_faces(voxels: Dictionary) -> PackedVector3Array:
	var out := PackedVector3Array()
	for s in SIDES:
		var along := Vector3i(1, 0, 0) if s.x == 0 else Vector3i(0, 0, 1)
		var up := Vector3i(0, 1, 0) if s.y == 0 else Vector3i(0, 0, 1)
		var runs := {}
		for v: Vector3i in voxels:
			if voxels.has(v + s) or (voxels.has(v - along) and not voxels.has(v - along + s)):
				continue
			var length := 1
			while voxels.has(v + along * length) and not voxels.has(v + along * length + s):
				length += 1
			runs[v] = length
		for v: Vector3i in runs:
			var length: int = runs[v]
			if runs.get(v - up, 0) == length:
				continue
			var rows := 1
			while runs.get(v + up * rows, 0) == length:
				rows += 1
			var a := (Vector3(v) + CENTERED + Vector3(maxi(s.x, 0), maxi(s.y, 0), maxi(s.z, 0))) * SIZE
			var u := Vector3(along) * length * SIZE
			var w := Vector3(up) * rows * SIZE
			var corners: Array[Vector3] = [a, a + u, a + u + w, a + w]
			if u.cross(w).dot(Vector3(s)) > 0.0:
				corners = [a, a + w, a + u + w, a + u]
			for i: int in [0, 1, 2, 0, 2, 3]:
				out.append(corners[i])
	return out


static func lit_material() -> StandardMaterial3D:
	if _lit == null:
		_lit = StandardMaterial3D.new()
		_lit.vertex_color_use_as_albedo = true
		_lit.vertex_color_is_srgb = true
		_lit.roughness = 1.0
		_lit.metallic_specular = 0.0
		_lit.specular_mode = BaseMaterial3D.SPECULAR_DISABLED
		# Pinnat ovat pieniä, joten valon voi laskea kärjissä: paljon kevyempi piirtää.
		_lit.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	return _lit


static func glow_material() -> StandardMaterial3D:
	if _glowing == null:
		_glowing = StandardMaterial3D.new()
		_glowing.vertex_color_use_as_albedo = true
		_glowing.vertex_color_is_srgb = true
		_glowing.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return _glowing


## Kerää neliöpintoja yhdeksi meshiksi.
class Surface:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var colors := PackedColorArray()
	var indices := PackedInt32Array()

	func add_face(corner: Vector3, n: Vector3, color: Color, scale: float) -> void:
		var u := Vector3(n.y, n.z, n.x).abs()
		var w := n.cross(u)
		var center := corner + Vector3.ONE * 0.5 + n * 0.5
		var first := vertices.size()
		vertices.append((center + (-u - w) * 0.5) * scale)
		vertices.append((center + (u - w) * 0.5) * scale)
		vertices.append((center + (u + w) * 0.5) * scale)
		vertices.append((center + (-u + w) * 0.5) * scale)
		for i in 4:
			normals.append(n)
			colors.append(color)
		for i: int in [0, 2, 1, 0, 3, 2]:
			indices.append(first + i)

	func commit(mesh: ArrayMesh, material: Material) -> void:
		if vertices.is_empty():
			return
		var arrays := []
		arrays.resize(Mesh.ARRAY_MAX)
		arrays[Mesh.ARRAY_VERTEX] = vertices
		arrays[Mesh.ARRAY_NORMAL] = normals
		arrays[Mesh.ARRAY_COLOR] = colors
		arrays[Mesh.ARRAY_INDEX] = indices
		mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
		mesh.surface_set_material(mesh.get_surface_count() - 1, material)


# --- Esteet ---

## links: suunnat (Vector2i), joissa on toinen seinä tai ikkuna.
static func prop(kind: String, cell: Vector3i, letter := "", links: Array = [], tone := 0) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(cell)
	var v := {}
	match kind:
		"W": _wall(v, cell, letter, links, false, tone)
		"I": _wall(v, cell, "", links, true, tone)
		"B":
			if rng.randf() < 0.65:
				_crate(v, rng)
			else:
				barrel(v)
		"K": _post(v)
		"=": _floor_tile(v, cell, tone)
		"_": _hill(v, rng, tone, true)
		"^": _hill(v, rng, tone, false)
		"A": _tent(v, links)
		"Y": _stakes(v, links, rng)
		"R": _rock(v, rng)
		"T": _tree(v, rng)
		"T_half", "L":  # kaatunut runko
			var bark := Color("6e4e36")
			for x in 12:
				for y in 9:
					for z in range(1, 11):
						var r := Vector2(y - 4.0, z - 5.5).length()
						if r <= 4.6:
							var end := x in [0, 11]
							v[Vector3i(x, y, z)] = (Color("c79a62") if int(r) % 2 == 0 else Color("a87d4c")) \
									if end and r < 3.8 else (bark.darkened(0.25) if (z + y) % 3 == 0 else bark)
	return v


## Lautaseinä: 4 voxelia paksu, limittäiset laudat, naulat, kulmatolpat ja kivijalka.
static func _wall(v: Dictionary, cell: Vector3i, letter: String, links: Array, window: bool, tone: int) -> void:
	var arms := links.duplicate()
	if arms.is_empty():
		arms = [Vector2i.LEFT, Vector2i.RIGHT]
	elif arms.size() == 1:
		arms.append(-arms[0])  # seinän pää jatkuu ruudun reunaan
	var along_x: bool = Vector2i.LEFT in arms and Vector2i.RIGHT in arms
	var along_z: bool = Vector2i.UP in arms and Vector2i.DOWN in arms
	var corner := not (along_x or along_z)
	var core := {}
	for x in N:
		for z in N:
			var in_x := x >= 4 and x < 8
			var in_z := z >= 4 and z < 8
			if (in_x and in_z) or (in_z and x < 4 and Vector2i.LEFT in arms) \
					or (in_z and x >= 8 and Vector2i.RIGHT in arms) \
					or (in_x and z < 4 and Vector2i.UP in arms) or (in_x and z >= 8 and Vector2i.DOWN in arms):
				core[Vector2i(x, z)] = true
	var edge := {}
	for c: Vector2i in core:
		for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			var e := c + d
			if not core.has(e) and e.x >= 0 and e.y >= 0 and e.x < N and e.y < N:
				edge[e] = true

	# Punaruskea, harmaantunut ja tumma lauta
	var base: Color = [Color("9c5f3c"), Color("9a8467"), Color("80603f"), Color("b09a72"), Color("6f7d78"), Color("8a4438")][tone]
	var beam := base.darkened(0.42)
	for y in WALL_HEIGHT:
		var plank := y / 3
		var row := y % 3
		for ring in 2:
			var outer := ring == 1
			if outer and not (row == 0 or y < 2 or y >= 24):
				continue
			for c: Vector2i in (edge if outer else core):
				var along := c.x if along_x or (corner and c.y >= 3 and c.y < 9) else c.y
				var world := along + (cell.x if along_x else cell.y) * N
				var board := hash(Vector3i((world + plank * 7) / 17, plank, cell.y if along_x else cell.x + 50))
				var color := base.lightened(0.16) if absi(board) % 3 == 0 else (base.darkened(0.14) if absi(board) % 3 == 1 else base)
				if y < 2:
					color = Color("8b8078") if absi(hash(Vector2i(world / 4, y))) % 2 == 0 else Color("756b66")
				elif y >= 24:
					color = beam
				elif corner and c.x >= 3 and c.x < 9 and c.y >= 3 and c.y < 9:
					color = beam.lightened(0.12)
				elif row == 2:
					color = color.darkened(0.3)          # varjo laudan limityksen alla
				elif posmod(world + plank * 7, 17) == 0:
					color = color.darkened(0.38)         # lautojen sauma
				elif row == 1 and posmod(world + plank * 7, 17) in [2, 15]:
					color = IRON                          # naula
				v[Vector3i(c.x, y, c.y)] = color

	if window:
		_cut_window(v, along_z and not along_x)
	if letter != "":
		box(v, Vector3i(0, 11, 8), Vector3i(N, 13, 2), Color("2f4a3e"))
		box(v, Vector3i(0, 11, 9), Vector3i(N, 1, 1), BRASS)
		box(v, Vector3i(0, 23, 9), Vector3i(N, 1, 1), BRASS)
		var rows: Array = LETTERS[letter]
		for row in 5:
			for x in 5:
				if rows[row][x] == "#":
					box(v, Vector3i(1 + x * 2, 20 - row * 2, 10), Vector3i(2, 2, 1), Color("f2e2ba"))


## Puoliksi nostettu ikkuna: alaosa on auki, joten siitä voi ampua läpi.
static func _cut_window(v: Dictionary, along_z: bool) -> void:
	var frame := Color("e6d8b8")
	for a in N:
		for y in range(9, 23):
			for depth in range(3, 9):
				var at := Vector3i(depth, y, a) if along_z else Vector3i(a, y, depth)
				var border := a in [1, 10] or y in [9, 22]
				if a in [0, 11]:
					continue
				v.erase(at)
				if border:
					v[at] = frame
				elif depth == 5 and y >= 16:
					# Yläpuite: ruudut ja ristikko
					v[at] = frame if y in [16, 19] or a in [5, 6] else Color("9cc4cc")


static func _post(v: Dictionary) -> void:
	var wood := Color("7d5535")
	box(v, Vector3i(4, 0, 4), Vector3i(4, 27, 4), wood)
	box(v, Vector3i(3, 0, 3), Vector3i(6, 2, 6), Color("756b66"))
	for i in 4:  # vinotuet lattian alla
		box(v, Vector3i(3 - i, 22 + i, 5), Vector3i(1, 2, 2), wood.darkened(0.2))
		box(v, Vector3i(8 + i, 22 + i, 5), Vector3i(1, 2, 2), wood.darkened(0.2))
		box(v, Vector3i(5, 22 + i, 3 - i), Vector3i(2, 2, 1), wood.darkened(0.2))
		box(v, Vector3i(5, 22 + i, 8 + i), Vector3i(2, 2, 1), wood.darkened(0.2))
	box(v, Vector3i(3, 12, 3), Vector3i(6, 1, 6), IRON)


static func _floor_tile(v: Dictionary, cell: Vector3i, tone: int) -> void:
	var base: Color = [Color("a8794c"), Color("a08c70"), Color("937048"), Color("a98f62"), Color("7f7a6c"), Color("8a5f48")][tone]
	for x in N:
		for z in N:
			var board := (z + cell.y * N) / 4
			var along := x + cell.x * N + board * 7
			var shade := absi(hash(Vector2i(along / 20, board))) % 3
			var color := base.lightened(0.1) if shade == 0 else (base.darkened(0.1) if shade == 1 else base)
			if z % 4 == 0 or along % 20 == 0:
				color = base.darkened(0.4)
			elif along % 20 in [2, 18] and z % 4 == 2:
				color = IRON
			v[Vector3i(x, 1, z)] = color
			v[Vector3i(x, 0, z)] = base.darkened(0.45)


## Tikkaat ruudun -Z-reunalla.
## Kivistä ladotut jyrkät portaat kukkulan kylkeen, samassa asennossa kuin tikkaat.
static func stone_steps() -> Dictionary:
	var v := {}
	for i in 7:
		var high := 29 - i * 4
		box(v, Vector3i(1 + i % 2, maxi(0, high - 8), 0), Vector3i(9, mini(8, high), 1 + i / 2), Color("8f8b82").darkened(0.05 * (i % 3)))
	return v


## Maata: kyljissä kerrokset, laella sama pinta kuin kentän maassa. tone = maaston numero.
static func _hill(v: Dictionary, rng: RandomNumberGenerator, tone: int, top: bool) -> void:
	var biome: Dictionary = Biomes.ALL.values()[tone]
	for x in N:
		for z in N:
			if top:
				for y in 2:
					v[Vector3i(x, y, z)] = (biome["low"] as Color).lerp(biome["high"], rng.randf() * 0.6 + 0.2).darkened(0.1)
			elif x in [0, N - 1] or z in [0, N - 1]:
				for y in 27:
					v[Vector3i(x, y, z)] = (biome["strata"][(y / 5) % 4] as Color).darkened(rng.randf() * 0.14)


static func ladder() -> Dictionary:
	var v := {}
	var wood := Color("c09058")
	for x: int in [2, 9]:
		box(v, Vector3i(x, 0, 0), Vector3i(1, 32, 2), wood)
	for y in range(3, 31, 4):
		box(v, Vector3i(3, y, 0), Vector3i(6, 1, 1), wood.lightened(0.15))
	return v


## Kaksi ruutua leveä harjateltta. Harja on puoliskojen välissä, suuaukko on +Z-päässä.
static func _tent(v: Dictionary, links: Array) -> void:
	var canvas := Color("ddcda6")
	for x in N:
		var k := mini(x, 11 - x) * 2 if not (Vector2i.LEFT in links or Vector2i.RIGHT in links) \
				else (x if Vector2i.RIGHT in links else 11 - x)
		var top := 2 + int(k * 1.8)
		for z in N:
			var back := z == 0 and not Vector2i.UP in links
			var front := z == 11 and not Vector2i.DOWN in links
			var flap := front and k > 6 and k <= 8
			for y in range(0 if (back or front) else maxi(0, top - 3), top + 1):
				var color := canvas.darkened(0.14) if z % 6 == 5 else canvas
				if y < 2:
					color = canvas.darkened(0.35)                             # likainen helma
				elif y >= top - 1 and z % 6 == 2:
					color = canvas.darkened(0.25)                             # sauma
				if front and k > 8 and y < top - 3:
					color = Color("3a2c20")                                   # pimeä suuaukko
				elif flap:
					color = canvas.lightened(0.2)
				v[Vector3i(x, y, z)] = color
			if k >= 10:
				v[Vector3i(x, top + 1, z)] = Color("7a5536")                 # harjaparru


## Teroitetut paalut ja side niiden ympärillä.
static func _stakes(v: Dictionary, links: Array, rng: RandomNumberGenerator) -> void:
	var along_z := (Vector2i.UP in links or Vector2i.DOWN in links) \
			and not (Vector2i.LEFT in links or Vector2i.RIGHT in links)
	var wood := Color("8a6440")
	for i in 4:
		var h := rng.randi_range(9, 12)
		var shade := wood.darkened(rng.randf() * 0.25)
		for y in h + 2:
			for a in 3:
				for depth in range(4, 7):
					if (y >= h and a != 1) or (y == h + 1 and depth != 5):
						continue
					var color := shade.lightened(0.3) if y >= h - 1 else (shade.darkened(0.2) if a == 2 else shade)
					var at := i * 3 + a
					v[Vector3i(depth, y, at) if along_z else Vector3i(at, y, depth)] = color
	for a in N:
		for y: int in [4, 5]:
			for depth: int in [3, 7]:
				v[Vector3i(depth, y, a) if along_z else Vector3i(a, y, depth)] = Color("c8a878") if a % 3 == 0 else wood.darkened(0.35)


static func _crate(v: Dictionary, rng: RandomNumberGenerator) -> void:
	var wood := Color("b98a52") if rng.randf() < 0.6 else Color("a3703f")
	for x in range(1, 11):
		for y in 10:
			for z in range(1, 11):
				var sides := int(x in [1, 10]) + int(y in [0, 9]) + int(z in [1, 10])
				if sides == 0:
					v[Vector3i(x, y, z)] = wood.darkened(0.3)
					continue
				var a := z if x in [1, 10] else x
				var b := z if y in [0, 9] else y + 1
				var color := wood if (b / 2) % 2 == 0 else wood.darkened(0.12)
				var frame := a in [1, 2, 9, 10] or b in [1, 2, 9, 10]
				if frame:
					color = wood.darkened(0.32)
					if a in [2, 9] and b in [2, 9]:
						color = IRON
				elif a == b or a == b + 1:
					color = wood.darkened(0.25)            # vinotuki
				v[Vector3i(x, y, z)] = color


static func barrel(v: Dictionary, base := Vector3i.ZERO) -> void:
	for y in 12:
		var radius := 4.3 if y in [0, 1, 10, 11] else 5.0
		for x in N:
			for z in N:
				var p := Vector2(x - 5.5, z - 5.5)
				if p.length() > radius or (y == 11 and p.length() < radius - 1.2):
					continue
				var stave := int((p.angle() + PI) / TAU * 14.0)
				var color := Color("8a5a34") if stave % 2 == 0 else Color("7a4d2c")
				if y in [2, 9]:
					color = IRON
				elif y == 10 and p.length() < radius - 1.2:
					color = Color("a87848")
				v[base + Vector3i(x, y, z)] = color


static func _rock(v: Dictionary, rng: RandomNumberGenerator) -> void:
	var strata: Array[Color] = [Color("b5764f"), Color("c98d62"), Color("9d6040"), Color("d3a077")]
	var h := rng.randi_range(9, 13)
	var lean := rng.randf_range(-0.12, 0.12)
	for x in N:
		for z in N:
			for y in h:
				var p := Vector3((x - 5.5 - lean * y) / 6.4, float(y) / h, (z - 5.5) / 6.2)
				if p.length() < 1.0 + rng.randf_range(-0.07, 0.03):
					v[Vector3i(x, y, z)] = strata[(y + int(x > 6)) / 2 % 4]


## Aavikon mesquite: kiemurainen runko ja harva vihreä latvus.
static func _tree(v: Dictionary, rng: RandomNumberGenerator) -> void:
	var bark := Color("6e4e36")
	var ways: Array[Vector3i] = [Vector3i.LEFT, Vector3i.RIGHT, Vector3i.FORWARD, Vector3i.BACK]
	box(v, Vector3i(3, 0, 3), Vector3i(6, 2, 6), bark.darkened(0.2))
	for y in 28:
		var bend := int(round(sin(y * 0.25) * 1.2))
		box(v, Vector3i(4 + bend, y, 4), Vector3i(3, 1, 3), bark.darkened(0.15) if y % 4 == 0 else bark)
	for i in 7:
		var p := Vector3i(5, 14 + i * 2, 5)
		var way := ways[(i + rng.randi_range(0, 1)) % 4]
		for step in rng.randi_range(5, 9):
			p += way
			box(v, p, Vector3i(1, 2, 1), bark)
			if step % 2 == 1:
				p += Vector3i.UP
		for leaf in 75:
			var q := p + Vector3i(rng.randi_range(-4, 4), rng.randi_range(-1, 3), rng.randi_range(-4, 4))
			if not v.has(q) and Vector3(q - p).length() < 4.6:
				v[q] = [Color("7d8f45"), Color("6a7d3a"), Color("98a355")][rng.randi_range(0, 2)]


# --- Hahmot ---

## Hahmo katsoo suuntaan -Z. Jalat ja aseet ovat erikseen, jotta ne voi liikuttaa ja vaihtaa.
## look: värit coat, vest, shirt, trousers, hat, scarf ja hair sekä mask ja woman. Muut ovat valinnaisia (looks.gd):
## skin, face, build, hair_style, beard, beard_color, hat_style, top, legs, scarf_on.
static func person(look: Dictionary) -> Dictionary:
	var skin: Color = look.get("skin", Color("d9a077"))
	var woman: bool = look.get("woman", false)
	var mask: bool = look.get("mask", false)
	var top: String = look.get("top", "takki")
	var coat: Color = look["coat"]
	var seam := coat.darkened(0.25)
	var vest: Color = look["vest"]
	var scarf: Color = look["scarf"]
	var build: String = look.get("build", "medium")
	var large := build == "large"
	var left: int = {"thin": 4, "large": 2}.get(build, 3)              # vartalon vasen reuna
	var wide := 12 - 2 * left
	var deep: int = {"thin": 3, "large": 5}.get(build, 4)
	var back := 4 + deep                                               # ensimmäinen tyhjä voxeli selän takana
	var belly := 3 if large else 4                                     # liivin etupinta vatsan kohdalla
	var b := {}

	# Takki, liivi ja paita
	box(b, Vector3i(left, 13, 4), Vector3i(wide, 9, deep), vest if top == "liivi" else coat)
	if top == "nahka":
		box(b, Vector3i(left, 13, 4), Vector3i(wide, 1, deep), seam)
	box(b, Vector3i(left + 1, 13, 4), Vector3i(wide - 2, 9, 1), vest)
	box(b, Vector3i(5, 17, 4), Vector3i(2, 5, 1), look["shirt"])
	if large:
		box(b, Vector3i(left + 1, 13, 3), Vector3i(wide - 2, 4, 1), vest)
	for y: int in [14, 16]:
		b[Vector3i(5, y, belly)] = BRASS                                 # liivin napit
	b[Vector3i(left + 1, 15, belly)] = BRASS                           # kellonketju
	if top in ["takki", "nahka"]:
		for y in range(18, 22):
			var inward := int(y >= 20 and build != "thin")
			b[Vector3i(left + inward, y, 3)] = seam                        # takin kaulus
			b[Vector3i(left + wide - 1 - inward, y, 3)] = seam
		box(b, Vector3i(5, 13, back), Vector3i(1, 8, 1), seam)           # selän sauma
	if look.get("legs", "") == "hame":
		box(b, Vector3i(left, 8, 3), Vector3i(wide, 4, 6), look["trousers"])

	# Vyö, solki, panokset ja kotelo
	box(b, Vector3i(left, 12, 4), Vector3i(wide, 1, deep), LEATHER)
	for x: int in [left, left + wide - 1]:
		b[Vector3i(x, 12, 3)] = BRASS.darkened(0.15)
	box(b, Vector3i(5, 12, 3), Vector3i(2, 1, 1), BRASS)
	for x: int in [3, 5, 7]:
		if x >= left:
			b[Vector3i(x, 12, back)] = BRASS.darkened(0.15)
	box(b, Vector3i(left + wide, 7, 5), Vector3i(1, 6, 2), LEATHER)
	box(b, Vector3i(left + wide, 12, 5), Vector3i(1, 1, 3), LEATHER.lightened(0.15))
	if top == "poncho":
		for x in range(left, left + wide):
			for y in range(11 if absf(x - 5.5) < 2.0 else 12, 22):
				var shade := vest if y in [14, 15] else (seam if y == 17 else coat)
				var front := 3 - int(large and y < 17)
				b[Vector3i(x, y, front)] = shade
				b[Vector3i(x, y, back)] = shade

	if look.get("bag", false):   # puoskarin valkoinen laukku selässä
		box(b, Vector3i(3, 12, back), Vector3i(6, 7, 2), Color("f2eee4"))
		box(b, Vector3i(5, 13, back + 2), Vector3i(2, 5, 1), Color("c83a2a"))
		box(b, Vector3i(4, 15, back + 2), Vector3i(4, 1, 1), Color("c83a2a"))

	# Käsivarret: nivel on origossa ja käsi osoittaa alas
	var sleeve: Color = look["shirt"] if top in ["liivi", "poncho"] else coat
	var upper := {}
	box(upper, Vector3i(-1, -5, -1), Vector3i(2, 6, 2 if build == "thin" else 3), coat if top == "poncho" else sleeve)
	if top == "poncho":
		box(upper, Vector3i(-1, -4, -1), Vector3i(2, 1, 2 if build == "thin" else 3), vest)
	var fore := {}
	box(fore, Vector3i(-1, -4, -1), Vector3i(2, 5, 2), sleeve)
	box(fore, Vector3i(-1, -5, -1), Vector3i(2, 1, 2), sleeve.darkened(0.25))
	box(fore, Vector3i(-1, -7, -1), Vector3i(2, 2, 2), skin)

	# Huivi ja pää
	if look.get("scarf_on", true):
		box(b, Vector3i(4, 21, 3), Vector3i(4, 2, 5), scarf)
		box(b, Vector3i(5, 19, 3), Vector3i(2, 2, 1), scarf.darkened(0.12))
		box(b, Vector3i(5, 19, back), Vector3i(2, 3, 1), scarf.darkened(0.12))
	else:
		box(b, Vector3i(4, 21, 4), Vector3i(4, 2, 3), skin.darkened(0.1))
	_head(b, look, skin, woman, mask, back)
	_hat(b, look.get("hat_style", "lieri"), look["hat"], GOLD if look.get("stage", -1) >= 3 else scarf.darkened(0.25))

	var stage: int = look.get("stage", -1)
	if stage >= 0:
		_flair(b, look, left, wide, back, belly)
	if stage >= 2:
		box(fore, Vector3i(-1, -5, -1), Vector3i(2, 1, 2), GOLD)
	var legs: String = look.get("legs", "farkut")
	var sides: Array = []
	for x: int in [left, 6]:
		var leg := _leg(x, look["trousers"], legs, wide / 2, build)
		if top == "takki":
			_tail(leg, x, wide / 2, maxi(back, 9) if legs == "hame" else back, coat, stage)
		if "kannukset" in look.get("flair", []):
			box(leg, Vector3i(x, 2, 2), Vector3i(wide / 2, 1, 1), SILVER)
			for at: Vector2i in [Vector2i(1, 8), Vector2i(1, 9), Vector2i(0, 10), Vector2i(1, 10), Vector2i(2, 10), Vector2i(1, 11)]:
				leg[Vector3i(x + 1, at.x, at.y)] = SILVER
		sides.append(leg)
	return {
		"body": b, "left": sides[0], "right": sides[1],
		"arm_upper": upper, "arm_fore": fore, "girth": Vector2(3 - left, deep - 4),
		"guns": guns(),
	}


## Kasvot, hiukset ja parta.
static func _head(b: Dictionary, look: Dictionary, skin: Color, woman: bool, mask: bool, back: int) -> void:
	var hair: Color = look["hair"]
	var style: String = look.get("hair_style", "pitka" if woman else "lyhyt")
	var bald := style == "kalju"
	box(b, Vector3i(4, 23, 3), Vector3i(4, 7, 5), skin)
	box(b, Vector3i(4, 23, 8), Vector3i(4, 6, 1), skin if bald else hair)
	for x: int in [3, 8]:
		if not bald:
			box(b, Vector3i(x, 25, 5), Vector3i(1, 4, 3), hair)
		b[Vector3i(x, 25, 5)] = skin                                    # korva
	for x: int in [4, 7]:
		b[Vector3i(x, 26, 3)] = Color("1e1612")
		b[Vector3i(x, 27, 3)] = hair
	if mask:
		var scarf: Color = look["scarf"]
		box(b, Vector3i(4, 22, 2), Vector3i(4, 4, 1), scarf)
		for x: int in [4, 6]:
			b[Vector3i(x, 23, 2)] = scarf.lightened(0.3)                  # huivin kuviointi
	else:
		_face(b, look, skin, woman)
	# Pään alapuolella hiukset jatkuvat selkään asti, ettei väliin jää aukkoa.
	var hang: Vector3i = {"pitka": Vector3i(4, 17, 4), "olka": Vector3i(4, 21, 4), "ponnari": Vector3i(5, 18, 2), "letti": Vector3i(5, 14, 2)}.get(style, Vector3i.ZERO)
	if hang != Vector3i.ZERO:
		box(b, Vector3i(hang.x, 22, 8), Vector3i(hang.z, 1, 1), hair)
		if back < 9:
			box(b, Vector3i(hang.x, hang.y, back), Vector3i(hang.z, 23 - hang.y, 9 - back), hair)
	match style:
		"pitka":
			for x: int in [3, 8]:
				box(b, Vector3i(x, 20, 5), Vector3i(1, 6, 3), hair)
			box(b, Vector3i(4, 17, 9), Vector3i(4, 12, 1), hair)
			box(b, Vector3i(5, 14, mini(back, 9)), Vector3i(2, 3, maxi(1, 10 - back)), hair.darkened(0.15))
		"olka":
			for x: int in [3, 8]:
				box(b, Vector3i(x, 21, 5), Vector3i(1, 5, 3), hair)
			box(b, Vector3i(4, 21, 9), Vector3i(4, 8, 1), hair)
		"jakaus":   # toinen puoli on pidempi
			box(b, Vector3i(8, 25, 4), Vector3i(1, 4, 1), hair)
			box(b, Vector3i(7, 28, 2), Vector3i(1, 1, 1), hair)
			box(b, Vector3i(3, 27, 4), Vector3i(1, 2, 1), hair)
		"ponnari":
			box(b, Vector3i(5, 25, 9), Vector3i(2, 2, 1), LEATHER)
			box(b, Vector3i(5, 18, 9), Vector3i(2, 7, 1), hair)
			box(b, Vector3i(5, 17, 9), Vector3i(1, 1, 1), hair.darkened(0.15))
		"letti":
			for y in range(14, 27):
				box(b, Vector3i(5 if y % 3 else 4, y, 9), Vector3i(2 if y % 3 else 4, 1, 1), hair if y % 3 else hair.darkened(0.2))
			box(b, Vector3i(5, 13, 9), Vector3i(2, 1, 1), Color("b83a2a"))
		"nuttura":
			box(b, Vector3i(4, 25, 9), Vector3i(4, 3, 1), hair)
			box(b, Vector3i(5, 24, 9), Vector3i(2, 5, 1), hair)
			box(b, Vector3i(5, 25, 10), Vector3i(2, 3, 1), hair.darkened(0.12))
	if woman and style == "lyhyt":
		for x: int in [3, 8]:
			box(b, Vector3i(x, 24, 6), Vector3i(1, 1, 2), hair)
	if look.get("hat_style", "") == "ei" and not bald:   # päälaki peittyy hiuksilla vain ilman hattua
		box(b, Vector3i(4, 30, 3), Vector3i(4, 1, 6), hair)
		box(b, Vector3i(4, 29, 8), Vector3i(4, 1, 1), hair)
		box(b, Vector3i(4, 29, 2), Vector3i(4, 1, 1), hair)
		for x: int in [3, 8]:
			box(b, Vector3i(x, 29, 3), Vector3i(1, 1, 6), hair)
		if style == "jakaus":
			b[Vector3i(5, 30, 3)] = skin.darkened(0.1)
			b[Vector3i(5, 30, 4)] = skin.darkened(0.1)


static func _face(b: Dictionary, look: Dictionary, skin: Color, woman: bool) -> void:
	var hair: Color = look["hair"]
	match look.get("face", ""):
		"kulmat":   # kulmat laskevat keskelle
			for x: int in [4, 7]:
				b[Vector3i(x, 27, 3)] = skin
				b[Vector3i(x, 28, 3)] = hair
			box(b, Vector3i(5, 27, 3), Vector3i(2, 1, 1), hair)
		"arpi":
			for y: int in [24, 25, 27, 28]:
				b[Vector3i(7, y, 3)] = skin.lerp(Color("f0b0a0"), 0.65)
		"pisamat":
			for x: int in [4, 7]:
				b[Vector3i(x, 25, 3)] = skin.lerp(Color("8a4020"), 0.4)
	box(b, Vector3i(5, 25, 2), Vector3i(2, 1, 1), skin.darkened(0.1))
	if woman:
		box(b, Vector3i(5, 24, 3), Vector3i(2, 1, 1), Color("a8443c"))    # huulet
	else:
		_beard(b, look.get("beard", "viikset"), look.get("beard_color", hair), skin)


static func _beard(b: Dictionary, kind: String, color: Color, skin: Color) -> void:
	if kind == "ei":
		return
	if kind == "sanki":
		var shade := skin.lerp(color, 0.4)
		box(b, Vector3i(4, 23, 3), Vector3i(4, 2, 1), shade)
		for x: int in [4, 7]:
			box(b, Vector3i(x, 23, 3), Vector3i(1, 2, 4), shade)
		return
	box(b, Vector3i(4, 24, 2), Vector3i(4, 1, 1), color)               # viikset
	match kind:
		"viikset":
			b[Vector3i(4, 23, 2)] = color
			b[Vector3i(7, 23, 2)] = color
		"pukki":
			box(b, Vector3i(5, 21, 2), Vector3i(2, 3, 1), color)
		"taysi", "pitka":
			box(b, Vector3i(4, 22, 2), Vector3i(4, 2, 1), color)
			b[Vector3i(5, 23, 2)] = Color("8a4a40")                          # suu
			b[Vector3i(6, 23, 2)] = Color("8a4a40")
			for x: int in [3, 8]:
				box(b, Vector3i(x, 23, 3), Vector3i(1, 2, 3), color)
			if kind == "pitka":
				box(b, Vector3i(4, 20, 2), Vector3i(4, 2, 1), color)
				box(b, Vector3i(5, 17, 2), Vector3i(2, 3, 1), color.darkened(0.12))


static func _hat(b: Dictionary, style: String, hat: Color, band: Color) -> void:
	if style == "ei":
		return
	if style == "huivi":   # päähän sidottu huivi, solmu takana
		box(b, Vector3i(3, 28, 3), Vector3i(6, 2, 6), hat)
		box(b, Vector3i(4, 28, 2), Vector3i(4, 2, 1), hat)
		box(b, Vector3i(4, 30, 3), Vector3i(4, 1, 6), hat)
		for at: Vector3i in [Vector3i(5, 29, 2), Vector3i(7, 28, 2), Vector3i(3, 29, 5), Vector3i(8, 28, 6), Vector3i(5, 30, 5), Vector3i(6, 29, 8)]:
			b[at] = hat.lightened(0.45)
		box(b, Vector3i(5, 27, 9), Vector3i(2, 2, 1), hat.darkened(0.2))
		return
	# Pyöreä lieri, nauha ja kupu
	var brim: float = {"matala": 4.9, "knalli": 4.6}.get(style, 5.6)
	for x in N:
		for z in N:
			var r := Vector2(x - 5.5, z - 5.5).length()
			if r <= brim:
				b[Vector3i(x, 29, z)] = hat if r < brim - 0.8 else hat.darkened(0.2)
			if r <= brim and x in [0, 11]:
				b[Vector3i(x, 30, z)] = hat.darkened(0.2)                      # ylös kääntyvä reuna
	var high: int = {"matala": 2, "knalli": 3}.get(style, 4)
	box(b, Vector3i(3, 30, 3), Vector3i(6, high, 6), hat)
	box(b, Vector3i(3, 30, 3), Vector3i(6, 1, 6), band)
	for y in range(30, 30 + high):
		for x: int in [3, 8]:
			for z: int in [3, 8]:
				b.erase(Vector3i(x, y, z))
	if style == "knalli":
		box(b, Vector3i(4, 33, 4), Vector3i(4, 1, 4), hat)
	elif style == "lieri":
		box(b, Vector3i(5, 33, 3), Vector3i(2, 1, 5), hat.darkened(0.3))   # painettu kupu


# --- Bossien asu: looks.gd, FLAIRS ja vaiheet ---

## Koristeet vartaloon ja hattuun. left, wide ja back ovat vartalon mitat, belly liivin etupinta.
static func _flair(b: Dictionary, look: Dictionary, left: int, wide: int, back: int, belly: int) -> void:
	var right := left + wide
	var stage: int = look["stage"]
	var vest: Color = look["vest"]
	box(b, Vector3i(5, 12, 2), Vector3i(2, 1, 1), SILVER)               # hopeasolki
	if stage >= 1:   # kirjailtu liivi
		for y in range(13, 21):
			for x in range(left + 1, right - 1):
				var at := Vector3i(x, y, belly if y < 17 else 4)
				if (x + y) % 3 == 0 and b.get(at, Color.BLACK) == vest:
					b[at] = vest.lerp(GOLD, 0.75)
	if stage >= 3:   # punaiset käänteet
		for y in range(17, 22):
			for x: int in [left, right - 1]:
				b[Vector3i(x, y, 3)] = LINING
				b[Vector3i(x + (1 if x == left else -1), y, 3)] = GOLD if y == 17 else LINING
	# Koristeet lepäävät vaatteen pinnalla, olipa keho tai takki millainen tahansa.
	var clothes := b.duplicate()
	var front := func(x: int, y: int) -> int:
		for z in range(2, 7):
			if clothes.has(Vector3i(x, y, z)):
				return z - 1
		return 3
	for kind: String in look["flair"]:
		match kind:
			"sulka":
				for i in 7:
					box(b, Vector3i(9, 30 + i, 5 + i / 2), Vector3i(1, 1, 2), Color("f2ecdc") if i < 5 else Color("b02a22"))
			"panosvyot":
				for i in wide * 2:
					var y := 13 + i * 8 / (wide * 2)
					for x: int in [left + i / 2, right - 1 - i / 2]:
						for up in 2:
							for z: int in [front.call(x, y + up), back]:
								b[Vector3i(x, y + up, z)] = LEATHER if up == 0 or i % 4 >= 2 else BRASS
			"turkis":
				var fur := Color("b09a78")
				for x in range(left - 2, right + 2):
					for z in range(2, back + 2):
						if x in [4, 5, 6, 7] and z < 4:
							continue   # huivi ja kasvot näkyvät edestä
						for y in range(20 + int(x in [left - 2, right + 1]), 23 + int(z > back)):
							b[Vector3i(x, y, z)] = fur if (x * 3 + y + z) % 4 else fur.darkened(0.3)
			"kello":
				for x in range(left + 1, right - 1):
					var y := 15 if absf(x - 5.5) < 1.6 else 16
					b[Vector3i(x, y, front.call(x, y))] = GOLD
				for y: int in [14, 15]:
					b[Vector3i(right - 2, y, front.call(right - 2, y))] = GOLD.lightened(0.3)
			"silmalappu":
				box(b, Vector3i(7, 25, 2), Vector3i(1, 3, 1), Color("100e10"))
				box(b, Vector3i(6, 26, 2), Vector3i(1, 2, 1), Color("100e10"))
				box(b, Vector3i(4, 28, 2), Vector3i(4, 1, 1), Color("100e10"))
			"sarvet":
				for side: int in [0, 1]:
					for at: Vector2i in [Vector2i(2, 31), Vector2i(1, 31), Vector2i(0, 32), Vector2i(-1, 33), Vector2i(-1, 34), Vector2i(-1, 35)]:
						box(b, Vector3i(at.x if side == 0 else 11 - at.x, at.y, 5), Vector3i(1, 1, 2 if at.y < 34 else 1), BONE)
			"luukoru":
				for at: Vector2i in [Vector2i(3, 20), Vector2i(4, 18), Vector2i(5, 17), Vector2i(6, 17), Vector2i(7, 18), Vector2i(8, 20)]:
					var x := clampi(at.x, left, right - 1)
					for y: int in [at.y - 1, at.y]:
						b[Vector3i(x, y, front.call(x, y))] = BONE
	# Kallo jokaisesta uhrista vyölle: kaksi eteen ja kaksi taakse
	var spots: Array[Vector3i] = [Vector3i(3, 10, 2), Vector3i(7, 10, 2), Vector3i(3, 10, back + 1), Vector3i(7, 10, back + 1)]
	for at: Vector3i in spots.slice(0, int(look.get("skulls", 0))):
		box(b, at, Vector3i(2, 2, 1), BONE)
		b[at + Vector3i(0, 1, 0)] = Color("241e1a")


## Pitkän takin helma kulkee jalan mukana, joten jalka ei tule siitä läpi. z on helman syvyys.
static func _tail(v: Dictionary, x: int, wide: int, z: int, coat: Color, stage: int) -> void:
	var seam := coat.darkened(0.25)
	var low := 4 if stage >= 3 else 6
	box(v, Vector3i(x, low, z), Vector3i(wide, 12 - low, 1), coat)
	if x < 6:
		box(v, Vector3i(x + wide - 1, low, z), Vector3i(1, 5, 1), seam)
	if stage >= 3:   # punainen vuori näkyy sivulta
		var side := x - 1 if x < 6 else x + wide
		box(v, Vector3i(side, low, 7), Vector3i(1, 12 - low, z - 6), coat)
		box(v, Vector3i(side, low, 7), Vector3i(1, 12 - low, 1), LINING)
		box(v, Vector3i(side, low, 7), Vector3i(1, 1, z - 6), GOLD)
	box(v, Vector3i(x, low, z), Vector3i(wide, 1, 1), GOLD if stage >= 2 else seam)


static func guns() -> Dictionary:
	return {
		"revolver": _revolver(), "pistol": _pistol(), "sawnoff": _sawnoff(), "shotgun": _shotgun(), "rifle": _rifle(),
		"elephant": _elephant(), "bow": _bow(), "knife": knife(), "axe": _axe(), "pick": _pick(), "machete": _machete(),
		"tnt": _hand_dynamite(),
	}


static func _leg(x: int, trousers: Color, kind := "farkut", wide := 3, build := "medium") -> Dictionary:
	var v := {}
	box(v, Vector3i(x, 4, 5), Vector3i(wide, 8, 2 if build == "thin" else 3), trousers)
	box(v, Vector3i(x, 7, 5), Vector3i(wide, 1, 1), trousers.darkened(0.2))
	if kind == "nahka":   # nahkasuojukset: paksu etupuoli ja hapsut ulkosivulla
		box(v, Vector3i(x, 5, 4), Vector3i(wide, 6, 1), trousers.darkened(0.12))
		for y: int in [5, 7, 9] if x < 6 else [5]:   # oikealla kotelo peittää ylemmät
			box(v, Vector3i(x - 1 if x < 6 else x + wide, y, 5), Vector3i(1, 1, 2), trousers.lightened(0.2))
	box(v, Vector3i(x, 0, 5), Vector3i(wide, 5, 3), LEATHER)
	box(v, Vector3i(x, 0, 3), Vector3i(wide, 2, 2), LEATHER)
	box(v, Vector3i(x, 0, 3), Vector3i(wide, 1, 5), LEATHER.darkened(0.45))
	box(v, Vector3i(x, 4, 5), Vector3i(wide, 1, 3), LEATHER.lightened(0.18))
	v[Vector3i(x + 1, 1, 8)] = STEEL                                    # kannus
	if kind == "hame":   # helma jakautuu jalkojen mukana, yläosa on vartalossa
		box(v, Vector3i(x, 2, 3), Vector3i(wide, 8, 6), trousers)
		box(v, Vector3i(x, 2, 3), Vector3i(wide, 1, 6), trousers.darkened(0.25))
	return v


## Aseiden origo on kahvassa ja piippu osoittaa suuntaan -Z.
static func _revolver() -> Dictionary:
	var v := {}
	var grip := Color("7a4524")
	box(v, Vector3i(0, -1, 0), Vector3i(1, 3, 1), grip)                 # puukahva
	v[Vector3i(0, -2, 1)] = grip.darkened(0.2)
	v[Vector3i(0, -1, 1)] = grip
	box(v, Vector3i(0, 2, -3), Vector3i(1, 1, 5), IRON)                # runko
	box(v, Vector3i(0, 1, -3), Vector3i(1, 2, 2), STEEL)               # rulla
	v[Vector3i(0, 1, -1)] = BRASS                                       # liipaisinkaari
	box(v, Vector3i(0, 3, -8), Vector3i(1, 1, 9), STEEL)               # piippu
	v[Vector3i(0, 4, -8)] = IRON                                        # jyvä
	v[Vector3i(0, 3, 1)] = IRON                                         # iskuri
	v[Vector3i(0, 4, 1)] = IRON
	return v


static func _shotgun() -> Dictionary:
	var v := {}
	var wood := Color("7a4524")
	box(v, Vector3i(0, -1, 1), Vector3i(2, 3, 4), wood)                # perä
	box(v, Vector3i(0, -2, 4), Vector3i(2, 4, 1), wood.darkened(0.25))
	box(v, Vector3i(0, 0, -1), Vector3i(2, 2, 2), wood)
	box(v, Vector3i(0, 2, -5), Vector3i(2, 1, 6), STEEL)               # lukkorunko
	box(v, Vector3i(0, 1, -3), Vector3i(2, 1, 2), BRASS.darkened(0.2))
	box(v, Vector3i(0, 1, -11), Vector3i(2, 1, 8), wood)               # etutukki
	box(v, Vector3i(0, 2, -18), Vector3i(1, 1, 13), IRON.lightened(0.12))
	box(v, Vector3i(1, 2, -18), Vector3i(1, 1, 13), IRON)
	for x: int in [0, 1]:
		v[Vector3i(x, 2, -18)] = Color("15151a")                         # piippujen suut
		v[Vector3i(x, 3, 0)] = IRON                                      # hanat
	v[Vector3i(0, 3, -17)] = BRASS
	return v


static func _rifle() -> Dictionary:
	var v := {}
	var wood := Color("5f3318")
	box(v, Vector3i(0, -1, 1), Vector3i(1, 3, 6), wood)                # perä
	box(v, Vector3i(0, 0, -1), Vector3i(1, 2, 2), wood)
	box(v, Vector3i(0, 1, -5), Vector3i(1, 2, 6), BRASS)               # lukkorunko
	box(v, Vector3i(0, -1, -2), Vector3i(1, 1, 3), IRON)               # vipu
	box(v, Vector3i(0, 1, -14), Vector3i(1, 1, 9), wood)
	box(v, Vector3i(0, 2, -21), Vector3i(1, 1, 16), IRON)
	box(v, Vector3i(0, 4, -5), Vector3i(1, 1, 7), IRON)                # kiikari
	for z: int in [-4, 0]:
		v[Vector3i(0, 3, z)] = STEEL
	return v


## Lipas on liipaisimen edessä, piippu on ohut.
static func _pistol() -> Dictionary:
	var v := {}
	var grip := Color("5b3520")
	box(v, Vector3i(0, -2, 0), Vector3i(1, 4, 1), grip)
	box(v, Vector3i(0, -2, 1), Vector3i(1, 2, 1), grip.darkened(0.15))
	box(v, Vector3i(0, 2, -4), Vector3i(1, 2, 6), IRON)
	box(v, Vector3i(0, -1, -4), Vector3i(1, 3, 2), IRON.darkened(0.25))   # lipas
	v[Vector3i(0, 1, -1)] = STEEL
	box(v, Vector3i(0, 3, -9), Vector3i(1, 1, 5), STEEL.darkened(0.15))
	v[Vector3i(0, 4, -8)] = IRON
	v[Vector3i(0, 4, 1)] = STEEL
	return v


static func _sawnoff() -> Dictionary:
	var v := {}
	var wood := Color("8a5230")
	box(v, Vector3i(0, -2, 0), Vector3i(2, 4, 1), wood)                 # sahattu kahva
	box(v, Vector3i(0, -2, 1), Vector3i(2, 1, 1), wood.lightened(0.25))
	box(v, Vector3i(0, 2, -4), Vector3i(2, 1, 5), STEEL)
	box(v, Vector3i(0, 1, -3), Vector3i(2, 1, 2), BRASS.darkened(0.2))
	box(v, Vector3i(0, 1, -7), Vector3i(2, 1, 4), wood)
	box(v, Vector3i(0, 2, -9), Vector3i(1, 1, 6), IRON.lightened(0.12))
	box(v, Vector3i(1, 2, -9), Vector3i(1, 1, 6), IRON)
	for x: int in [0, 1]:
		v[Vector3i(x, 2, -9)] = Color("15151a")
		v[Vector3i(x, 3, 0)] = IRON
	return v


## Paksu piippu ja messinkivanteet.
static func _elephant() -> Dictionary:
	var v := {}
	var wood := Color("4a2a18")
	box(v, Vector3i(0, -2, 1), Vector3i(2, 4, 6), wood)
	box(v, Vector3i(0, -2, 6), Vector3i(2, 4, 1), Color("7a3a30"))      # rekyylityyny
	box(v, Vector3i(0, 0, -2), Vector3i(2, 2, 3), wood)
	box(v, Vector3i(0, 2, -5), Vector3i(2, 2, 6), STEEL)
	box(v, Vector3i(0, 1, -12), Vector3i(2, 1, 9), wood)
	box(v, Vector3i(0, 2, -17), Vector3i(2, 2, 12), IRON)
	for z: int in [-8, -13, -17]:
		box(v, Vector3i(0, 2, z), Vector3i(2, 2, 1), BRASS)
	box(v, Vector3i(0, 2, -18), Vector3i(2, 2, 1), Color("15151a"))
	v[Vector3i(0, 4, 0)] = IRON
	return v


static func _bow() -> Dictionary:
	var v := {}
	var wood := Color("8a5a2c")
	box(v, Vector3i(0, -2, 0), Vector3i(1, 5, 1), LEATHER)
	for i in range(3, 13):
		var z := roundi(pow((i - 3) / 9.0, 1.6) * 4.0)
		v[Vector3i(0, i, z)] = wood if i % 4 else wood.lightened(0.2)
		v[Vector3i(0, 1 - i, z)] = wood if i % 4 else wood.lightened(0.2)
	box(v, Vector3i(0, -11, 5), Vector3i(1, 24, 1), Color("e6dcc0"))     # jänne
	return v


## Heitettävät: savupommi, polttopullo ja naulapommi.
static func bomb(kind: String) -> Dictionary:
	var v := {}
	match kind:
		"fire":
			box(v, Vector3i(0, 0, 0), Vector3i(2, 4, 2), Color("4a7a4a"))
			box(v, Vector3i(0, 4, 0), Vector3i(1, 2, 1), Color("4a7a4a"))
			box(v, Vector3i(0, 6, 0), Vector3i(1, 1, 1), Color("ff9040"))
		"smoke":
			box(v, Vector3i(0, 0, 0), Vector3i(3, 3, 3), Color("8a8478"))
			box(v, Vector3i(1, 3, 1), Vector3i(1, 2, 1), Color("d8c8a0"))
		_:
			box(v, Vector3i(0, 0, 0), Vector3i(3, 4, 3), Color("a83a2a"))
			for at: Vector3i in [Vector3i(-1, 1, 1), Vector3i(3, 2, 1), Vector3i(1, 1, -1), Vector3i(1, 2, 3)]:
				v[at] = Color("a8b0b8")
	return v


static func loot_bag() -> Dictionary:
	var v := {}
	box(v, Vector3i(0, 0, 0), Vector3i(5, 3, 4), Color("8a6a3c"))
	box(v, Vector3i(1, 3, 1), Vector3i(3, 1, 2), Color("8a6a3c"))
	box(v, Vector3i(2, 4, 1), Vector3i(1, 1, 1), Color("c8a860"))
	return v


static func arrow() -> Dictionary:
	var v := {}
	box(v, Vector3i(0, 0, -5), Vector3i(1, 1, 11), Color("c9a66a"))
	v[Vector3i(0, 0, -6)] = STEEL
	for z: int in [4, 5]:
		v[Vector3i(0, 1, z)] = Color("d8d0c0")
		v[Vector3i(0, -1, z)] = Color("d8d0c0")
	return v


static func knife() -> Dictionary:
	var v := {}
	box(v, Vector3i(0, 0, 0), Vector3i(1, 1, 3), Color("6b3f22"))
	v[Vector3i(0, 0, 3)] = BRASS
	box(v, Vector3i(0, -1, -1), Vector3i(1, 3, 1), BRASS)
	box(v, Vector3i(0, 0, -6), Vector3i(1, 1, 5), STEEL.lightened(0.25))
	box(v, Vector3i(0, -1, -4), Vector3i(1, 1, 3), STEEL)
	return v


static func _axe() -> Dictionary:
	var v := {}
	box(v, Vector3i(0, 0, -12), Vector3i(1, 1, 16), Color("8a5a2c"))
	box(v, Vector3i(-1, -1, -12), Vector3i(3, 4, 3), IRON)
	box(v, Vector3i(-1, -3, -13), Vector3i(3, 2, 5), STEEL)
	box(v, Vector3i(0, -4, -13), Vector3i(1, 1, 5), STEEL)
	box(v, Vector3i(0, -5, -13), Vector3i(1, 1, 5), STEEL.lightened(0.35))
	return v


static func _pick() -> Dictionary:
	var v := {}
	box(v, Vector3i(0, 0, -13), Vector3i(1, 1, 17), Color("7a4a26"))
	box(v, Vector3i(-1, -2, -13), Vector3i(3, 5, 2), IRON)
	for i in range(3, 7):
		var z := -13 + int(i > 3) + int(i > 5)
		v[Vector3i(0, 1 + i, z)] = STEEL if i < 5 else STEEL.lightened(0.3)
		v[Vector3i(0, -1 - i, z)] = STEEL if i < 5 else STEEL.lightened(0.3)
	return v


static func _machete() -> Dictionary:
	var v := {}
	box(v, Vector3i(0, -1, 0), Vector3i(2, 2, 4), Color("2e2420"))
	box(v, Vector3i(0, -2, -1), Vector3i(2, 4, 1), BRASS.darkened(0.2))
	box(v, Vector3i(0, 0, -12), Vector3i(2, 1, 11), STEEL)
	box(v, Vector3i(0, -1, -13), Vector3i(2, 1, 12), STEEL.lightened(0.15))
	box(v, Vector3i(0, -2, -13), Vector3i(1, 1, 5), STEEL.lightened(0.35))
	return v


## Pyöristetty hautakivi, risti kaiverrettuna ja kumpu edessä. tall: hahmon taso, korkeampi kivi.
static func gravestone(tall: int) -> Dictionary:
	var v := {}
	var stone := Color("8c8a84")
	var top := 11 + mini(tall, 8)
	for x in range(1, 11):
		for y in range(0, top):
			var edge := maxi(0, y - (top - 4))
			if x >= 1 + edge and x <= 10 - edge:
				for z: int in [3, 4]:
					v[Vector3i(x, y, z)] = _vary(stone, Vector3i(x, y, z))
	box(v, Vector3i(0, 0, 2), Vector3i(12, 2, 4), stone.darkened(0.25))
	box(v, Vector3i(5, top - 8, 4), Vector3i(2, 6, 1), stone.darkened(0.45))
	box(v, Vector3i(4, top - 5, 4), Vector3i(4, 1, 1), stone.darkened(0.45))
	for x in range(1, 11):
		for z in range(6, 22):
			for y in 2:
				if y == 0 or (x in range(3, 9) and z in range(8, 20)):
					v[Vector3i(x, y, z)] = _vary(Color("7a5a3a"), Vector3i(x, y, z))
	for at: Vector3i in [Vector3i(2, 2, 7), Vector3i(9, 1, 7), Vector3i(4, 2, 9)]:
		v[at] = Color("5f7a3a")
	return v


## Pieni nippu kädessä ja vyöllä.
static func _hand_dynamite() -> Dictionary:
	var v := {}
	for z: int in [-1, 1]:
		box(v, Vector3i(-1, -2, z), Vector3i(2, 6, 1), Color("b8321f") if z == 1 else Color("a02a1a"))
	box(v, Vector3i(-1, -2, 0), Vector3i(2, 6, 1), Color("8f2618"))
	box(v, Vector3i(-1, 0, -1), Vector3i(2, 1, 3), Color("d8c8a0"))
	box(v, Vector3i(0, 4, 0), Vector3i(1, 2, 1), Color("efe6cf"))
	return v


## Ansalanka: kaksi keppiä, naru välissä ja dynamiitti toisen juurella.
static func trap() -> Dictionary:
	var v := {}
	for z: int in [-7, 7]:
		box(v, Vector3i(0, -3, z), Vector3i(1, 8, 1), Color("8a5c34"))
	box(v, Vector3i(0, 2, -6), Vector3i(1, 1, 13), Color("efe6cf"))
	for z: int in [4, 6]:
		box(v, Vector3i(1, -3, z), Vector3i(1, 6, 2), Color("b8321f") if z == 4 else Color("a02a1a"))
	box(v, Vector3i(1, -1, 4), Vector3i(1, 1, 4), Color("d8c8a0"))
	return v


## Kolme dynamiittipötköä nipussa.
static func dynamite() -> Dictionary:
	var v := {}
	for at: Vector3i in [Vector3i(4, 0, 4), Vector3i(6, 0, 4), Vector3i(5, 0, 6)]:
		box(v, at, Vector3i(2, 5, 2), Color("b8321f"))
		box(v, at + Vector3i(0, 4, 0), Vector3i(2, 1, 2), Color("d9b98a"))
	for at: Vector3i in [Vector3i(4, 2, 4), Vector3i(6, 2, 4), Vector3i(5, 2, 6)]:
		box(v, at, Vector3i(2, 1, 2), Color("d8c8a0"))
	box(v, Vector3i(6, 5, 5), Vector3i(1, 3, 1), Color("efe6cf"))
	v[Vector3i(6, 8, 5)] = Color(1.0, 0.7, 0.2, 0.5)
	return v


static func box(v: Dictionary, from: Vector3i, dims: Vector3i, color: Color) -> void:
	for x in dims.x:
		for y in dims.y:
			for z in dims.z:
				v[from + Vector3i(x, y, z)] = color


static func _vary(c: Color, v: Vector3i) -> Color:
	var r := float(absi(hash(v)) % 100) / 100.0
	return c.lightened(r * 0.1) if r > 0.5 else c.darkened(r * 0.2)
