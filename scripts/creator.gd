extends Control
## Hahmon luonti: hahmo isona vasemmalla, valinnat oikealla. Muutokset näkyvät heti.
## limited: vain hiukset, parta ja vaatteet voi vaihtaa (kaupungissa).

const Looks := preload("res://scripts/looks.gd")
const Ui := preload("res://scripts/ui.gd")
const Unit := preload("res://scripts/unit.gd")
const Voxels := preload("res://scripts/voxels.gd")

signal done(look: Dictionary)
signal cancelled

var look: Dictionary
var _woman: bool
var _limited: bool
var _first: Dictionary
var _weapons: Array
var _view := SubViewport.new()
var _pivot := Node3D.new()
var _figure: Unit
var _rows := VBoxContainer.new()
var _dice := RandomNumberGenerator.new()


func _init(person: Dictionary, limited := false, weapons: Array = ["revolver"]) -> void:
	_woman = person.get("woman", false)
	_limited = limited
	_weapons = weapons
	look = Looks.clean(person.get("look"), _woman)
	_first = look.duplicate()
	_dice.randomize()
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func _ready() -> void:
	var back := ColorRect.new()
	back.color = Color("2a1a10")
	back.set_anchors_preset(Control.PRESET_FULL_RECT)
	back.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(back)
	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side: String in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 28)
	add_child(margin)
	var halves := HBoxContainer.new()
	halves.add_theme_constant_override("separation", 28)
	margin.add_child(halves)

	var window := SubViewportContainer.new()
	window.stretch = true
	window.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	window.gui_input.connect(_turn)
	halves.add_child(window)
	_view.own_world_3d = true
	window.add_child(_view)
	_stage()

	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", Ui.box(Color(0.16, 0.1, 0.06), Color("a87a44"), 4, 22))
	halves.add_child(frame)
	var content := VBoxContainer.new()
	content.add_theme_constant_override("separation", 12)
	frame.add_child(content)
	content.add_child(Ui.label("Hiukset ja vaatteet" if _limited else "Millainen hahmosi on?", 32, Ui.GOLD))
	content.add_child(Ui.label("Ulkonäkö ei vaikuta peliin. Käännä hahmoa vetämällä hiirellä." if _limited else "Ulkonäkö ei vaikuta peliin. Hiukset ja vaatteet voi vaihtaa myöhemmin kaupungissa.\nKäännä hahmoa vetämällä hiirellä.", 16, Ui.FADED.lightened(0.25)))
	_rows.add_theme_constant_override("separation", 8)
	_rows.size_flags_vertical = Control.SIZE_EXPAND_FILL
	content.add_child(_rows)
	content.add_child(Ui.row([Ui.button("Arvo hahmo", shuffle), Ui.button("Palauta", reset)]))
	var ready_button := Ui.button("Valmis", finish, true, 24)
	ready_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	content.add_child(Ui.row([Ui.button("Takaisin", func() -> void: cancelled.emit(), true, 24), ready_button]))
	refresh()


## Valot, kamera ja alusta.
func _stage() -> void:
	var camera := Camera3D.new()
	camera.fov = 30
	camera.position = Vector3(0, 1.25, -4.6)
	camera.rotation = Vector3(deg_to_rad(-5), PI, 0)
	_view.add_child(camera)
	for part: Array in [[Vector3(-35, 150, 0), 0.9], [Vector3(-20, -140, 0), 0.35]]:
		var light := DirectionalLight3D.new()
		light.rotation_degrees = part[0]
		light.light_energy = part[1]
		_view.add_child(light)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("6a4a30")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color("fff0dc")
	world.environment.ambient_light_energy = 0.6
	_view.add_child(world)
	var floor_voxels := {}
	Voxels.box(floor_voxels, Vector3i(-8, -1, -8), Vector3i(16, 1, 16), Color("8a6238"))
	_pivot.add_child(Voxels.build(floor_voxels, Voxels.PERSON_SIZE, Vector3.ZERO))
	_pivot.rotation.y = -0.45
	_view.add_child(_pivot)


func _turn(event: InputEvent) -> void:
	if event is InputEventMouseMotion and event.button_mask & MOUSE_BUTTON_MASK_LEFT:
		_pivot.rotation.y += event.relative.x * 0.012


func refresh() -> void:
	if _figure != null:
		_figure.queue_free()
	_figure = Unit.new()
	_figure.setup("player", Vector3i.ZERO, Voxels.person(Looks.model({"woman": _woman, "look": look})), Color.WHITE)
	_pivot.add_child(_figure)
	_figure.position = Vector3.ZERO
	_figure.hide_marker()
	_figure.arm(_weapons.duplicate(), "", [], Voxels.guns())
	_figure.tnt = 0
	_figure.show_tnt()
	for old in _rows.get_children():
		old.queue_free()
	for row: Array in Looks.ROWS:
		var names := Looks.options(row[1], _woman)
		if (row[1] != "" and names.is_empty()) or (_limited and row[4]):
			continue
		var parts: Array = [Ui.label(row[0], 19, Ui.PAPER, 110)]
		if row[1] != "":
			var name_label := Ui.label(names[look[row[1]]], 19, Ui.GOLD.lightened(0.2), 190)
			name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			parts.append_array([Ui.button("<", step.bind(row[1], -1), true, 17), name_label, Ui.button(">", step.bind(row[1], 1), true, 17)])
		else:
			var gap := Control.new()
			gap.custom_minimum_size.x = 270
			parts.append(gap)
		var colors := Ui.row(row[3].map(func(color: String) -> Button: return _swatch(row[2], color)), 5)
		parts.append(colors)
		# Himmeä: väri ei näy nykyisellä valinnalla.
		if (row[1] in ["beard", "scarf", "hat"] and look[row[1]] == "ei") or (row[1] == "top" and look["top"] == "liivi"):
			colors.modulate.a = 0.35
		_rows.add_child(Ui.row(parts, 10))


func _swatch(key: String, color: String) -> Button:
	var out := Button.new()
	out.custom_minimum_size = Vector2(32, 32)
	out.focus_mode = Control.FOCUS_NONE
	out.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var chosen: bool = look[key] == color
	for state: String in ["normal", "hover", "pressed"]:
		out.add_theme_stylebox_override(state, Ui.box(Color(color), Ui.GOLD if chosen else (Ui.PAPER if state == "hover" else Ui.INK), 4 if chosen else 2, 0))
	out.pressed.connect(paint.bind(key, color))
	return out


func step(key: String, by: int) -> void:
	var ids: Array = Looks.options(key, _woman).keys()
	look[key] = ids[posmod(ids.find(look[key]) + by, ids.size())]
	refresh()


## Parta seuraa hiusten väriä, kunnes sille valitaan oma.
func paint(key: String, color: String) -> void:
	if key == "hair_color" and look["beard_color"] == look["hair_color"]:
		look["beard_color"] = color
	look[key] = color
	refresh()


func shuffle() -> void:
	look = Looks.roll(_dice, _woman, look if _limited else {})
	refresh()


func reset() -> void:
	look = _first.duplicate()
	refresh()


func finish() -> void:
	done.emit(look)
