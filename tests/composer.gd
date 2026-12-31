extends RefCounted
## Taistelumusiikki koodilla (kohta 160). tests/make_sounds.gd tallentaa tuloksen.
## Kaikki sävelet ja kaiku jatkuvat kappaleen lopusta alkuun, joten kierrossa ei ole saumaa.

const RATE := 22050
const NAMES := ["battle1", "battle2", "battle3", "battle_boss"]

var _rng := RandomNumberGenerator.new()
var _out: PackedFloat32Array
var _beat := 0.5         # neljäsosan pituus sekunteina
var _made := {}          # valmiit kielen äänet, ettei samaa lasketa uudestaan


func make(id: String) -> PackedFloat32Array:
	_rng.seed = hash(id)
	_made = {}
	match id:
		"battle1": _ride()
		"battle2": _ambush()
		"battle3": _pursuit()
		"battle_boss": _boss()
	_room(0.3 if id == "battle_boss" else 0.22)
	return _level(_out)


func _start(tempo: float, bars: int) -> void:
	_beat = 60.0 / tempo
	_out = PackedFloat32Array()
	_out.resize(int(_beat * 4.0 * bars * RATE))


## Sama kuultu voimakkuus joka kappaleeseen, eikä huippu koskaan leikkaudu.
func _level(data: PackedFloat32Array) -> PackedFloat32Array:
	var sum := 0.0
	var peak := 0.001
	for v in data:
		sum += v * v
		peak = maxf(peak, absf(v))
	var gain := minf(0.13 / sqrt(sum / data.size()), 0.89 / peak)
	for i in data.size():
		data[i] *= gain
	return data


# --- Kappaleet. Aika on iskuina kappaleen alusta. ---

## Ratsastus: e-molli, laukkaava matala kitara ja vihellys.
func _ride() -> void:
	_start(104.0, 32)
	var roots := [40, 40, 36, 38, 40, 40, 43, 35]
	var thirds := [3, 3, 4, 4, 3, 3, 4, 4]
	var tune := [[0, 71, 1.5], [1.5, 74, 0.5], [2, 76, 2.0], [5, 74, 1.0], [6, 71, 2.0], [8, 72, 1.5], [9.5, 71, 0.5], [10, 67, 2.0], [12, 69, 3.0],
			[16, 71, 1.5], [17.5, 74, 0.5], [18, 79, 2.0], [21, 78, 1.0], [22, 76, 2.0], [24, 74, 1.5], [25.5, 71, 0.5], [26, 67, 1.5], [28, 66, 3.0]]
	for bar in 32:
		var at := bar * 4.0
		var part := bar / 8
		var root: int = roots[bar % 8]
		for beat in 4:
			for step: Array in [[0.0, 0.62], [0.5, 0.34], [0.75, 0.42]]:
				var up: int = [0, 7, 12, 7][beat] if step[0] == 0.0 else 0
				_pluck(at + beat + step[0], root + up, step[1], 0.5, 0.35)
		_bass(at, root - 12 if root > 38 else root, 1.6, 0.5)
		_bass(at + 2.5, root - 5 if root > 43 else root, 0.8, 0.32)
		if part > 0:
			_drum(at, 62.0, 0.6)
			_drum(at + 2.5, 78.0, 0.35)
			for i in 8:
				_shake(at + i * 0.5, 0.05 if i % 2 else 0.09)
		if part == 1 or part == 3:
			for i in 3:
				_pluck(at + 1.0 + i * 0.03, root + [12, 12 + thirds[bar % 8], 19][i], 0.26, 1.4, 0.55)
				_pluck(at + 3.0 + i * 0.03, root + [12, 12 + thirds[bar % 8], 19][i], 0.2, 1.4, 0.55)
		if part == 2:
			_strings(at, [root + 12, root + 12 + thirds[bar % 8], root + 19], 4.0, 0.075)
	for note: Array in tune:
		_whistle(32.0 + note[0], note[1], note[2], 0.17)
		if note[0] >= 16.0:
			_whistle(96.0 + note[0] - 16.0, note[1], note[2], 0.13)


## Väijytys: d-molli, harva ja hidas. Kello tikittää, huuliharppu vastaa kitaralle.
func _ambush() -> void:
	_start(80.0, 24)
	var roots := [38, 38, 34, 33, 38, 41, 34, 33]
	var riff := [[0.0, 0], [0.75, 7], [1.5, 12], [2.0, 10], [3.0, 7]]
	for bar in 24:
		var at := bar * 4.0
		var part := bar / 8
		var root: int = roots[bar % 8]
		for i in 8:
			_tick(at + i * 0.5, 0.1 if i % 2 == 0 else 0.05)
		_bass(at, root, 2.6, 0.5)
		if bar % 2 == 1:
			_bass(at + 3.0, root + 1 if bar % 4 == 1 else root, 0.9, 0.3)
		for note: Array in riff:
			if bar % 4 != 3 or note[0] < 1.0:
				_pluck(at + note[0], root + 12 + note[1], 0.4, 2.2, 0.55)
		if part > 0:
			_drum(at, 55.0, 0.55)
			_drum(at + 0.5, 55.0, 0.3)
			_strings(at, [root + 12, root + 19, root + 24 + (3 if root in [38, 33] else 4)], 4.0, 0.06 if part == 1 else 0.085)
		if part == 2:
			_drum(at + 2.75, 92.0, 0.22)
			_drum(at + 3.25, 92.0, 0.3)
	for start: float in [16.0, 48.0, 80.0]:
		for note: Array in [[0.0, 69, 1.5], [1.5, 68, 0.5], [2.0, 69, 2.0], [6.0, 65, 0.75], [6.75, 64, 0.75], [7.5, 62, 2.5], [11.0, 65, 1.0], [12.0, 64, 1.0], [13.0, 61, 2.5]]:
			_reed(start + note[0], note[1], note[2], 0.085)


## Takaa-ajo: a-molli, kolmen ja kahden sävelen kulku, harjarummut ja kaukainen kello.
func _pursuit() -> void:
	_start(116.0, 36)
	var chords := [[45, 52, 57, 60], [45, 52, 57, 60], [41, 48, 53, 57], [43, 50, 55, 59], [45, 52, 57, 60], [38, 50, 53, 57], [41, 48, 53, 57], [40, 47, 52, 56]]
	var order := [0, 2, 3, 1, 2, 3, 1, 2]
	for bar in 36:
		var at := bar * 4.0
		var part := bar / 4   # yhdeksän neljän tahdin osaa
		var chord: Array = chords[bar % 8] if part < 8 else chords[[0, 2, 5, 7][bar % 4]]
		var full := part in [2, 3, 5, 6, 7]
		for i in 8:
			_pluck(at + i * 0.5, chord[order[i]] + (12 if part in [3, 6] and i % 3 == 2 else 0), 0.46 if i in [0, 3, 6] else 0.28, 1.2, 0.45)
		_bass(at, chord[0] - 12 if chord[0] > 41 else chord[0], 1.3, 0.5)
		_bass(at + 1.5, chord[0] - 12 if chord[0] > 41 else chord[0], 1.0, 0.38)
		_bass(at + 3.0, chord[1] - 12, 0.8, 0.36)
		if part > 0:
			for i in 8:
				_brush(at + i * 0.5, 0.13 if i in [2, 6] else 0.05)
		if full:
			_drum(at, 60.0, 0.55)
			_drum(at + 1.5, 60.0, 0.35)
			_drum(at + 3.0, 74.0, 0.3)
		if part in [5, 6, 7]:
			_strings(at, [chord[1], chord[2], chord[3]], 4.0, 0.07)
		if bar % 4 == 0 and part in [1, 4, 8]:
			_toll(at, 69, 0.14)
	for phrase: Array in [[32.0, [[0, 76, 1.0], [1, 72, 0.5], [1.5, 74, 1.5], [4, 72, 1.0], [5, 69, 2.5], [8, 72, 1.0], [9, 69, 0.5], [9.5, 71, 1.5], [12, 74, 1.0], [13, 71, 2.5]]],
			[80.0, [[0, 81, 1.0], [1, 76, 0.5], [1.5, 79, 1.5], [4, 77, 1.0], [5, 76, 2.5], [8, 74, 1.0], [9, 72, 0.5], [9.5, 69, 1.5], [12, 68, 1.0], [13, 71, 2.5]]]]:
		for note: Array in phrase[1]:
			for i in int(note[2] * 4.0):   # mandoliinin tapaan nopeasti toistaen
				_pluck(phrase[0] + note[0] + i * 0.25, note[1], 0.2 if i else 0.27, 0.5, 0.4)


## Pomo ja nemesis: c-molli, raskas ja hidas. Patarummut, matala urku, kuolinkello ja tritonus.
func _boss() -> void:
	_start(76.0, 24)
	var roots := [36, 36, 37, 36, 36, 32, 42, 43]
	for bar in 24:
		var at := bar * 4.0
		var part := bar / 8
		var root: int = roots[bar % 8]
		for hit: Array in [[0.0, 1.0], [1.5, 0.5], [2.0, 0.75], [3.5, 0.45], [3.75, 0.55]]:
			if part > 0 or hit[0] in [0.0, 2.0]:
				_drum(at + hit[0], 46.0 if hit[0] < 3.0 else 58.0, hit[1] * 0.85)
		_drone(at, root, 4.0, 0.2)
		_bass(at, root, 1.6, 0.42)
		_bass(at + 2.0, root, 1.4, 0.34)
		if part > 0:
			for i in 8:
				_pluck(at + i * 0.5, root + 12 + [0, 0, 3, 0, 6, 5, 3, 1][i], 0.42 if i % 4 == 0 else 0.27, 0.6, 0.3)
		if bar % 4 == 0:
			_toll(at, 60, 0.2)
		if bar % 4 == 2:
			_toll(at, 54, 0.15)
		if part == 2 or bar % 8 > 3:
			_strings(at, [root + 12, root + 15, root + 18 if bar % 2 else root + 19], 4.0, 0.1)
	for start: float in [32.0, 64.0]:
		for note: Array in [[0, 48, 3.0], [3, 51, 1.0], [4, 54, 3.0], [7, 53, 1.0], [8, 49, 4.0], [12, 48, 3.5], [16, 51, 3.0], [19, 55, 1.0], [20, 56, 4.0], [24, 54, 4.0], [28, 55, 3.5]]:
			_horn(start + note[0], note[1] + (12 if start > 40.0 else 0), note[2], 0.13)


# --- Soittimet. ---

static func _tone(note: float) -> float:
	return 440.0 * pow(2.0, (note - 69.0) / 12.0)


## Lisää äänen kappaleeseen. Yli menevä osa jatkuu alusta.
func _mix(at: float, sound: PackedFloat32Array, loud: float) -> void:
	var size := _out.size()
	var k := int(at * _beat * RATE) % size
	for v in sound:
		_out[k] += v * loud
		k += 1
		if k == size:
			k = 0


## Kitaran kieli (Karplus-Strong), viritetty tarkasti. dark = kuinka tumma, beats = kuinka kauan soi.
func _pluck(at: float, note: int, loud: float, beats: float, dark: float) -> void:
	var key := "%d/%.2f/%.2f" % [note, beats, dark]
	if not _made.has(key):
		var period := RATE / _tone(note)
		var size := maxi(2, roundi(period - 0.5))
		var string := PackedFloat32Array()
		string.resize(size)
		var last := 0.0
		var mean := 0.0
		for i in size:
			last = lerpf(_rng.randf_range(-1.0, 1.0), last, dark)
			string[i] = last
			mean += last / size
		var top := 0.01
		for i in size:
			string[i] -= mean
			top = maxf(top, absf(string[i]))
		var ratio := (size + 0.5) / period
		var length := int((beats * _beat + 0.12) * RATE)
		var raw := PackedFloat32Array()
		raw.resize(int(length * ratio) + 2)
		for i in raw.size():
			var k := i % size
			raw[i] = string[k] / top
			string[k] = (string[k] + string[(k + 1) % size]) * 0.4985
		var sound := PackedFloat32Array()
		sound.resize(length)
		for i in length:
			var from := i * ratio
			var whole := int(from)
			sound[i] = lerpf(raw[whole], raw[whole + 1], from - whole) * minf(1.0, i / 30.0) * minf(1.0, (length - i) / (0.12 * RATE))
		_made[key] = sound
	_mix(at, _made[key], loud)


## Pehmeä basso.
func _bass(at: float, note: int, beats: float, loud: float) -> void:
	var sound := _sound(beats * _beat + 0.1)
	var step := TAU * _tone(note) / RATE
	for i in sound.size():
		var t := float(i) / RATE
		sound[i] = (sin(step * i) + 0.35 * sin(step * 2.0 * i) + 0.12 * sin(step * 3.0 * i)) * exp(-t * 1.6) * _edges(i, sound.size(), 0.012, 0.1)
	_mix(at, sound, loud)


## Jousien värinä: hiljainen sointu, joka nousee ja laskee.
func _strings(at: float, notes: Array, beats: float, loud: float) -> void:
	for note: int in notes:
		var sound := _sound(beats * _beat + 0.5)
		var step := TAU * _tone(note) / RATE
		for i in sound.size():
			var t := float(i) / RATE
			var a := step * i
			var b := a * 1.004
			var shiver := 0.72 + 0.28 * sin(TAU * 7.5 * t)
			sound[i] = (sin(a) + sin(b) + 0.4 * (sin(a * 2.0) + sin(b * 2.0)) + 0.2 * sin(a * 3.0) + 0.1 * sin(b * 4.0)) * shiver * _edges(i, sound.size(), 0.45, 0.5)
		_mix(at, sound, loud)


## Matala urku pomolle.
func _drone(at: float, note: int, beats: float, loud: float) -> void:
	var sound := _sound(beats * _beat + 0.3)
	var step := TAU * _tone(note) / RATE
	for i in sound.size():
		var a := step * i
		sound[i] = (sin(a) + 0.6 * sin(a * 2.006) + 0.35 * sin(a * 3.0) + 0.18 * sin(a * 4.01) + 0.1 * sin(a * 5.0)) * 0.6 * _edges(i, sound.size(), 0.3, 0.3)
	_mix(at, sound, loud)


## Vihellys: melkein puhdas ääni, joka värisee vasta hetken päästä ja jossa kuuluu henkäys.
func _whistle(at: float, note: int, beats: float, loud: float) -> void:
	_voice(at, note, beats, loud, [1.0, 0.06], 5.4, 0.007, 0.06, 0.07)


func _reed(at: float, note: int, beats: float, loud: float) -> void:
	_voice(at, note, beats, loud, [1.0, 0.7, 0.55, 0.3, 0.22, 0.12], 4.6, 0.005, 0.02, 0.09)


func _horn(at: float, note: int, beats: float, loud: float) -> void:
	_voice(at, note, beats, loud, [1.0, 0.8, 0.5, 0.28, 0.12], 4.2, 0.003, 0.0, 0.14)


func _voice(at: float, note: int, beats: float, loud: float, parts: Array, wobble: float, depth: float, breath: float, rise: float) -> void:
	var sound := _sound(beats * _beat + 0.08)
	var phase := 0.0
	var air := 0.0
	var tone := _tone(note)
	for i in sound.size():
		var t := float(i) / RATE
		phase += TAU * tone * (1.0 - 0.02 * exp(-t * 28.0) + depth * sin(TAU * wobble * t) * clampf((t - 0.2) * 3.0, 0.0, 1.0)) / RATE
		air = lerpf(_rng.randf_range(-1.0, 1.0), air, 0.6)
		var v := air * breath
		for k in parts.size():
			v += sin(phase * (k + 1)) * parts[k]
		sound[i] = v * _edges(i, sound.size(), rise, 0.12)
	_mix(at, sound, loud)


## Kuolinkello kaukana.
func _toll(at: float, note: int, loud: float) -> void:
	var sound := _sound(4.5)
	var tone := _tone(note)
	for i in sound.size():
		var t := float(i) / RATE
		for part: Array in [[0.5, 0.5, 0.7], [1.0, 1.0, 1.0], [1.19, 0.5, 1.4], [2.0, 0.4, 1.9], [2.74, 0.25, 2.8]]:
			sound[i] += sin(TAU * tone * part[0] * t) * part[1] * exp(-t * part[2])
		sound[i] *= _edges(i, sound.size(), 0.004, 0.5)
	_mix(at, sound, loud)


func _drum(at: float, low: float, loud: float) -> void:
	var sound := _sound(0.7)
	var phase := 0.0
	var skin := 0.0
	for i in sound.size():
		var t := float(i) / RATE
		phase += TAU * low * (1.0 + 0.7 * exp(-t * 30.0)) / RATE
		skin = lerpf(_rng.randf_range(-1.0, 1.0), skin, 0.85)
		sound[i] = (sin(phase) * exp(-t * 7.0) + skin * 0.5 * exp(-t * 40.0)) * _edges(i, sound.size(), 0.003, 0.1)
	_mix(at, sound, loud)


func _shake(at: float, loud: float) -> void:
	_noise(at, loud, 0.07, 0.0, 45.0)


func _brush(at: float, loud: float) -> void:
	_noise(at, loud * 1.6, 0.2, 0.55, 17.0)


func _noise(at: float, loud: float, seconds: float, dark: float, fade: float) -> void:
	var sound := _sound(seconds)
	var smooth := 0.0
	for i in sound.size():
		smooth = lerpf(_rng.randf_range(-1.0, 1.0), smooth, dark)
		sound[i] = smooth * exp(-float(i) / RATE * fade) * _edges(i, sound.size(), 0.008, 0.02)
	_mix(at, sound, loud)


func _tick(at: float, loud: float) -> void:
	var sound := _sound(0.05)
	for i in sound.size():
		var t := float(i) / RATE
		sound[i] = (sin(TAU * 1750.0 * t) + 0.5 * sin(TAU * 2900.0 * t)) * exp(-t * 110.0) * _edges(i, sound.size(), 0.001, 0.01)
	_mix(at, sound, loud)


static func _sound(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


## Pehmeä alku ja loppu, jottei mikään sävel naksahda.
static func _edges(i: int, size: int, rise: float, fall: float) -> float:
	return minf(1.0, i / (rise * RATE)) * minf(1.0, (size - i) / (fall * RATE))


## Huoneen kaiku. Kierretään kahdesti, jotta lopun kaiku kuuluu jo alussa.
func _room(amount: float) -> void:
	var size := _out.size()
	var wet := PackedFloat32Array()
	wet.resize(size)
	for delay: int in [1116, 1447, 1791, 2203]:
		var line := PackedFloat32Array()
		line.resize(delay)
		var soft := 0.0
		var k := 0
		for turn in 2:
			var from := 0 if turn == 1 else maxi(0, size - RATE * 4)   # ensimmäinen kierros vain täyttää kaiun
			for i in range(from, size):
				var v := line[k]
				soft = lerpf(v, soft, 0.45)
				line[k] = _out[i] + soft * 0.74
				k = k + 1 if k + 1 < delay else 0
				if turn == 1:
					wet[i] += v
	for i in size:
		_out[i] += wet[i] * amount * 0.25
