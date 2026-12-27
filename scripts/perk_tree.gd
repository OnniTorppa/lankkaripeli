extends Control
## Perkkipuu oikeana puuna: ensimmäinen perkki on rungon tyvessä ja oksat kasvavat ylöspäin (rules.json "at").
## Survival on tammi, Crafting mänty, Social kukkiva poppeli ja tappopuu kuollut puu.

const Lang := preload("res://scripts/lang.gd")
const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Ui := preload("res://scripts/ui.gd")

signal picked(id: String)

const LEARNED := Color("8fb84e")
const PAPER := Color("f2e8cf")
const DOT := 4.0
const TOP := 44.0
const BOTTOM := 40.0
const KINDS := {
	"survival": {"trunk": 9.0, "bark": ["7a5434", "5e3e26", "452c1a"], "leaf": ["6b9a3c", "4f7a2e", "3c6024"], "flower": ["e8c848"], "ground": ["7a8a40", "64742f"]},
	"craft": {"trunk": 6.5, "bark": ["9a6238", "7c4a2a", "5a341e"], "leaf": ["3f7048", "2e5a3a", "24462e"], "flower": ["8a5a34"], "ground": ["7a8a40", "64742f"]},
	"social": {"trunk": 5.0, "bark": ["b8a888", "968668", "6e6048"], "leaf": ["94b858", "7aa848", "5e8a38"], "flower": ["f2a8b8", "ffffff", "e87898"], "ground": ["8a9a48", "728238"]},
	"kill": {"trunk": 7.0, "bark": ["4a423e", "332c2a", "1e1918"], "leaf": ["ffb040", "e8641c", "b03414"], "flower": ["ffe080"], "ground": ["8a7a68", "6e6052"]},
}
const COLORS := {"k": "1a1614", "g": "3a3634", "o": "d08828", "y": "ffd860", "w": "8a5a30", "s": "a8b0b8", "d": "68707a", "r": "c8a468", "b": "94743e", "l": "fff4b0"}
const CROW := ["..gg......", ".gkkg.....", "ookyk.....", "..kkkkg...", "..gkkkkkg.", "...kkkkkkk", "....kkk.kk", "....o.o..."]
const AXE := ["ss......", "sss.....", "dsssw...", "ddsswww.", ".dd..www", "......ww"]
const ROPE := ["...b...", "...b...", "..bbb..", ".brrrb.", "br...rb", "rb...br", "br...rb", "rb...br", ".brrrb.", "..bbb.."]
const HAMMER := ["...b...", "...w...", "...w...", "...w...", "...w...", "...w...", "ddddddd", "sssssss", "dd...dd"]
const LANTERN := ["...k...", "..kkk..", ".kkkkk.", ".kylyk.", ".kllly.", ".kllly.", ".kylyk.", ".kkkkk."]

var cell := Vector2(163, 96)
var box_size := Vector2(148, 38)
## Kirjan sivulla oma tausta jää pois.
var on_page := false
static var _grown: Dictionary = {}   # valmiiksi piirretyt puut
var _tree: String
var _known: Array
var _grave: bool
var _free: bool
var _rows := 5
var _picture: Image
var _marks: PackedInt32Array     # pisteen viimeksi värittäneen oksan numero
var _limbs := 0
var _texture: ImageTexture
var _paths: Dictionary = {}      # perkki -> oksan pisteet
var _thick: Dictionary = {}      # perkki -> oksan paksuus sen kohdalla


## grave: kuolleen hahmon perkit, joita vain katsellaan. free: testihahmon perkit, joita voi muuttaa.
func _init(tree: String, selected: String, grave: Variant = null, free := false) -> void:
	_tree = tree
	_free = free
	_grave = grave != null
	_known = grave if _grave else Campaign.state["perks"]
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	if tree == "kill":
		cell = Vector2(118, 62)
		box_size = Vector2(111, 34)
	var columns := 0
	for id: String in _ids():
		var at: Array = Rules.section("perks")[id]["at"]
		columns = maxi(columns, int(at[0]) + 1)
		_rows = maxi(_rows, int(at[1]) + 1)
	custom_minimum_size = Vector2(columns, _rows) * cell + Vector2(0, TOP + BOTTOM)
	for id: String in _ids():
		_add_plate(id, id == selected)


## Perkin nimikyltti oksan haarassa.
func _add_plate(id: String, chosen: bool) -> void:
	var perk: Dictionary = Rules.section("perks")[id]
	var levels := int(perk.get("levels", 1))
	var words: String = Lang.t(perk["name"]) + ("  %d/%d" % [_known.count(id), levels] if levels > 1 else "")
	var button := Ui.button(words, func() -> void: picked.emit(id), true, 14 if _tree != "kill" else 12)
	button.name = id
	button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	button.position = _middle(id) - box_size / 2.0
	button.size = box_size
	var fill := Color(PAPER, 0.93)          # lukittu: haalea lappu ilman reunaa paljaalla oksalla
	var border := Color(PAPER, 0.0)
	var ink := Color("5a4632")
	if id in _known:
		fill = Color("7a2410") if _tree == "kill" else Color("3a5222")
		border = Color("ff9a30") if _tree == "kill" else LEARNED
		ink = Color("fff0d0")
	elif is_open(id):
		fill = Color("fff6dc")
		border = Color("6a4628")
		ink = Color("2a1a10")
	if chosen:
		border = Color("e8a010")
	for look: Array in [["normal", fill], ["hover", fill.lightened(0.12)], ["pressed", fill.darkened(0.1)]]:
		button.add_theme_stylebox_override(look[0], Ui.box(look[1], border, 4 if chosen else 2, 4 if _tree != "kill" else 1))
	for part in ["font_color", "font_hover_color", "font_pressed_color"]:
		button.add_theme_color_override(part, ink)
	button.add_theme_constant_override("outline_size", 0)
	var length := button.get_theme_default_font().get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, 14 if _tree != "kill" else 12).x
	if border.a == 0.0 and length < box_size.x - 24.0:   # lukitun lappu peittää oksaa mahdollisimman vähän
		button.size = Vector2(length + 14.0, 24.0)
		button.position = _middle(id) - button.size / 2.0
	add_child(button)


func is_open(id: String) -> bool:
	return (_free or not _grave) and Campaign.is_open(id, _known)


func _ids() -> Array:
	return Rules.section("perks").keys().filter(func(id: String) -> bool: return Rules.section("perks")[id]["tree"] == _tree)


## Perkin paikka: rivi 0 on alimpana.
func _middle(id: String) -> Vector2:
	var at: Array = Rules.section("perks")[id]["at"]
	return Vector2((at[0] + 0.5) * cell.x, TOP + (_rows - at[1] - 0.5) * cell.y)


func _draw() -> void:
	if not on_page:
		draw_rect(Rect2(Vector2.ZERO, custom_minimum_size), PAPER)
	if _texture == null:
		var key := hash([_tree, _known, _free or not _grave])
		if not _grown.has(key):
			_grow()
			if _grown.size() > 7:
				_grown.clear()
			_grown[key] = ImageTexture.create_from_image(_picture)
		_texture = _grown[key]
	draw_texture_rect(_texture, Rect2(Vector2.ZERO, Vector2(_texture.get_size()) * DOT), false)


# --- Puun piirto. Yksi piste on 4 kuvapistettä ---

func _grow() -> void:
	var size_in_dots := (custom_minimum_size / DOT).ceil()
	_picture = Image.create(int(size_in_dots.x), int(size_in_dots.y), false, Image.FORMAT_RGBA8)
	_marks.resize(_picture.get_width() * _picture.get_height())
	var kind: Dictionary = KINDS[_tree]
	var ids := _ids()
	ids.sort_custom(func(a: String, b: String) -> bool: return Rules.section("perks")[a]["at"][1] < Rules.section("perks")[b]["at"][1])
	var root: String = ids[0]
	var foot := Vector2(_middle(root).x / DOT, size_in_dots.y - 5.0)
	_ground(foot, kind)
	for id: String in ids:
		var needs: String = Rules.section("perks")[id]["needs"]
		if needs == "":
			_thick[id] = float(kind["trunk"])
			_paths[id] = _path(foot, _middle(id) / DOT)
		else:
			var straight: bool = Rules.section("perks")[id]["at"][0] == Rules.section("perks")[needs]["at"][0]
			_thick[id] = maxf(1.3, _thick[needs] * (0.74 if straight else 0.52))
			_paths[id] = _path(_middle(needs) / DOT, _middle(id) / DOT)
	var top_down := ids.duplicate()
	top_down.reverse()
	for id: String in top_down:
		_twigs(id, kind)
	for id: String in top_down:
		var needs: String = Rules.section("perks")[id]["needs"]
		var from: float = _thick[id] * 1.35 if needs == "" else minf(_thick[needs], _thick[id] * 1.3)
		_limb(_paths[id], from, _thick[id], kind, _tree == "kill" and id in _known)
	for side: float in [-1.0, 1.0]:   # juuret
		_limb(_path(foot + Vector2(0, -3), foot + Vector2(side * kind["trunk"] * 2.3, 1.5)), kind["trunk"] * 0.6, 1.0, kind, false)
	if _tree == "craft":              # männyn latva
		var tip := Vector2(foot.x, _middle("slug").y / DOT)
		_limb(_path(tip, tip + Vector2(0, -30)), 2.0, 0.6, kind, false)
		for i in 7:
			for side: float in [-1.0, 1.0]:
				var at := tip + Vector2(0, -28 + i * 3)
				_limb(_path(at, at + Vector2(side * (2.0 + i * 1.6), 2.0)), 0.9, 0.5, kind, false)
	for id: String in ids:
		if id in _known:
			_leaves(id, kind)
		elif is_open(id):
			_bud(id)
	_ornaments(foot)


func _dot(x: int, y: int, color: Color) -> void:
	if x >= 0 and y >= 0 and x < _picture.get_width() and y < _picture.get_height():
		_picture.set_pixel(x, y, color)


## Sama arvonta joka piirrolla.
static func _noise(x: int, y: int) -> int:
	return absi(hash(Vector2i(x, y)))


func _path(a: Vector2, b: Vector2) -> Array:
	var turn := Vector2(lerpf(a.x, b.x, 0.8), lerpf(a.y, b.y, 0.2))      # tammi: leveät kaaret
	if _tree == "craft":
		turn = Vector2(b.x, lerpf(a.y, b.y, -0.05))                      # mänty: oksat lähtevät vaakaan
	elif _tree == "social":
		turn = Vector2(lerpf(a.x, b.x, 0.95), lerpf(a.y, b.y, 0.5))      # poppeli: oksat nousevat pystyyn
	var out: Array = []
	var steps := maxi(4, int(a.distance_to(b) * 1.3))
	for i in steps + 1:
		var t := float(i) / steps
		var p := a.lerp(turn, t).lerp(turn.lerp(b, t), t)
		if _tree == "kill":   # kuollut puu: kulmikkaat, kiertyneet oksat
			var knee := a.lerp(b, 0.55) + Vector2((b.x - a.x) * 0.22, 0.0) + Vector2(2.5 if _noise(int(b.x), int(b.y)) % 2 == 0 else -2.5, 0.0)
			p = a.lerp(knee, t / 0.55) if t < 0.55 else knee.lerp(b, (t - 0.55) / 0.45)
		out.append(p)
	return out


## hot: opittu oksa kuolleessa puussa hehkuu hiilloksena.
## Oksa käydään läpi kärjestä tyveen ja jokainen piste väritetään vain kerran, muuten paksu runko pysäyttäisi pelin.
func _limb(path: Array, from: float, to: float, kind: Dictionary, hot: bool) -> void:
	var bark: Array = kind["bark"].map(func(code: String) -> Color: return Color(code))
	var ember: Array = kind["leaf"].map(func(code: String) -> Color: return Color(code))
	var wide := _picture.get_width()
	var high := _picture.get_height()
	_limbs += 1
	for i in range(path.size() - 1, -1, -1):
		var p: Vector2 = path[i]
		var r := lerpf(from, to, float(i) / maxi(1, path.size() - 1))
		var reach := ceili(r)
		var way: Vector2 = path[mini(i + 1, path.size() - 1)] - path[maxi(i - 1, 0)]
		var lit := way.normalized().orthogonal()      # valo tulee ylhäältä vasemmalta
		if lit.dot(Vector2(-0.6, -0.8)) < 0.0:
			lit = -lit
		var middle := Vector2i(roundi(p.x), roundi(p.y))
		for x in range(maxi(0, middle.x - reach), mini(wide, middle.x + reach + 1)):
			for y in range(maxi(0, middle.y - reach), mini(high, middle.y + reach + 1)):
				if _marks[y * wide + x] == _limbs:
					continue
				var dx := x - middle.x
				var dy := y - middle.y
				var far := Vector2(dx, dy).length()
				if far > r:
					continue
				_marks[y * wide + x] = _limbs
				var shade := 1
				var side := lit.dot(Vector2(dx, dy))
				if side > r * 0.35:
					shade = 0
				elif side < -r * 0.4:
					shade = 2
				if _noise(x, y / 4) % 5 == 0:
					shade = mini(2, shade + 1)
				var color: Color = bark[shade]
				if hot and far < r * 0.75 and _noise(x, y) % 4 > 0:
					color = ember[_noise(x + 3, y / 2) % 3]
				_picture.set_pixel(x, y, color)


## Paljaita sivuoksia jokaisen haaran ympärille.
func _twigs(id: String, kind: Dictionary) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(id)
	var path: Array = _paths[id]
	var last := box_size / DOT / 2.0
	for i in 3 if _tree != "craft" else 4:
		var side := -1.0 if (i + dice.randi_range(0, 1)) % 2 == 0 else 1.0
		var start: Vector2 = path[int(path.size() * dice.randf_range(0.45, 0.95))]
		var end := path[-1] + Vector2(side * dice.randf_range(last.x * 0.5, last.x + 2.0), -dice.randf_range(last.y + 2.0, last.y + 6.0)) as Vector2
		if _tree == "craft":
			end = start + Vector2(side * dice.randf_range(6, 13), dice.randf_range(-1, 3))
		_limb(_path(start, end), minf(1.4, _thick[id] * 0.6), 0.5, kind, _tree == "kill" and id in _known)


## Opittu perkki: elävään oksaan lehtiä ja kukkia, kuolleeseen kipinöitä. Tasot näkyvät määränä.
func _leaves(id: String, kind: Dictionary) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = hash(id) + 7
	var full := float(_known.count(id)) / int(Rules.section("perks")[id].get("levels", 1))
	var c := _middle(id) / DOT
	var half := box_size / DOT / 2.0
	if _tree == "kill":
		for i in int(22 * full):
			var at := c + Vector2(dice.randf_range(-half.x - 2, half.x + 2), dice.randf_range(-half.y - 5, half.y + 3))
			_dot(int(at.x), int(at.y), Color(kind["leaf"][dice.randi_range(0, 1)] if i % 5 > 0 else kind["flower"][0]))
		return
	for i in int(34 * full):
		var turn := dice.randf() * TAU
		var at := c + Vector2(cos(turn) * (half.x + 0.5), sin(turn) * (half.y + 2.0) - 0.5)
		if _tree == "craft":
			_needles(at, dice, kind)
			continue
		var r := dice.randf_range(1.6, 3.2)
		for dx in range(-4, 5):
			for dy in range(-4, 5):
				if Vector2(dx, dy).length() <= r:
					var x := int(at.x) + dx
					var y := int(at.y) + dy
					_dot(x, y, Color(kind["leaf"][clampi(int(dy > 0) + _noise(x, y) % 2, 0, 2)]))
	for i in int((14 if _tree == "social" else 5) * full):
		var turn := dice.randf() * TAU
		var at := Vector2i(c + Vector2(cos(turn) * (half.x + 1.0), sin(turn) * (half.y + 2.5)))
		var color := Color(kind["flower"][dice.randi_range(0, kind["flower"].size() - 1)])
		for part: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
			_dot(at.x + part.x, at.y + part.y, color)


## Männyn neulastupsu: leveä alhaalta, kapea ylhäältä.
func _needles(at: Vector2, dice: RandomNumberGenerator, kind: Dictionary) -> void:
	var high := dice.randi_range(3, 5)
	for row in high:
		for dx in range(-row, row + 1):
			var x := int(at.x) + dx
			var y := int(at.y) - high / 2 + row
			_dot(x, y, Color(kind["leaf"][2 if row == high - 1 else _noise(x, y) % 2]))


## Avoin perkki: silmu oksan kärjessä tai kipinä kuolleessa puussa.
func _bud(id: String) -> void:
	var c := Vector2i(_middle(id) / DOT) - Vector2i(0, int(box_size.y / DOT / 2.0) + 3)
	if _tree == "kill":
		for part: Vector2i in [Vector2i(0, -2), Vector2i(0, 2), Vector2i(-2, 0), Vector2i(2, 0)]:
			_dot(c.x + part.x, c.y + part.y, Color("e8641c"))
			_dot(c.x + part.x / 2, c.y + part.y / 2, Color("ffb040"))
		_dot(c.x, c.y, Color("fff0a0"))
		return
	for y in range(-3, 3):
		for x in range(-2, 3):
			if absi(x) <= [0, 1, 1, 2, 2, 1][y + 3]:
				_dot(c.x + x, c.y + y, Color("e87898") if y < -1 and _tree == "social" else Color("a8c850") if x <= 0 else Color("7aa038"))


func _ground(foot: Vector2, kind: Dictionary) -> void:
	var wide := _picture.get_width() * 0.32
	for x in range(int(foot.x - wide), int(foot.x + wide)):
		var far := absf(x - foot.x) / wide
		var top := int(foot.y + far * far * 5.0) - _noise(x, 1) % 2
		for y in range(top, _picture.get_height()):
			_dot(x, y, Color(kind["ground"][int(y > top + 1 or _noise(x, y) % 4 == 0)]))
		if _noise(x, 9) % 7 == 0 and _tree != "kill":
			_dot(x, top - 1, Color(kind["ground"][0]))


func _stamp(shape: Array, at: Vector2) -> void:
	for y in shape.size():
		for x: int in shape[y].length():
			if shape[y][x] != ".":
				_dot(int(at.x) + x, int(at.y) + y, Color(COLORS[shape[y][x]]))


## Oksan kohta, johon jokin ripustetaan.
func _hang(id: String, along: float) -> Vector2:
	return _paths[id][int((_paths[id].size() - 1) * along)] + Vector2(-3, _thick[id] * 0.9) if _paths.has(id) else Vector2(-99, -99)


func _ornaments(foot: Vector2) -> void:
	match _tree:
		"craft":
			_stamp(AXE, foot + Vector2(3, -9))
			_stamp(ROPE, _hang("kototnt", 0.55))
			_stamp(HAMMER, _hang("levy", 0.55))
		"social":
			for spot: Array in [["tinkija", 0.4], ["toveri", 0.45], ["legenda", 0.5], ["palkkion", 0.5]]:
				_stamp(LANTERN, _hang(spot[0], spot[1]))
		"kill":
			for hole: Vector2 in [Vector2(-3, -5), Vector2(2, -2), Vector2(4, -16), Vector2(-2, -19)]:
				var at := Vector2i(foot + hole)
				for part: Vector2i in [Vector2i.ZERO, Vector2i.RIGHT, Vector2i.DOWN, Vector2i.ONE]:
					_dot(at.x + part.x, at.y + part.y, Color("0a0808"))
				_dot(at.x - 1, at.y - 1, Color("9a8a78"))
			var top := _middle("hiljainen") / DOT
			var perch := top + Vector2(box_size.x / DOT * 0.5 + 9.0, -5.0)
			_limb(_path(top, perch), 1.4, 0.8, KINDS["kill"], false)
			_stamp(CROW, perch + Vector2(-5, -8))