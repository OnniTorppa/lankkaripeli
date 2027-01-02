extends RefCounted
## Asetusten napit: samat päävalikossa, muistikirjassa ja Esc-valikossa.

const Lang := preload("res://scripts/lang.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Settings := preload("res://scripts/settings.gd")
const Ui := preload("res://scripts/ui.gd")
const FullScreenMode := preload("res://scripts/screen.gd")


## [äänet, musiikki, koko näyttö, kieli]. speaker = näkymän äänet tai null, redraw piirtää napit uudelleen, translated kun kieli vaihtui.
static func buttons(speaker: Sounds, redraw: Callable, translated := Callable()) -> Array:
	var switch := func(tune: bool) -> void:
		if tune:
			Sounds.music = not Sounds.music
		else:
			Sounds.sounds = not Sounds.sounds
		if speaker != null:
			speaker.refresh()
		else:
			Sounds.store()
		redraw.call()
	var full := Ui.button(Watch.words(), FullScreenMode.toggle)
	full.add_child(Watch.new())
	var out: Array = [Ui.button(Lang.f("Äänet: %s", (Lang.t("päällä") if Sounds.sounds else "pois")), switch.bind(false)),
			Ui.button(Lang.f("Musiikki: %s", (Lang.t("päällä") if Sounds.music else "pois")), switch.bind(true)), full,
			Ui.button(Lang.f("Vammat ja arvet: %s", (Lang.t("näkyvät") if Settings.wounds() else "piilossa")), func() -> void:
				Settings.set_wounds(not Settings.wounds())
				redraw.call())]
	if Lang.options().size() > 1:
		out.append(Ui.language(func() -> void:
			Lang.switch()
			if translated.is_valid():
				translated.call()
			redraw.call()))
	return out


## Koko näytön tila voi vaihtua myös näppäimellä.
class Watch extends Node:
	func _init() -> void:
		process_mode = Node.PROCESS_MODE_ALWAYS

	func _process(_delta: float) -> void:
		(get_parent() as Button).text = words()

	static func words() -> String:
		return Lang.f("Koko näyttö: %s [F11]", (Lang.t("päällä") if FullScreenMode.is_full() else "pois"))
