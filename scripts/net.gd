extends Node
## Verkkopeli (kohta 187, vaihe 3). Kumpikin kone pelaa samaa peliä itse, ja verkossa kulkevat vain teot.
## Taistelussa teot tehdään samassa järjestyksessä samoilla nopilla, joten tulokset ovat samat. Tarkistusluku paljastaa eron,
## ja silloin vieras toistaa taistelun teot alusta. Kaupungissa lähetetään vain muuttuneet tiedot. Tallennus on isännän koneella.
## Viestit ovat taulukoita [laji, ...]. Olioita ei pureta.

signal changed   # tila tai teksti muuttui

const Lang := preload("res://scripts/lang.gd")
const Campaign := preload("res://scripts/campaign.gd")
const Battle := preload("res://scripts/battle.gd")
const Dice := preload("res://scripts/dice.gd")
const Ui := preload("res://scripts/ui.gd")

enum Role { NONE, HOST, GUEST }

const PORT := 27515
const LETTERS := "ABCDEFGHJKLMNPQRSTUVWXYZ23456789"
const MAX_TRIES := 10       # väärät koodit ennen kuin isännöinti suljetaan
const MAX_KNOCK := 400      # tavua, tuntemattoman viestin enimmäiskoko
const MAX_SIZE := 4000000
const MAX_REPLAYS := 3      # montako kertaa sama taistelu toistetaan eron takia

var role := Role.NONE
var code := ""
var status := ""
var public_address := ""    # netin yli, kun reititin avasi portin
var joined := false         # koodi hyväksytty
var sent_bytes := 0
var replays := 0
var trace := false          # testit: eron sattuessa tulostetaan, missä se on
var _prints := {}
var _seen: Array = []

var _peer: ENetMultiplayerPeer
var _friend := 0            # hyväksytyn vieraan numero
var _nonces := {}           # odottava yhteys -> [arvottu luku, aikaraja]
var _tries := 0
var _start: Array = []       # käynnissä olevan taistelun lähtötilanne
var _log: Array = []         # ja kaikki siinä tehdyt teot
var _result := {}            # isännän laskema lopputulos, kun oma taistelu on vielä kesken
var _theirs := {}            # isännällä: vieraan tekojen numerot
var _orders: Array = []      # teot, joita tämä kone ei ole vielä tehnyt
var _base := {}              # kaupunki: viimeksi yhteiset tiedot, polku -> tiiviste
var _base_money := 0
var _next_sync := 0
var _next_check := 0
var _speed := 0.0            # pelin nopeus ennen kiinniottoa
var _in_game := false        # kaveri on mukana käynnissä olevassa pelissä
var _paths: Array = []       # vieraan omat tallennuspaikat isännöinnin ajan
var _router: Thread
var _upnp: UPNP
var _banner: CanvasLayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS


func _exit_tree() -> void:
	stop()


# --- Yhteys ---

## bind: testeissä vain koneen sisäinen osoite.
func host(bind := "*", port := PORT) -> bool:
	stop()
	_peer = ENetMultiplayerPeer.new()
	_peer.set_bind_ip(bind)
	if _peer.create_server(port, 2) != OK:
		_peer = null
		_say("Portti %d on jo käytössä", port)
		return false
	role = Role.HOST
	_peer.peer_connected.connect(_greet)
	_peer.peer_disconnected.connect(_left)
	code = ""
	for byte in Crypto.new().generate_random_bytes(6):
		code += LETTERS[byte % LETTERS.length()]
	_tries = 0
	_say("Odotetaan kaveria")
	return true


func join(address: String, secret: String, port := PORT) -> bool:
	stop()
	_peer = ENetMultiplayerPeer.new()
	if address.strip_edges() == "" or _peer.create_client(address.strip_edges(), port) != OK:
		_peer = null
		_say("Osoite ei kelpaa")
		return false
	role = Role.GUEST
	code = secret.strip_edges().to_upper()
	_peer.peer_disconnected.connect(_left)
	_say("Yhdistetään")
	return true


func stop() -> void:
	status = ""
	if _peer != null:
		_peer.close()
		_peer = null
	_close_router()
	_leave_game()
	role = Role.NONE
	joined = false
	_friend = 0
	_in_game = false
	_nonces.clear()
	_start = []
	_log = []
	_theirs = {}
	_orders = []
	_base = {}
	Dice.unshare()


func _say(text: String, part: Variant = null) -> void:
	status = Lang.t(text) if part == null else Lang.f(text, part)
	if role != Role.NONE and is_inside_tree() and get_tree().current_scene != null and get_tree().current_scene.scene_file_path != "res://main.tscn":   # valikko näyttää tilan itse
		_toast()
	changed.emit()


## Isännälle hetkeksi ruudun yläreunaan, mitä yhteydelle tapahtui.
func _toast() -> void:
	if _banner != null:
		_banner.queue_free()
	_banner = CanvasLayer.new()
	_banner.layer = 105
	var words := Ui.label(status, 22, Ui.GOLD)
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_color_override("font_outline_color", Color.BLACK)
	words.add_theme_constant_override("outline_size", 8)
	_banner.add_child(words)
	add_child(_banner)
	words.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP, Control.PRESET_MODE_MINSIZE, 150)
	var fade := _banner.create_tween()
	fade.tween_interval(4.0)
	fade.tween_callback(_banner.queue_free)


func _greet(id: int) -> void:
	if joined:
		_peer.disconnect_peer(id)
		return
	var nonce := Crypto.new().generate_random_bytes(16).hex_encode()
	_nonces[id] = [nonce, Time.get_ticks_msec() + 8000]
	_send(id, ["nonce", nonce, _version()])


static func _version() -> String:
	return str(ProjectSettings.get_setting("application/config/version"))


static func proof(nonce: String, secret: String) -> String:
	return (nonce + ":" + secret).sha256_text()


func _left(id: int) -> void:
	_nonces.erase(id)
	if role == Role.GUEST:
		_lost.call_deferred()
	elif id == _friend:
		_friend = 0
		joined = false
		_say("Kaveri lähti. Hän voi liittyä uudelleen samalla koodilla")


## Vieras palaa valikkoon. Isännän kertoma syy, kuten väärä koodi, jää näkyviin.
func _lost() -> void:
	if role != Role.GUEST:
		return
	var kept := status
	var why := "Yhteys katkesi" if joined else ("Yhteys ei onnistunut" if status == Lang.t("Yhdistetään") else "")
	stop()
	if why != "":
		_say(why)
	else:
		status = kept
		changed.emit()


func _send(id: int, message: Array, sure := true) -> void:
	if _peer == null or _peer.get_connection_status() != MultiplayerPeer.CONNECTION_CONNECTED:
		return
	_peer.set_target_peer(id)
	_peer.transfer_mode = MultiplayerPeer.TRANSFER_MODE_RELIABLE if sure else MultiplayerPeer.TRANSFER_MODE_UNRELIABLE
	var bytes := var_to_bytes(message)
	sent_bytes += bytes.size()
	_peer.put_packet(bytes)


func _process(_delta: float) -> void:
	if _peer == null:
		return
	_peer.poll()
	while _peer != null and _peer.get_available_packet_count() > 0:
		var id := _peer.get_packet_peer()
		var bytes := _peer.get_packet()
		if bytes.size() > (MAX_KNOCK if role == Role.HOST and id != _friend else MAX_SIZE):
			_peer.disconnect_peer(id)
			continue
		var message: Variant = bytes_to_var(bytes)   # ei pura olioita
		if message is Array and not message.is_empty() and message[0] is String:
			if role == Role.HOST:
				_hear_guest(id, message)
			else:
				_hear_host(message)
	if _peer == null:
		return
	if role == Role.GUEST:
		if _peer.get_connection_status() == MultiplayerPeer.CONNECTION_DISCONNECTED:
			_lost()
		elif joined:
			_work()
		return
	for id: int in _nonces.keys():
		if Time.get_ticks_msec() > _nonces[id][1]:
			_nonces.erase(id)
			_peer.disconnect_peer(id)
	_work()


# --- Isäntä ---

func _hear_guest(id: int, message: Array) -> void:
	if _nonces.has(id):
		if message.size() == 2 and message[0] == "hello" and message[1] is String and not joined:
			var right: bool = message[1] == proof(_nonces[id][0], code)
			_nonces.erase(id)
			if right:
				_friend = id
				joined = true
				_say("Kaveri liittyi")
				_send(id, ["welcome"])
				_invite()
				return
			_tries += 1
			_send(id, ["wrong"])
			if _tries >= MAX_TRIES:
				stop()
				_say("Liian monta väärää koodia. Isännöinti suljettiin")
		return
	if id == _friend:
		_hear(message)


# --- Yhteinen peli ---

## Pelataanko verkkopeliä: isännöidään kahden pelaajan seikkailua tai ollaan vieraana.
func active() -> bool:
	return (role == Role.HOST or (role == Role.GUEST and joined)) and Campaign.active and Campaign.state.get("coop", false)


## Tämän koneen pelaajan paikka. Kun kaveri ei ole paikalla, isäntä ohjaa molempia.
func seat() -> int:
	return 1 if role == Role.GUEST else 0


## Ovatko molemmat pelaajat nyt samassa pelissä.
func together() -> bool:
	return joined and active()


func mine() -> bool:
	return not active() or not Campaign.has_partner() and role == Role.HOST or Campaign.seat() == seat() or (role == Role.HOST and not joined)


func _scene(path: String) -> Node:
	var scene := get_tree().current_scene
	return scene if scene != null and scene.scene_file_path == path else null


## Kaupunki avautuu: oma hahmo esiin, ja odottava kaveri mukaan.
func at_town() -> void:
	own_hero_if_together()
	if role == Role.HOST and together() and not _in_game:
		_send_all("town")


## Päävalikko avautuu: peli on ohi kaveriltakin.
func at_menu() -> void:
	if role == Role.HOST and _in_game:
		_in_game = false
		if joined:
			_send(_friend, ["bye"])
	elif role == Role.GUEST and _in_game:
		stop.call_deferred()


func own_hero_if_together() -> void:
	if together():
		own_hero()


## Kaveri liittyi: hän saa käynnissä olevan pelin.
func _invite() -> void:
	if not active():
		return
	if not _start.is_empty() and _scene("res://battle.tscn") != null:
		_send(_friend, _start)
		for entry: Array in _log:
			_send(_friend, entry)
		if get_tree().current_scene.state == Battle.State.OVER:
			_send_all("end")
	else:
		own_hero()
		_send_all("town")


## Koko seikkailu vieraalle. where: "town" = näkymä kaupunkiin, "end" = taistelun tulos, "" = vain tiedot.
func _send_all(where: String) -> void:
	_in_game = true
	_send(_friend, ["all", where, Campaign.canonical()])
	_mark()


func _hear(message: Array) -> void:
	match message[0]:
		"all":
			if role == Role.GUEST and message.size() == 3 and message[2] is Dictionary:
				_take_all(message[1], message[2])
		"battle":
			if role == Role.GUEST and message.size() == 4:
				_take_battle(message)
		"act":
			if message.size() == 4 and message[3] is Array:
				if role == Role.HOST:
					if _log.size() != int(message[1]):
						_replay()
						return
					_theirs[_log.size()] = true
					_log.append(message)
				_orders.append(message)
		"seen":
			if trace and message.size() == 2:
				_seen = message[1]
		"lost":
			if role == Role.HOST:
				if trace and message.size() == 3:
					_compare(int(message[1]), message[2])
				_replay()
		"want":
			if role == Role.HOST and message.size() == 2 and message[1] is Dictionary and _scene("res://town.tscn") != null:
				launch(Campaign.travel(message[1]))
		"key":
			if message.size() == 2 and message[1] is Dictionary and _scene("res://battle.tscn") == null:
				_take_changes(message[1])
		"sum":
			if role == Role.HOST and message.size() == 2 and _base_sum() != message[1] and _changes().is_empty() and _scene("res://battle.tscn") == null:
				_send_all("")
		"walk":
			var town := _scene("res://town.tscn")
			if town != null and message.size() == 5:
				town.friend_at(message[1], message[2], message[3], message[4])
		"bye":
			if role == Role.GUEST:
				_in_game = false
				Campaign.active = false
				_say("Isäntä palasi valikkoon")
				get_tree().change_scene_to_file("res://main.tscn")


func _work() -> void:
	if not active():
		return
	var battle := _scene("res://battle.tscn")
	if battle != null:
		_catch_up(battle)
		_obey(battle)
	elif joined and _scene("res://town.tscn") != null and Time.get_ticks_msec() >= _next_sync:
		_next_sync = Time.get_ticks_msec() + 100
		_sync()


# --- Taistelu ---

## Aloittaa taistelun molemmilla koneilla. Kutsutaan isännällä, kun tehtävä on jo Campaignissa.
func launch(mission: Dictionary) -> void:
	if Campaign.seat() != 0:
		Campaign.swap_hero()
	var files := {}
	for path: String in [Campaign.nemesis_path(), Campaign.grave_path]:
		files["nemesis" if path == Campaign.nemesis_path() else "graves"] = FileAccess.get_file_as_string(path) if FileAccess.file_exists(path) else ""
	_start = ["battle", Campaign.canonical(), randi(), files]
	_log = []
	_theirs = {}
	_orders = []
	replays = 0
	if joined:
		_in_game = true
		_send(_friend, _start)
	_open(mission, int(_start[2]))


func _open(mission: Dictionary, luck: int) -> void:
	Battle.mission = mission
	Dice.share(luck)
	get_tree().change_scene_to_file("res://battle.tscn")


func _take_battle(message: Array) -> void:
	if not message[1] is Dictionary or not message[2] is int or not message[3] is Dictionary:
		return
	_in_game = true
	Campaign.state = message[1]
	Campaign.active = true
	for pair: Array in [["nemesis", Campaign.nemesis_path()], ["graves", Campaign.grave_path]]:
		var text := str(message[3].get(pair[0], ""))
		if text == "":
			DirAccess.remove_absolute(ProjectSettings.globalize_path(pair[1]))
		else:
			var file := FileAccess.open(pair[1], FileAccess.WRITE)
			file.store_string(text)
			file.close()
	_start = message
	_log = []
	_theirs = {}
	_orders = []
	_result = {}
	_open(Campaign.state["mission"], int(message[2]))


## Vieraan peli erosi isännän pelistä: taistelu toistetaan alusta. Jos se ei auta, taistelu alkaa molemmilla alusta.
func _replay() -> void:
	if _start.is_empty() or _scene("res://battle.tscn") == null:
		return
	replays += 1
	if replays <= MAX_REPLAYS:
		_invite()
		return
	Campaign.state = _start[1].duplicate(true)
	_say("Pelit eivät enää täsmää. Taistelu alkaa alusta")
	launch(Campaign.state["mission"])


## Oman pelaajan teko taistelussa. Palauttaa false, jos teko jätettiin tekemättä.
func order(battle: Node, act: Array) -> bool:
	if not mine() or not _orders.is_empty() or battle.state != Battle.State.PLAYER:
		return false
	var entry := ["act", _log.size(), _sum(battle), act]
	_log.append(entry)
	_orders.append(entry)
	if joined:
		if trace and role == Role.GUEST:
			_send(1, ["seen", battle.fingerprint()])
		_send(_friend if role == Role.HOST else 1, entry)
	_obey(battle)
	return true


static func _sum(battle: Node) -> int:
	return hash(battle.fingerprint())


func _obey(battle: Node) -> void:
	if _orders.is_empty() or battle.state != Battle.State.PLAYER or battle.is_filming() or get_tree().paused:
		return
	var entry: Array = _orders.pop_front()
	if trace:
		_prints[int(entry[1])] = battle.fingerprint()
	if role == Role.GUEST and not entry in _log:
		_log.append(entry)
	# Vieras saa ohjata vain omaa hahmoaan. Vuoro katsotaan vasta nyt: vieraan kone voi olla isännän konetta edellä.
	var stray: bool = role == Role.HOST and _theirs.has(int(entry[1])) and Campaign.seat() != 1
	if stray or _sum(battle) != int(entry[2]):
		_orders.clear()
		if role == Role.GUEST:
			_send(1, ["lost", int(entry[1]), battle.fingerprint() if trace else []])
		else:
			if trace:
				_compare(int(entry[1]), _seen)
			_log.pop_back()   # vieraan teko perustui väärään tilanteeseen
			_theirs.erase(_log.size())
			_replay()
		return
	battle.obey(entry[3])


## Vianhakuun: missä kohdissa pelit erosivat.
func _compare(n: int, other: Array) -> void:
	var own: Array = _prints.get(n, [])
	print("ERO teon %d kohdalla, edellinen teko %s" % [n, _log[n - 1][3] if n > 0 and n <= _log.size() else "alku"])
	for i in maxi(own.size(), other.size()):
		var a: String = str(own[i]) if i < own.size() else "-"
		var b: String = str(other[i]) if i < other.size() else "-"
		if a != b:
			print("  isäntä %s\n  vieras %s" % [a, b])


## Kesken liittynyt vieras katsoo jo tehdyt teot nopeutettuna.
func _catch_up(battle: Node) -> void:
	var behind: bool = _orders.size() > 2
	if behind and _speed == 0.0:
		_speed = Engine.time_scale
		_say("Toistetaan tehdyt teot")
	elif _speed > 0.0 and _orders.is_empty() and battle.state != Battle.State.ENEMY:
		Engine.time_scale = _speed
		_speed = 0.0
	if _speed > 0.0 and not battle.is_filming():
		Engine.time_scale = _speed * 12.0


## Taistelu päättyi: isännän laskema tulos on molempien tulos.
func battle_ended() -> void:
	if role == Role.HOST and joined and active():
		_send_all("end")
	elif role == Role.GUEST and not _result.is_empty():
		Campaign.state = _result   # isäntä ehti loppuun ensin
		_result = {}
		_mark()


# --- Kaupunki ja kartta ---

## Taistelun jälkeen kumpikin palaa kaupunkiin omana hahmonaan.
func to_town() -> void:
	_start = []
	_log = []
	_theirs = {}
	_orders = []
	Dice.unshare()
	if role == Role.HOST and Campaign.seat() != 0:
		Campaign.swap_hero()
	own_hero()

func _take_all(where: String, state: Dictionary) -> void:
	_in_game = true
	var battle := _scene("res://battle.tscn")
	if where == "end" and (battle == null or battle.state != Battle.State.OVER):
		_result = state   # oma taistelu on vielä kesken
		return
	Campaign.state = state
	Campaign.active = true
	var town := _scene("res://town.tscn")
	if where == "end":
		_mark()
		return   # taistelun tulosruutu on vielä auki
	own_hero()
	_mark()
	if town != null:
		town.friend_changed()
	elif where == "town":
		Battle.mission = {}
		get_tree().change_scene_to_file("res://town.tscn")


## Kaupungissa kumpikin näkee oman hahmonsa.
func own_hero() -> void:
	if active() and Campaign.has_partner() and Campaign.seat() != seat():
		Campaign.swap_hero()


## Nykyiset tiedot ovat molemmilla samat.
func _mark() -> void:
	_base = {}
	var flat := Campaign.flat()
	for path: String in flat:
		_base[path] = hash(var_to_bytes(flat[path]))
	_base_money = Campaign.number("money")


func _base_sum() -> int:
	var keys := _base.keys()
	keys.sort()
	return hash(keys.map(func(path: String) -> int: return _base[path]))


## Muuttuneet tiedot: polku -> [arvo] tai [] poistettu. Rahasta lähetetään muutos, jotta yhtaikaiset ostokset laskevat oikein.
func _changes() -> Dictionary:
	var out := {}
	var flat := Campaign.flat()
	for path: String in flat:
		if hash(var_to_bytes(flat[path])) != _base.get(path, 0):
			out[path] = [int(flat[path]) - _base_money] if path == "s:money" else [flat[path]]
	for path: String in _base:
		if not flat.has(path):
			out[path] = []
	return out


func _sync() -> void:
	var changes := _changes()
	var to := _friend if role == Role.HOST else 1
	if not changes.is_empty():
		_send(to, ["key", changes])
		_mark()
		_next_check = Time.get_ticks_msec() + 1500
	elif role == Role.GUEST and Time.get_ticks_msec() >= _next_check:
		_next_check = Time.get_ticks_msec() + 1500
		_send(1, ["sum", _base_sum()])
	var town := _scene("res://town.tscn")
	var me: Array = town.my_place()
	_send(to, ["walk"] + me, false)


func _take_changes(changes: Dictionary) -> void:
	var own := _changes()
	if not own.is_empty():   # omat muutokset ensin matkaan
		_send(_friend if role == Role.HOST else 1, ["key", own])
	for path: Variant in changes:
		if path is String and changes[path] is Array:
			if path == "s:money" and changes[path].size() == 1:
				Campaign.state["money"] = maxi(0, Campaign.number("money") + int(changes[path][0]))
			else:
				Campaign.put_flat(path, changes[path])
	_mark()
	if role == Role.HOST:
		Campaign.save()
	var town := _scene("res://town.tscn")
	if town != null:
		town.friend_changed()


## Lähtö tehtävään kaupungista tai kartalta. Isäntä aloittaa taistelun molemmille.
func depart(mission: Dictionary) -> void:
	if role == Role.HOST:
		if joined:
			_sync()
		launch(Campaign.travel(mission))
	else:
		_sync()
		_send(1, ["want", mission])


## Peli loppui tai yhteys katkesi: vieras palaa valikkoon ja omiin tallennuksiinsa.
func _leave_game() -> void:
	if _speed > 0.0:
		Engine.time_scale = _speed
		_speed = 0.0
	if _paths.is_empty():
		return
	for path: String in [Campaign.save_path, Campaign.grave_path, Campaign.nemesis_path(), Campaign.prologue_path()]:
		DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
	Campaign.save_path = _paths[0]
	Campaign.grave_path = _paths[1]
	_paths = []
	var away := _scene("res://main.tscn") == null
	Campaign.active = false
	if away and is_inside_tree() and not get_tree().current_scene == null:
		get_tree().paused = false
		get_tree().change_scene_to_file.call_deferred("res://main.tscn")

# --- Netin yli: reitittimen portti (UPnP) ---

func open_router() -> void:
	if role != Role.HOST or _router != null:
		return
	_say("Avataan reitittimen porttia")
	_router = Thread.new()
	_router.start(_ask_router)


func _ask_router() -> void:
	var upnp := UPNP.new()
	var address := ""
	if upnp.discover(2500) == UPNP.UPNP_RESULT_SUCCESS and upnp.get_gateway() != null and upnp.get_gateway().is_valid_gateway():
		# Portti sulkeutuu itsestään neljässä tunnissa, jos peli kaatuu. Kaikki reitittimet eivät tue aikarajaa.
		if upnp.add_port_mapping(PORT, PORT, "One Last Bounty", "UDP", 14400) == UPNP.UPNP_RESULT_SUCCESS or upnp.add_port_mapping(PORT, PORT, "One Last Bounty", "UDP", 0) == UPNP.UPNP_RESULT_SUCCESS:
			address = upnp.query_external_address()
	_router_done.call_deferred(upnp, address)


func _router_done(upnp: UPNP, address: String) -> void:
	if _router == null:
		return
	_router.wait_to_finish()
	_router = null
	_upnp = upnp
	public_address = address if is_public(address) else ""
	if public_address == "":
		_say("Reititin ei avannut porttia. Avaa siitä UDP-portti %d käsin", PORT)
	else:
		_say("Kaveri liittyi" if joined else "Odotetaan kaveria")


func _close_router() -> void:
	if _router != null:
		_router.wait_to_finish()
		_router = null
	if _upnp != null:
		_upnp.delete_port_mapping(PORT, "UDP")
		_upnp = null
	public_address = ""


## Operaattorin sisäverkon osoitteeseen ei pääse netistä.
static func is_public(address: String) -> bool:
	var p := address.split(".")
	if p.size() != 4:
		return false
	var a := int(p[0])
	var b := int(p[1])
	return a > 0 and a < 224 and not a in [10, 127] and not (a == 172 and b >= 16 and b < 32) and not (a == 192 and b == 168) and not (a == 169 and b == 254) and not (a == 100 and b >= 64 and b < 128)


## Koneen osoite kotiverkossa.
static func home_address() -> String:
	var found := Array(IP.get_local_addresses()).filter(func(x: String) -> bool: return x.split(".").size() == 4 and not x.begins_with("127.") and not x.begins_with("169.254.") and not is_public(x))
	found.sort_custom(func(x: String, y: String) -> bool: return x.begins_with("192.168.") and not y.begins_with("192.168."))
	return found[0] if not found.is_empty() else "127.0.0.1"


# --- Vieras ---

func _hear_host(message: Array) -> void:
	match message[0]:
		"nonce":
			if message.size() == 3 and message[1] is String:
				if message[2] != _version():
					_say("Teillä on eri versiot pelistä. Ladatkaa molemmat uusin versio")
					_peer.disconnect_peer(1)
					return
				_send(1, ["hello", proof(message[1], code)])
		"wrong":
			_say("Väärä koodi")
			_peer.disconnect_peer(1)
		"welcome":
			joined = true
			_paths = [Campaign.save_path, Campaign.grave_path]
			Campaign.save_path = "user://verkko_%d.json" % OS.get_process_id()   # vieraan oma tallennus ei muutu
			Campaign.grave_path = "user://verkkohaudat_%d.json" % OS.get_process_id()
			_say("Odotetaan, että isäntä aloittaa pelin")
		_:
			if joined:
				_hear(message)
