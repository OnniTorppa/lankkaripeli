extends "res://scripts/prop.gd"
## Lehmä (kohta 148): sitä voi ampua kuin estettä, mutta se ei anna suojaa eikä peitä näkyvyyttä.
## Lehmät eivät siis ole grid.props-listassa, vaan ruutu on varattu grid.blocked-listassa.

var herd: Dictionary         # lauma, ks. battle.gd _herds
var scared := 0              # montako kierrosta se vielä pakenee
var fear := Vector3i.ZERO    # mistä päin säikähdys tuli


func _init(at: Vector3i, its_herd: Dictionary) -> void:
	super("h", at)
	herd = its_herd


func height() -> float:
	return 1.15


func scare(at: Vector3i, rounds: int) -> void:
	scared = rounds
	fear = at
