extends Node
## Koko näyttö: F11 toimii kaikissa näkymissä, myös vihollisen vuorolla. Ladataan aina pelin mukana (project.godot).

const Settings := preload("res://scripts/settings.gd")

static var _window := DisplayServer.WINDOW_MODE_WINDOWED   # ikkunan tila ennen koko näyttöä


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	if not Settings.locked() and Settings.flag(Settings.read(), "fullscreen", false):
		fill(true)


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_F11:
		get_viewport().set_input_as_handled()
		toggle()


static func is_full() -> bool:
	return DisplayServer.window_get_mode() in [DisplayServer.WINDOW_MODE_FULLSCREEN, DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN]


static func toggle() -> void:
	if Settings.locked():
		return
	fill(not is_full())
	Settings.write({"fullscreen": is_full()})


## Reunaton koko näyttö, jotta toiseen ohjelmaan voi vaihtaa sujuvasti.
static func fill(full: bool) -> void:
	if full == is_full():
		return
	if full:
		_window = DisplayServer.window_get_mode()
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if full else _window)
