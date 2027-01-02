extends Node3D
## Maa. Ehjä maa on tasoja, joiden voxelit piirtää varjostin, joten iso kenttä on kevyt.
## Räjähdyksen kuoppa muuttaa vain oman lohkonsa oikeiksi voxeleiksi.

const Voxels := preload("res://scripts/voxels.gd")
const N := 8              # voxelia per ruutu pelialueella
const CHUNK := 3          # ruutua per lohko
const WIDE := 4         # näin monta lohkoa sivulla piirretään yhtenä tasona, kunnes räjähdys rikkoo jonkin niistä
const MARGIN := 14        # taustan leveys ruutuina
const MAX_CRATER := 3     # kuopan syvyys voxeleina

const FLOOR := Color("9a7048")
const SCORCHED := Color("2e2018")
## Ruudun pinta: maa, lautalattia, tie
enum Kind { EARTH, PLANK, ROAD, WATER, DEEP, STONE, GORGE, CAVE }

const SHADER := "
shader_type spatial;
render_mode vertex_lighting, specular_disabled;
uniform sampler2D kinds : filter_nearest;
uniform vec2 size;
uniform vec3 low : source_color;
uniform vec3 high : source_color;
uniform vec3 line : source_color;
uniform vec3 plank : source_color;
varying vec3 world;

float rnd(vec2 p) {
	p = fract(p * vec2(0.1031, 0.1130));
	p += dot(p, p.yx + 33.33);
	return fract((p.x + p.y) * p.x * 17.0);
}

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	vec2 v = floor(world.xz * 8.0 + 0.001);
	vec2 p = v / 8.0;
	int kind = int(texture(kinds, (floor(p) + 0.5) / size).r * 255.0 + 0.5);
	vec3 color;
	if (kind == 6) discard;   // rotko: scenery.gd piirtää seinät
	if (kind == 7) {
		color = vec3(0.012, 0.01, 0.012);
	} else if (kind == 1) {
		float row = floor(v.y / 3.0);
		float along = v.x + row * 5.0;
		float board = rnd(vec2(row, floor(along / 14.0)));
		color = plank * (0.86 + 0.3 * board);
		if (mod(v.y, 3.0) < 0.5 || mod(along, 14.0) < 0.5) color = plank * 0.5;
	} else if (kind == 3 || kind == 4) {
		// Hitaasti liukuvat laineet voxeleina, syvä vesi on tummempaa.
		float flow = floor(TIME * 3.0);
		float wave = sin(p.x * 1.9 + p.y * 2.7 + TIME * 0.7) + sin(p.y * 1.3 - p.x * 2.3 + TIME * 0.5);
		color = kind == 4 ? vec3(0.04, 0.14, 0.23) : vec3(0.11, 0.33, 0.4);
		color *= 1.0 + 0.1 * floor(wave * 1.5);
		if (rnd(vec2(floor((v.x + flow) / 4.0), v.y)) > 0.965) color = mix(color, vec3(0.55, 0.75, 0.8), 0.55);
	} else if (kind == 5) {
		float row = floor(v.y / 5.0);
		float along = v.x + mod(row, 2.0) * 3.0;
		color = vec3(0.3, 0.29, 0.27) * (0.8 + 0.4 * rnd(vec2(row, floor(along / 6.0))));
		if (mod(v.y, 5.0) < 0.5 || mod(along, 6.0) < 0.5) color *= 0.55;
	} else {
		float t = clamp(0.5 + 0.28 * sin(p.x * 0.31 + sin(p.y * 0.23) * 1.7) + 0.28 * sin(p.y * 0.27 + sin(p.x * 0.19) * 2.1), 0.0, 1.0);
		color = mix(low, high, t);
		float band = fract(p.y * 0.62 + sin(p.x * 0.35 + p.y * 0.1) * 0.8 + sin(p.x * 0.11) * 1.3);
		if (kind == 2) {
			color = mix(color, high * 1.1, 0.7);
			if (mod(p.x * 0.7 + p.y * 3.0 + sin(p.x), 1.0) < 0.12) color *= 0.86;
		} else if (band < 0.08) {
			color = mix(color, line, 0.35);
		}
	}
	ALBEDO = color * (1.0 - 0.16 * rnd(v));
}
"

var _size: Vector2i
var _heights: Dictionary = {}   # Vector2i (voxeli) -> syvyys, vain räjäytetyt kohdat
var _burnt: Dictionary = {}
var _image: Image
var _texture: ImageTexture
var _kinds: Dictionary = {}     # Vector2i (ruutu) -> Kind
var _chunks: Dictionary = {}    # Vector2i -> MeshInstance3D
var _planes: Dictionary = {}    # koko -> PlaneMesh
var _wide: Dictionary = {}      # Vector2i (ison tason paikka) -> MeshInstance3D
var _biome: Dictionary
var _noise := FastNoiseLite.new()


## kinds: ruutu -> Kind, puuttuva = maa
func setup(size: Vector2i, kinds: Dictionary, biome: Dictionary) -> void:
	_size = size
	_kinds = kinds
	_biome = biome
	if DisplayServer.get_name() == "headless":
		return  # säännöt eivät tarvitse kuvaa, testit nopeutuvat
	_noise.seed = 11
	_noise.frequency = 0.09
	var image := Image.create(size.x, size.y, false, Image.FORMAT_R8)
	for c: Vector2i in kinds:
		image.set_pixel(c.x, c.y, Color(kinds[c] / 255.0, 0, 0))
	var shader := Shader.new()
	shader.code = SHADER
	var material := ShaderMaterial.new()
	material.shader = shader
	_image = image
	_texture = ImageTexture.create_from_image(image)
	material.set_shader_parameter("kinds", _texture)
	material.set_shader_parameter("size", Vector2(size))
	material.set_shader_parameter("low", biome["low"])
	material.set_shader_parameter("high", biome["high"])
	material.set_shader_parameter("line", biome["line"])
	material.set_shader_parameter("plank", FLOOR)
	for x in ceili(float(size.x) / CHUNK):
		for y in ceili(float(size.y) / CHUNK):
			var chunk := Vector2i(x, y)
			_chunks[chunk] = _add_plane(chunk * CHUNK, CHUNK, material)
			_chunks[chunk].visible = false
			if chunk % WIDE == Vector2i.ZERO:
				_wide[chunk / WIDE] = _add_plane(chunk * CHUNK, CHUNK * WIDE, material)
	_build_canyon()


func _add_plane(from: Vector2i, side: int, material: Material) -> MeshInstance3D:
	var cells := (_size - from).min(Vector2i(side, side))
	if not _planes.has(cells):
		var plane := PlaneMesh.new()
		plane.size = Vector2(cells)
		# Kaksi pistettä ruutua kohti riittää lyhtyjen valolle.
		plane.subdivide_width = cells.x * 2 - 1
		plane.subdivide_depth = cells.y * 2 - 1
		plane.material = material
		_planes[cells] = plane
	var node := MeshInstance3D.new()
	node.mesh = _planes[cells]
	node.position = Vector3(from.x + cells.x / 2.0, 0, from.y + cells.y / 2.0)
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(node)
	return node


## Ruudun pinta vaihtuu kesken taistelun, kun silta romahtaa.
func change(cells: Array, kind: int) -> void:
	for c: Vector2i in cells:
		_kinds[c] = kind
		if _image != null:
			_image.set_pixel(c.x, c.y, Color(kind / 255.0, 0, 0))
	if _texture != null:
		_texture.update(_image)


func crater(center: Vector2i, radius: float) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var middle := (Vector2(center) + Vector2(0.5, 0.5)) * N
	var reach := ceili(radius * N * 1.4)
	var touched := {}
	for x in range(-reach, reach + 1):
		for z in range(-reach, reach + 1):
			var c := Vector2i(middle) + Vector2i(x, z)
			if c.x < 0 or c.y < 0 or c.x >= _size.x * N or c.y >= _size.y * N or _kinds.get(c / N, Kind.EARTH) in [Kind.WATER, Kind.DEEP, Kind.GORGE, Kind.CAVE]:
				continue
			var d := Vector2(x, z).length() / (radius * N) + float(absi(hash(c)) % 100) / 500.0
			if d < 1.35:
				_burnt[c] = true
				touched[c / (N * CHUNK)] = true
			if d < 1.0:
				_heights[c] = maxi(-MAX_CRATER, mini(_heights.get(c, 0), -roundi((1.0 - d) * 4.5)))
	for chunk: Vector2i in touched:
		_split(chunk / WIDE)
		_build_chunk(chunk)


## Iso taso vaihtuu pieniksi lohkoiksi, joista räjähdys muuttaa vain omansa.
func _split(wide: Vector2i) -> void:
	if not _wide.has(wide):
		return
	_wide[wide].queue_free()
	_wide.erase(wide)
	for x in WIDE:
		for y in WIDE:
			var chunk := wide * WIDE + Vector2i(x, y)
			if _chunks.has(chunk):
				_chunks[chunk].visible = true


## Samat värit kuin varjostimessa.
func _color(c: Vector2i) -> Color:
	var p := Vector2(c) / N
	var kind: int = _kinds.get(c / N, Kind.EARTH)
	if kind == Kind.WATER or kind == Kind.DEEP:
		return Color("4b8697") if kind == Kind.WATER else Color("36607a")
	if kind == Kind.GORGE or kind == Kind.CAVE:
		return Color("1a1518")
	if kind == Kind.STONE:
		return Color("928f88")
	if kind == Kind.PLANK:
		if c.y % 3 == 0 or (c.x + c.y / 3 * 5) % 14 == 0:
			return FLOOR.darkened(0.3)
		return FLOOR.darkened(float(absi(hash(Vector2i(c.y / 3, (c.x + c.y / 3 * 5) / 14))) % 3) * 0.05)
	var t := clampf(0.5 + 0.28 * sin(p.x * 0.31 + sin(p.y * 0.23) * 1.7) + 0.28 * sin(p.y * 0.27 + sin(p.x * 0.19) * 2.1), 0.0, 1.0)
	var color: Color = _biome["low"].lerp(_biome["high"], t)
	return color.lerp(_biome["high"].lightened(0.05), 0.7) if kind == Kind.ROAD else color


func _build_chunk(chunk: Vector2i) -> void:
	var surface := Voxels.Surface.new()
	var from := chunk * CHUNK * N
	for x in range(from.x, mini(from.x + CHUNK * N, _size.x * N)):
		for z in range(from.y, mini(from.y + CHUNK * N, _size.y * N)):
			var c := Vector2i(x, z)
			var h: int = _heights.get(c, 0)
			var color := _color(c)
			if _burnt.has(c):
				color = color.lerp(SCORCHED, 0.75)
			color = color.darkened(float(absi(hash(c)) % 100) / 1000.0)
			surface.add_face(Vector3(x, h - 1, z), Vector3.UP, color, 1.0 / N)
			for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
				for y in range(h, _heights.get(c + d, 0)):
					# Naapuri on korkeammalla: piirrä sen reuna tätä ruutua kohti.
					surface.add_face(Vector3(x + d.x, y, z + d.y), Vector3(-d.x, 0, -d.y), _biome["line"], 1.0 / N)
	var mesh := ArrayMesh.new()
	surface.commit(mesh, Voxels.lit_material())
	_chunks[chunk].mesh = mesh
	_chunks[chunk].position = Vector3.ZERO


func _canyon_height(c: Vector2i) -> int:
	# Puolen ruudun voxelit. Lähellä matalaa, kauempana kerroksittain nousevat seinämät.
	var p := Vector2(c) / 2.0
	var outside := maxf(maxf(-p.x, p.x + 0.5 - _size.x), maxf(-p.y, p.y + 0.5 - _size.y))
	if outside < 1.5:
		return 0
	var wild := _noise.get_noise_2d(p.x * 0.8 + 90.0, p.y * 0.8) * 5.0
	return clampi(floori((outside - 3.0) * 0.45 + wild), 0, 7)


## Taustan kanjoni neljänä palana, jotta näkymän ulkopuolista ei piirretä.
func _build_canyon() -> void:
	var heights := {}
	var low := Vector2i(-MARGIN, -MARGIN) * 2
	var high := (_size + Vector2i(MARGIN, MARGIN)) * 2
	var inside := Rect2i(Vector2i.ZERO, _size * 2)
	for x in range(low.x - 1, high.x + 1):
		for z in range(low.y - 1, high.y + 1):
			var c := Vector2i(x, z)
			heights[c] = 0 if inside.has_point(c) else _canyon_height(c)
	for area: Rect2i in [
			Rect2i(low, Vector2i(high.x - low.x, -low.y)), Rect2i(low.x, _size.y * 2, high.x - low.x, MARGIN * 2),
			Rect2i(low.x, 0, -low.x, _size.y * 2), Rect2i(_size.x * 2, 0, MARGIN * 2, _size.y * 2)]:
		var surface := Voxels.Surface.new()
		var strata: Array = _biome["strata"]
		for x in range(area.position.x, area.end.x):
			for z in range(area.position.y, area.end.y):
				var c := Vector2i(x, z)
				var h: int = heights[c]
				var shade := float(absi(hash(c)) % 100) / 700.0
				var color: Color = _biome["low"].lerp(_biome["high"], clampf(_noise.get_noise_2d(x * 0.3 + 50.0, z * 0.3) * 1.2 + 0.5, 0.0, 1.0))
				surface.add_face(Vector3(x, h - 1, z), Vector3.UP, color.darkened(0.06 + shade), 0.5)
				for d: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
					for y in range(heights.get(c + d, h), h):
						surface.add_face(Vector3(x, y, z), Vector3(d.x, 0, d.y), strata[y % 4], 0.5)
		var mesh := ArrayMesh.new()
		surface.commit(mesh, Voxels.lit_material())
		var node := MeshInstance3D.new()
		node.mesh = mesh
		node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(node)
