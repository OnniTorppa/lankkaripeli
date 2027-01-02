extends HBoxContainer
## Tehtäväkirja ilmoitustaululla (kohta 202): tehtävä hyväksytään täällä, ja vasta sitten se näkyy kartalla.

const Lang := preload("res://scripts/lang.gd")
const Ui := preload("res://scripts/ui.gd")
const Campaign := preload("res://scripts/campaign.gd")

var _list := VBoxContainer.new()
var _page := VBoxContainer.new()
var _shown := 0


func _init() -> void:
	add_theme_constant_override("separation", 40)
	_list.add_theme_constant_override("separation", 6)
	_list.custom_minimum_size.x = 560
	_page.add_theme_constant_override("separation", 8)
	_page.custom_minimum_size = Vector2(420, 480)
	add_child(_list)
	add_child(_page)
	show_job(0)


func show_job(i: int) -> void:
	var all: Array = Campaign.state["missions"]
	_shown = clampi(i, 0, all.size() - 1)
	for old in _list.get_children() + _page.get_children():
		old.get_parent().remove_child(old)
		old.queue_free()
	_list.add_child(Ui.label(Lang.f("Hyväksytty %d / %d", [Campaign.taken().size(), Campaign.MAX_TAKEN]), 21, Ui.GOLD))
	for n in all.size():
		var m: Dictionary = all[n]
		var line := Ui.button(("✓ " if m.get("taken", false) else "") + str(m["place"]), show_job.bind(n), n != _shown, 20)
		line.custom_minimum_size.x = 330
		line.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var skulls := Ui.Skulls.new(int(m["difficulty"]), 3.0, Campaign.elite_of(m))
		skulls.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		_list.add_child(Ui.row([line, skulls]))
	if all.is_empty():
		return
	var job: Dictionary = all[_shown]
	load("res://scripts/travel_map.gd").describe(_page, job)
	if job.get("taken", false):
		_page.add_child(Ui.button(Lang.t("Luovu tehtävästä"), _set_taken.bind(false)))
	else:
		_page.add_child(Ui.button(Lang.t("Hyväksy tehtävä"), _set_taken.bind(true), Campaign.taken().size() < Campaign.MAX_TAKEN))


func _set_taken(yes: bool) -> void:
	Campaign.take(_shown, yes)
	show_job(_shown)
