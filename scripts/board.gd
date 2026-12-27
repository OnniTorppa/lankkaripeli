extends RefCounted
## Etsintäkuulutustaulu saluunan kuistilla: malli kaupunkiin ja lappujen näkymä.

const Lang := preload("res://scripts/lang.gd")
const Ui := preload("res://scripts/ui.gd")
const Voxels := preload("res://scripts/voxels.gd")
const Book := preload("res://scripts/book.gd")
const Poster := preload("res://scripts/poster.gd")

const PAPER := Color("e2cd9c")
const INK := Color("3a2412")
const SPOT := AABB(Vector3(3.4, 0.35, 11.9), Vector3(2.2, 1.5, 0.45))   # kuistin tolppien välissä, kadun puolella


const LIMIT := 10      # lappuja taululla, sen jälkeen tulee kirja


## Taulu, jossa on pieni lappu jokaisesta kuulutuksesta, tai naulattu kirja.
static func model(count: int) -> Dictionary:
	var v := {}
	var wood := Color("6b4326")
	for y in 17:
		Voxels.box(v, Vector3i(0, y, 0), Vector3i(26, 1, 1), wood.darkened(0.18 if y % 4 == 0 else 0.05 * (y % 3)))
	Voxels.box(v, Vector3i(-1, 17, 0), Vector3i(28, 1, 2), wood.darkened(0.35))
	Voxels.box(v, Vector3i(-1, -1, 0), Vector3i(28, 1, 2), wood.darkened(0.35))
	if count > LIMIT:
		Voxels.box(v, Vector3i(1, 1, 1), Vector3i(24, 15, 1), Color("2c2018"))
		for x: int in [2, 14]:
			Voxels.box(v, Vector3i(x, 2, 2), Vector3i(10, 13, 1), Color("f4f2ec"))
			for y: int in [3, 9]:
				Voxels.box(v, Vector3i(x + 1, y + 1, 2), Vector3i(3, 4, 1), Color("4a4a4a"))
				for line in 3:
					Voxels.box(v, Vector3i(x + 5, y + line * 2, 2), Vector3i(4, 1, 1), Color("8a8a88"))
		Voxels.box(v, Vector3i(12, 7, 2), Vector3i(2, 2, 3), Color("7a7e86"))   # naula
		return v
	for i in count:
		var at := Vector3i(1 + (i % 5) * 5, 9 - (i / 5) * 8 + (i * 5) % 2, 1)
		Voxels.box(v, at, Vector3i(4, 7, 1), PAPER.darkened(0.06 * (i % 3)))
		Voxels.box(v, at + Vector3i(1, 3, 0), Vector3i(2, 3, 1), Color("8a6238"))
		Voxels.box(v, at + Vector3i(1, 1, 0), Vector3i(2, 1, 1), INK)
	return v


## Lisää taulun kaupunkiin. Palauttaa mallin, jotta sen voi vaihtaa määrän muuttuessa.
static func add_to(town: Node3D, count: int) -> Node3D:
	var mesh := Voxels.build(model(count), 1.0 / 12.0, Vector3.ZERO, false)
	mesh.position = Vector3(3.42, 0.5, 12.0)
	town.add_child(mesh)
	return mesh


## zoom(lappu, mustavalkoinen) näyttää kuulutuksen isona.
static func fill(box: Control, posters: Array, zoom: Callable, show_map: Callable) -> void:
	if posters.is_empty():
		box.add_child(Ui.label(Lang.t("Taulu on tyhjä. Ketään ei etsitä juuri nyt."), 21))
		return
	if posters.size() > LIMIT:
		box.add_child(Book.new(posters, zoom, show_map))
		return
	var table := GridContainer.new()
	table.columns = 5
	table.add_theme_constant_override("h_separation", 12)
	table.add_theme_constant_override("v_separation", 6)
	box.add_child(table)
	for poster: Dictionary in posters:
		var sheet := Poster.small(poster, 206.0)
		Poster.clickable(sheet, zoom.bind(poster, false))
		table.add_child(sheet)
