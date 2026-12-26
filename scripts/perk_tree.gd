extends Control
## Perkkipuu: perkit ruudukossa (rules.json "at") ja viivat edeltävään perkkiin.

const Rules := preload("res://scripts/rules.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Ui := preload("res://scripts/ui.gd")

signal picked(id: String)

const LEARNED := Color("8fb84e")

var cell := Vector2(163, 78)
var box_size := Vector2(154, 52)
var _tree: String
var _known: Array
var _grave: bool
var _free: bool


## grave: kuolleen hahmon perkit, joita vain katsellaan. free: testihahmon perkit, joita voi muuttaa.
func _init(tree: String, selected: String, grave: Variant = null, free := false) -> void:
	_tree = tree
	_free = free
	_grave = grave != null
	_known = grave if _grave else Campaign.state["perks"]
	if tree == "kill":
		cell = Vector2(118, 57)
		box_size = Vector2(111, 43)
	var size_in_cells := Vector2.ZERO
	for id: String in _ids():
		var perk: Dictionary = Rules.section("perks")[id]
		var levels := int(perk.get("levels", 1))
		var words: String = perk["name"] + ("  %d/%d" % [_known.count(id), levels] if levels > 1 else "")
		var button := Ui.button(words, func() -> void: picked.emit(id), true, 14 if tree != "kill" else 12)
		button.name = id
		button.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		button.position = _corner(id)
		button.size = box_size
		var border := Color("5a4732")
		var known: bool = id in _known
		var open: bool = (_free or not _grave) and Campaign.is_open(id, _known)
		if open:
			border = Ui.PAPER
		elif known:
			border = LEARNED
		if id == selected:
			border = Ui.GOLD
		var fill := Color("41552a") if known else (Color("5a3a22") if open else Color("2b2018"))
		button.add_theme_stylebox_override("normal", Ui.box(fill, border, 4 if id == selected else 2, 5 if tree != "kill" else 2))
		button.add_theme_color_override("font_color", Ui.PAPER if known or open else Ui.FADED)
		add_child(button)
		size_in_cells = size_in_cells.max(Vector2(perk["at"][0] + 1, perk["at"][1] + 1))
	custom_minimum_size = size_in_cells * cell


func _ids() -> Array:
	return Rules.section("perks").keys().filter(func(id: String) -> bool: return Rules.section("perks")[id]["tree"] == _tree)


func _corner(id: String) -> Vector2:
	var at: Array = Rules.section("perks")[id]["at"]
	return Vector2(at[0], at[1]) * cell + (cell - box_size) / 2.0


func _draw() -> void:
	for id: String in _ids():
		var needs: String = Rules.section("perks")[id]["needs"]
		if needs == "":
			continue
		var a := _corner(needs) + Vector2(box_size.x / 2.0, box_size.y)
		var b := _corner(id) + Vector2(box_size.x / 2.0, 0)
		var middle := (a.y + b.y) / 2.0
		var color := LEARNED if id in _known else Color("7a6248")
		draw_polyline(PackedVector2Array([a, Vector2(a.x, middle), Vector2(b.x, middle), b]), color, 3.0)
