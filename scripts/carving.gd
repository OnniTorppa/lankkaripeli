extends RefCounted
## Voxeleista koottu korkokuva: joka ruudussa on väri ja korkeus. Etsintäkuulutukset ja kirja tehdään tällä.
## Pohja (paperi, sivut) rakennetaan kerran, ja sen päälle tulee kopio, josta piirretään vain muuttuneet ruudut.

const Lang := preload("res://scripts/lang.gd")
const Voxels := preload("res://scripts/voxels.gd")

const NONE := -99
const EYE := Vector3(5, 6, 30)   # kuvan katselusuunta: voxelien kyljet näkyvät hieman
const FONT := {"A": "01110100011000111111100011000110001", "B": "11110100011000111110100011000111110", "C": "01111100001000010000100001000001111",
	"D": "11110100011000110001100011000111110", "E": "11111100001000011110100001000011111", "F": "11111100001000011110100001000010000",
	"G": "01111100001000010011100011000101111", "H": "10001100011000111111100011000110001", "I": "11111001000010000100001000010011111",
	"J": "00111000100001000010000101001001100", "K": "10001100101010011000101001001010001", "L": "10000100001000010000100001000011111",
	"M": "10001110111010110101100011000110001", "N": "10001110011010110011100011000110001", "O": "01110100011000110001100011000101110",
	"P": "11110100011000111110100001000010000", "Q": "01110100011000110001101011001001101", "R": "11110100011000111110101001001010001",
	"S": "01111100001000001110000010000111110", "T": "11111001000010000100001000010000100", "U": "10001100011000110001100011000101110",
	"V": "10001100011000110001100010101000100", "W": "10001100011000110101101011101110001", "X": "10001100010101000100010101000110001",
	"Y": "10001100010101000100001000010000100", "Z": "11111000010001000100010001000011111", "0": "01110100011001110101110011000101110",
	"1": "00100011000010000100001000010001110", "2": "01110100010000100110010001000011111", "3": "11110000010000101110000010000111110",
	"4": "00010001100101010010111110001000010", "5": "11111100001111000001000011000101110", "6": "01110100001000011110100011000101110",
	"7": "11111000010001000100010000100001000", "8": "01110100011000101110100011000101110", "9": "01110100011000101111000010000101110",
	"$": "00100011111010001110001011111000100", ",": "00000000000000000000001000010001000", ".": "00000000000000000000000000000000100",
	"-": "00000000000000011111000000000000000", "'": "00100001000000000000000000000000000"}
const BASE := {"Ä": "A", "Å": "A", "Á": "A", "À": "A", "Ö": "O", "Ó": "O", "Ü": "U", "Ú": "U", "É": "E", "È": "E", "Í": "I", "Ñ": "N", "Ń": "N", "Ł": "L"}
const MARKS := {"Ä": [1, 3], "Ö": [1, 3], "Ü": [1, 3], "Å": [2], "Á": [2, 3], "É": [2, 3], "Í": [2, 3], "Ó": [2, 3], "Ú": [2, 3], "Ń": [2, 3], "À": [1, 2], "È": [1, 2], "Ñ": [1, 2, 3]}
const NARROW := [" ", ",", ".", "'"]

static var _plain: StandardMaterial3D

var size: Vector2i
var _ground: PackedInt32Array   # pohjan korkeus
var _tall: PackedInt32Array
var _color: PackedColorArray
var _changed := {}


func _init(of_size: Vector2i) -> void:
	size = of_size
	_ground.resize(size.x * size.y)
	_ground.fill(NONE)
	_tall = _ground.duplicate()
	_color.resize(size.x * size.y)


func copy() -> RefCounted:
	var out: RefCounted = get_script().new(size)
	out._ground = _tall.duplicate()
	out._tall = _tall.duplicate()
	out._color = _color.duplicate()
	return out


## Pohjan ruutu.
func lay(x: int, y: int, z: int, color: Color) -> void:
	var i := y * size.x + x
	_ground[i] = z
	_tall[i] = z
	_color[i] = color


## Voxeli pohjan päälle. Pohjan ulkopuolelle ei synny mitään.
func put(x: int, y: int, color: Color, up := 1) -> void:
	if x < 0 or y < 0 or x >= size.x or y >= size.y:
		return
	var i := y * size.x + x
	if _ground[i] == NONE:
		return
	_tall[i] = _ground[i] + up
	_color[i] = color
	_changed[i] = true


func bar(x: int, y: int, wide: int, high: int, color: Color, up := 1) -> void:
	for i in wide:
		for j in high:
			put(x + i, y + j, color, up)


func frame(x: int, y: int, wide: int, high: int, color: Color, up := 1) -> void:
	bar(x, y, wide, 1, color, up)
	bar(x, y + high - 1, wide, 1, color, up)
	bar(x, y, 1, high, color, up)
	bar(x + wide - 1, y, 1, high, color, up)


## Pieni kuvio riveinä, # on voxeli. y on ylin rivi.
func art(rows: Array, x: int, y: int, color: Color, flip := false) -> void:
	for r in rows.size():
		var row: String = rows[r]
		for i in row.length():
			if row[i] == "#":
				put(x + (row.length() - 1 - i if flip else i), y - r, color)


static func span(text: String, scale := 1) -> int:
	var out := 0
	for letter in text:
		out += (3 if letter in NARROW else 6) * scale
	return out - scale


## Tekstin pisteet vasemmasta alakulmasta, kirjaimet ovat aina isoja.
static func dots(text: String, scale := 1) -> Array[Vector2i]:
	var out: Array[Vector2i] = []
	var x := 0
	var spot := func(px: int, py: int) -> void:
		for a in scale:
			for b in scale:
				out.append(Vector2i(px * scale + a, py * scale + b))
	for letter in text.to_upper():
		var narrow := letter in NARROW
		var bits: String = FONT.get(BASE.get(letter, letter), "")
		var start := out.size()
		for k in bits.length():
			if bits[k] == "1":
				spot.call(k % 5 - int(narrow), 6 - k / 5)
		for px: int in MARKS.get(letter, []):
			spot.call(px, 8)
		if letter == "Ł":
			spot.call(1, 3)
			spot.call(2, 4)
		for i in range(start, out.size()):
			out[i].x += x
		x += (3 if narrow else 6) * scale
	return out


func write(text: String, x: int, y: int, scale: int, color: Color, center := false, up := 1) -> void:
	var left := x - span(text, scale) / 2 if center else x
	for d in dots(text, scale):
		put(left + d.x, y + d.y, color.lightened(0.05 * float((d.x * 7 + d.y * 5) % 3)), up)


## Punainen leima nousee vinosti oikealle. Pienessä koossa kirjainten alla on paperia, jotta ne erottuvat.
func stamp(middle: Vector2, scale: int, paper := Color(0, 0, 0, 0), word := "KUOLLUT") -> void:
	word = Lang.t(word)
	var box := Vector2i(span(word, scale) + 6 * scale, (13 if "Ä" in word else 11) * scale + 2)
	var marks := {}
	for d in dots(word, scale):
		for more: Vector2i in [Vector2i.ZERO, Vector2i(1, 0), Vector2i(0, 1)] if scale > 1 else [Vector2i.ZERO]:
			marks[d + more + Vector2i(3 * scale, 2 * scale + 1)] = true
	for i in box.x:
		for j in box.y:
			var at := Vector2i(int(middle.x) + i - box.x / 2, int(middle.y) + j - box.y / 2 + roundi((i - box.x / 2) * 0.14))
			if marks.has(Vector2i(i, j)) or mini(mini(i, j), mini(box.x - 1 - i, box.y - 1 - j)) < scale:
				put(at.x, at.y, Color("b81814").darkened(0.05 * float((i * 5 + j * 3) & 3)), 6)
			elif paper.a > 0.0:
				put(at.x, at.y, paper, 5)

## Pallopäinen naula.
func nail(x: int, y: int, radius: float) -> void:
	var r := ceili(radius)
	for a in range(-r, r + 1):
		for b in range(-r, r + 1):
			var far := Vector2(a, b).length()
			if far <= radius:
				put(x + a, y + b, Color("8d929b").darkened(clampf(0.25 + 0.4 * float(a - b) / (radius * 1.5), 0.0, 0.6)), 1 + roundi(sqrt(radius * radius - far * far)))


## Hahmon kasvot suoraan edestä. Mitä lähempänä kohta on katsojaa, sitä korkeammalla se on.
func face(bust: Dictionary, x: int, y: int, wide: int, high: int, zoom: int, gray: bool) -> void:
	var front := {}
	var top := -99
	var low := 99
	var chest := Vector2i(99, -99)
	for at: Vector3i in bust:
		var flat := Vector2i(at.x, at.y)
		if not front.has(flat) or at.z < front[flat]:
			front[flat] = at.z
		top = maxi(top, at.y)
		low = mini(low, at.y)
		if at.y == 18:
			chest = Vector2i(mini(chest.x, at.x), maxi(chest.y, at.x))
	var back := Color("c4c4c4") if gray else Color("b08c50")
	var margin := Vector2i(posmod(wide, zoom), 0) / 2
	for i in wide:
		for j in high:
			var flat := Vector2i(floori((chest.x + chest.y + 1) / 2.0 - floorf((i - margin.x) / float(zoom)) + (wide / zoom) / 2.0 - 0.5), maxi(low, top + 1 - (high - 1 - j) / zoom))
			if not front.has(flat):
				put(x + i, y + j, back.darkened(0.07 * int(j % 3 == 0)), 0)
				continue
			var z: int = front[flat]
			var c: Color = bust[Vector3i(flat.x, flat.y, z)]
			var tone := smoothstep(-0.12, 0.8, c.r * 0.35 + c.g * 0.5 + c.b * 0.15)
			var shade := Color(tone * 0.95, tone * 0.95, tone * 0.95) if gray else Color("1e1006").lerp(Color("f0d6a0"), tone)
			if front.get(flat + Vector2i(0, 1), z) < z - 1:
				shade = shade.darkened(0.22)   # hatun lierin varjo
			put(x + i, y + j, shade.darkened(0.02 * float((i * 7 + j * 5) % 4)), 1 + clampi((8 - z) / 2, 0, 4))


## Pinnat valmiilla varjoilla. fresh = vain pohjan päälle lisätyt ruudut.
func mesh(fresh := false) -> ArrayMesh:
	var points := PackedVector3Array()
	var colors := PackedColorArray()
	var wide := size.x
	var last := size.y - 1
	var cells: Array = _changed.keys() if fresh else range(_tall.size())
	var skip := {}
	for i: int in cells:
		var z := _tall[i]
		if z == NONE or skip.has(i):
			continue
		var x := i % wide
		var y := i / wide
		var left := _tall[i - 1] if x > 0 else NONE
		var right := _tall[i + 1] if x < wide - 1 else NONE
		var end := y + 1
		if not fresh and z > 0 and left == z and right == z:   # sileä sivu: sama väri ylöspäin yhtenä pintana
			var k := i + wide
			while end <= last and _tall[k] == z and _color[k] == _color[i] and _tall[k - 1] == z and _tall[k + 1] == z:
				skip[k] = true
				k += wide
				end += 1
		var up := _tall[end * wide + x] if end <= last else NONE
		var down := _tall[i - wide] if y > 0 else NONE
		var c := _color[i]
		var near := float(z) + (0.02 if fresh and z == _ground[i] else 0.0)
		var a := Vector3(x, y, near)
		var b := Vector3(x + 1, y, near)
		var d := Vector3(x + 1, end, near)
		var e := Vector3(x, end, near)
		var flat := c.darkened(0.2) if left > z or up > z else c
		points.append_array([a, b, d, e])
		colors.append_array([flat, flat, flat, flat])
		if up < z:
			_side(points, colors, e, d, up, c.lightened(0.18))
		if right < z:
			_side(points, colors, b, d, right, c.darkened(0.4))
		if left < z:
			_side(points, colors, a, e, left, c.lightened(0.1))
		if down < z:
			_side(points, colors, a, b, down, c.darkened(0.45))
	var indices := PackedInt32Array()
	indices.resize(points.size() / 4 * 6)
	for q in points.size() / 4:
		indices[q * 6] = q * 4
		indices[q * 6 + 1] = q * 4 + 1
		indices[q * 6 + 2] = q * 4 + 2
		indices[q * 6 + 3] = q * 4
		indices[q * 6 + 4] = q * 4 + 2
		indices[q * 6 + 5] = q * 4 + 3
	var out := ArrayMesh.new()
	if points.is_empty():
		return out
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_COLOR] = colors
	arrays[Mesh.ARRAY_INDEX] = indices
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	if _plain == null:
		_plain = StandardMaterial3D.new()
		_plain.vertex_color_use_as_albedo = true
		_plain.vertex_color_is_srgb = true
		_plain.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_plain.cull_mode = BaseMaterial3D.CULL_DISABLED
	out.surface_set_material(0, _plain)
	return out


func _side(points: PackedVector3Array, colors: PackedColorArray, a: Vector3, b: Vector3, floor_z: int, color: Color) -> void:
	var low := floor_z if floor_z != NONE else int(a.z) - 3
	points.append_array([a, b, Vector3(b.x, b.y, low), Vector3(a.x, a.y, low)])
	colors.append_array([color, color, color, color])


## Kuva käyttöliittymään: wide pikseliä leveä, korkeus ruudukon mukaan.
static func picture(meshes: Array, grid: Vector2i, wide: float, eye := EYE) -> TextureRect:
	var out := TextureRect.new()
	out.custom_minimum_size = Vector2(wide, roundf(wide * (grid.y + 6) / (grid.x + 6)))
	out.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	if DisplayServer.get_name() == "headless":
		return out
	var view := SubViewport.new()
	view.size = Vector2i(out.custom_minimum_size * 2.0)
	view.own_world_3d = true
	view.transparent_bg = true
	view.render_target_update_mode = SubViewport.UPDATE_ONCE
	for one: ArrayMesh in meshes:
		var body := MeshInstance3D.new()
		body.mesh = one
		view.add_child(body)
	var camera := Camera3D.new()
	camera.projection = Camera3D.PROJECTION_ORTHOGONAL
	camera.keep_aspect = Camera3D.KEEP_WIDTH
	camera.size = grid.x + 6
	camera.near = 1.0
	camera.far = 200.0
	var middle := Vector3(grid.x / 2.0, grid.y / 2.0, 0)
	view.add_child(camera)
	camera.look_at_from_position(middle + eye * 3.0, middle)
	out.add_child(view)
	out.ready.connect(func() -> void: out.texture = view.get_texture())
	return out


## Mihin kohtaan kuvaa korkokuvan piste osuu.
static func spot(at: Vector3, grid: Vector2i, wide: float, eye := EYE) -> Vector2:
	var basis := Basis.looking_at(-eye)
	var p := at - Vector3(grid.x / 2.0, grid.y / 2.0, 0)
	var scale := wide / (grid.x + 6)
	return Vector2(wide / 2.0 + p.dot(basis.x) * scale, roundf(wide * (grid.y + 6) / (grid.x + 6)) / 2.0 - p.dot(basis.y) * scale)
