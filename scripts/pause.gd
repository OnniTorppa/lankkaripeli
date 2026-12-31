extends CanvasLayer
## Esc-valikko taistelussa, kaupungissa ja hautausmaalla (kohta 158). Peli on pysähdyksissä, kun valikko on auki.

const Lang := preload("res://scripts/lang.gd")
const Hud := preload("res://scripts/hud.gd")
const Options := preload("res://scripts/options.gd")
const Sounds := preload("res://scripts/sounds.gd")
const Ui := preload("res://scripts/ui.gd")

static var spent := -1   # ruutu, jossa vikaraportti käytti Escin
static var writing := false   # vikaraportti on auki valikon päällä

var _root := Control.new()
var _panel: Control
var _deep := false       # näppäinohje tai kysymys on auki
var _speed := 1.0
var _open := false
var _speaker: Sounds
var _translated: Callable
var _leave_text: String
var _leave: Callable
var _question: Array
var _in_mission: bool


## question = [otsikko, teksti, napin teksti] kysytään ennen poistumista, tyhjä = ei kysytä.
func _init(speaker: Sounds, translated: Callable, leave_text: String, leave: Callable, question: Array = [], in_mission := true) -> void:
	layer = 90   # vikaraportti on tämänkin päällä
	process_mode = Node.PROCESS_MODE_ALWAYS
	_speaker = speaker
	_translated = translated
	_leave_text = leave_text
	_leave = leave
	_question = question
	_in_mission = in_mission


## Onko tämä painallus Esc, jota mikään muu ei vielä käyttänyt.
static func asked(event: InputEvent) -> bool:
	return event is InputEventKey and event.pressed and not event.echo and event.physical_keycode == KEY_ESCAPE and spent != Engine.get_process_frames()


func _ready() -> void:
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	_speed = Engine.time_scale
	Engine.time_scale = 0.0   # pysäyttää myös ajastimet
	get_tree().paused = true
	_open = true
	show_main()


func _exit_tree() -> void:
	_resume()


func _resume() -> void:
	if _open:
		_open = false
		get_tree().paused = false
		Engine.time_scale = _speed


func _input(event: InputEvent) -> void:
	if not _open or not event is InputEventKey or event.physical_keycode in [KEY_F8, KEY_F11] or writing:
		return
	get_viewport().set_input_as_handled()   # näppäimet eivät mene valikon läpi
	if asked(event):
		if _deep:
			show_main()
		else:
			close()


func close() -> void:
	_resume()
	queue_free()


func show_main() -> void:
	_deep = false
	var box := _begin("Asetukset", 520, close)
	box.add_child(Ui.button("Jatka", close))
	var rows := Options.buttons(_speaker, show_main, _translated)
	box.add_child(Ui.row(rows.slice(0, 2)))
	for one: Button in rows.slice(2):
		box.add_child(one)
	box.add_child(Ui.button("Näppäimet", _show_keys))
	box.add_child(Ui.button(_leave_text, _ask))


func _begin(title: String, width: float, shut: Callable) -> VBoxContainer:
	if _panel != null:
		_panel.queue_free()
	var made := Ui.panel(_root, title, width, shut)
	_panel = made[0]
	return made[1]


func _show_keys() -> void:
	_deep = true
	_panel.queue_free()
	_panel = Hud.guide(_root, _in_mission, show_main)


func _ask() -> void:
	if _question.is_empty():
		_go()
		return
	_deep = true
	var box := _begin(_question[0], 620, show_main)
	box.add_child(Ui.label(_question[1], 20, Ui.PAPER, 560))
	box.add_child(Ui.button(_question[2], _go))
	box.add_child(Ui.button("Takaisin", show_main))


func _go() -> void:
	close()
	_leave.call()
