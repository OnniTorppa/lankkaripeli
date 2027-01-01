extends SceneTree
## Tekee pelin äänet koodilla. Aja: godot --headless --path . --script res://tests/make_sounds.gd
## Tulos: data/sounds/<nimi>.res. Peli vain toistaa valmiit tiedostot.
## Vain taistelumusiikki: lisää loppuun -- musiikki [kansio, johon kappaleet tallentuvat myös wav-tiedostoina]

const RATE := 22050
const Composer := preload("res://tests/composer.gd")

var _rng := RandomNumberGenerator.new()


func _init() -> void:
	var args := OS.get_cmdline_user_args()
	if args.has("ovi"):
		_save("door", _door())
		quit()
		return
	_tunes(args[1] if args.size() > 1 else "")
	if args.has("musiikki"):
		quit()
		return
	_rng.seed = 7
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://data/sounds"))
	# pituus, matala jysähdys Hz, räsähdyksen vaimennus, tummuus (0..1, suuri = tumma), kaiku
	_save("revolver", _shot(0.9, 110.0, 16.0, 0.35, 0.35))
	_save("pistol", _shot(0.8, 140.0, 20.0, 0.25, 0.3))
	_save("shotgun", _shot(1.2, 70.0, 9.0, 0.55, 0.45))
	_save("rifle", _shot(1.4, 90.0, 13.0, 0.2, 0.6))
	_save("elephant", _shot(1.7, 48.0, 6.0, 0.6, 0.6))
	_save("quiet", _shot(0.35, 160.0, 34.0, 0.8, 0.05, 0.45))
	_save("bow", _bow())
	_save("hit", _thud(0.28, 95.0, 0.6))
	_save("miss", _ricochet())
	_save("swing", _swing())
	_save("explosion", _shot(2.2, 34.0, 3.2, 0.8, 0.7))
	_save("collapse", _collapse())
	_save("step", _thud(0.09, 130.0, 0.35, 0.35))
	_save("reload", _reload())
	_save("turn", _bell(660.0, 0.7, 0.35))
	_save("bell", _bell(420.0, 2.2, 0.9))
	_save("wind", _wind(8.0), true)
	_save("train", _train(4.0), true)
	_save("music", _music(), true)
	_save("rumble", _rumble(3.4))
	_save("cash", _cash())
	_save("door", _door())
	quit()


## Taistelumusiikki pakataan QOA-muotoon, joka vie viidenneksen tilasta.
func _tunes(folder: String) -> void:
	for id: String in Composer.NAMES:
		var data: PackedFloat32Array = Composer.new().make(id)
		var bytes := PackedByteArray()
		bytes.resize(data.size() * 2)
		for i in data.size():
			bytes.encode_s16(i * 2, int(data[i] * 32767.0))
		var wav := AudioStreamWAV.new()
		wav.format = AudioStreamWAV.FORMAT_16_BITS
		wav.mix_rate = RATE
		wav.data = bytes
		var path := folder.path_join(id + ".wav") if folder != "" else "user://%s_%d.wav" % [id, OS.get_process_id()]
		wav.save_to_wav(path)
		var packed := AudioStreamWAV.load_from_file(path, {"compress/mode": 2, "edit/loop_mode": 2, "edit/loop_begin": 0, "edit/loop_end": data.size()})
		if folder == "":
			DirAccess.remove_absolute(ProjectSettings.globalize_path(path))
		var error := ResourceSaver.save(packed, "res://data/sounds/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
		print("%s: %.1f s, muoto %d, kierto %d %d-%d, virhe %d" % [id, float(data.size()) / RATE, packed.format, packed.loop_mode, packed.loop_begin, packed.loop_end, error])


func _empty(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(int(seconds * RATE))
	return out


func _save(id: String, data: PackedFloat32Array, loop := false) -> void:
	var peak := 0.001
	for v in data:
		peak = maxf(peak, absf(v))
	var bytes := PackedByteArray()
	bytes.resize(data.size() * 2)
	for i in data.size():
		var end := 1.0 if loop else minf(1.0, (data.size() - i) / 400.0)   # ei naksahda lopussa
		bytes.encode_s16(i * 2, int(clampf(data[i] / peak * 0.9 * end, -1.0, 1.0) * 32767.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	if loop:
		wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
		wav.loop_end = data.size()
	var error := ResourceSaver.save(wav, "res://data/sounds/%s.res" % id, ResourceSaver.FLAG_COMPRESS)
	print("%s: %.1f s, virhe %d" % [id, float(data.size()) / RATE, error])


## Saranan narahdus ja kolahdus.
func _door() -> PackedFloat32Array:
	var out := _thud(0.5, 110.0, 0.3, 0.3)
	var phase := 0.0
	for i in out.size():
		out[i] *= 0.5
		var t := float(i) / RATE
		phase += (190.0 + 130.0 * t + 35.0 * sin(t * 61.0)) / RATE
		out[i] += (fmod(phase, 1.0) - 0.5) * sin(PI * minf(1.0, t / 0.42)) * (0.5 + 0.5 * sin(t * 140.0)) * 0.5
	return out


## Laukaus tai räjähdys: terävä räsähdys, matala jysähdys ja kaiku.
func _shot(seconds: float, low: float, decay: float, dark: float, echo: float, crack := 1.0) -> PackedFloat32Array:
	var out := _empty(seconds)
	var smooth := 0.0
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		smooth = lerpf(_rng.randf_range(-1.0, 1.0), smooth, dark)
		phase += TAU * low * (0.6 + 0.8 * exp(-t * 18.0)) / RATE
		out[i] = smooth * crack * exp(-t * decay) + sin(phase) * 0.9 * exp(-t * decay * 0.55)
	for tap: Array in [[0.09, 0.5], [0.17, 0.33], [0.29, 0.2]]:
		var shift := int(tap[0] * RATE)
		for i in range(out.size() - 1, shift, -1):
			out[i] += out[i - shift] * echo * tap[1]
	return out


func _thud(seconds: float, low: float, noise: float, crack := 1.0) -> PackedFloat32Array:
	var out := _empty(seconds)
	var smooth := 0.0
	for i in out.size():
		var t := float(i) / RATE
		smooth = lerpf(_rng.randf_range(-1.0, 1.0), smooth, 0.75)
		out[i] = (sin(TAU * low * t * (1.0 - t)) + smooth * noise * 2.0) * exp(-t * 6.0 / seconds) * crack
	return out


func _bow() -> PackedFloat32Array:
	var out := _empty(0.45)
	for i in out.size():
		var t := float(i) / RATE
		out[i] = sin(TAU * (190.0 + 25.0 * sin(t * 90.0)) * t) * exp(-t * 16.0) + _rng.randf_range(-0.2, 0.2) * exp(-t * 9.0)
	return out


## Luodin vihellys ohi.
func _ricochet() -> PackedFloat32Array:
	var out := _empty(0.5)
	var phase := 0.0
	for i in out.size():
		var t := float(i) / RATE
		phase += TAU * lerpf(2600.0, 900.0, t / 0.5) / RATE
		out[i] = (sin(phase) * 0.6 + _rng.randf_range(-0.3, 0.3)) * exp(-t * 8.0) * minf(1.0, t * 60.0)
	return out


func _swing() -> PackedFloat32Array:
	var out := _empty(0.22)
	var smooth := 0.0
	for i in out.size():
		var t := float(i) / out.size()
		smooth = lerpf(_rng.randf_range(-1.0, 1.0), smooth, 0.55)
		out[i] = smooth * sin(t * PI)
	return out


## Lautojen ja kivien ryminä.
func _collapse() -> PackedFloat32Array:
	var out := _empty(1.8)
	for k in 26:
		var knock := _thud(_rng.randf_range(0.08, 0.3), _rng.randf_range(60.0, 240.0), 0.8, _rng.randf_range(0.3, 1.0))
		var start := int(pow(_rng.randf(), 1.6) * 1.4 * RATE)
		for i in knock.size():
			if start + i < out.size():
				out[start + i] += knock[i]
	return out


func _reload() -> PackedFloat32Array:
	var out := _empty(0.5)
	for click: Array in [[0.0, 1900.0, 0.7], [0.13, 2400.0, 0.5], [0.34, 1400.0, 1.0]]:
		var start := int(click[1 - 1] * RATE)
		for i in range(start, mini(out.size(), start + 1300)):
			var t := float(i - start) / RATE
			out[i] += (sin(TAU * click[1] * t) * 0.5 + _rng.randf_range(-0.5, 0.5)) * exp(-t * 120.0) * click[2]
	return out


func _bell(tone: float, seconds: float, body: float) -> PackedFloat32Array:
	var out := _empty(seconds)
	for i in out.size():
		var t := float(i) / RATE
		for part: Array in [[1.0, 1.0, 3.0], [2.0, 0.45, 5.0], [2.76, 0.4 * body, 6.0], [5.4, 0.2 * body, 9.0]]:
			out[i] += sin(TAU * tone * part[0] * t) * part[1] * exp(-t * part[2] / seconds)
	return out


## Kassakone: vivun kolahdus, kellon kilahdus ja laatikon tömähdys.
func _cash() -> PackedFloat32Array:
	var out := _empty(1.1)
	for hit: Array in [[0.0, 0.1, 210.0, 0.5], [0.05, 0.08, 300.0, 0.35], [0.24, 0.16, 120.0, 0.5]]:
		var knock := _thud(hit[1], hit[2], 0.7, hit[3])
		for i in knock.size():
			out[int(hit[0] * RATE) + i] += knock[i]
	var ding := _bell(1560.0, 0.95, 0.5)
	for i in ding.size():
		if int(0.09 * RATE) + i < out.size():
			out[int(0.09 * RATE) + i] += ding[i] * 0.55
	return out


## Tunneli: matala kumina, joka voimistuu ja vaimenee hitaasti. Ei kimeää eikä äkillistä.
func _rumble(seconds: float) -> PackedFloat32Array:
	var out := _empty(seconds)
	var a := 0.0
	var b := 0.0
	for i in out.size():
		var t := float(i) / RATE
		a = lerpf(_rng.randf_range(-1.0, 1.0), a, 0.975)
		b = lerpf(a, b, 0.96)
		out[i] = (b * 5.0 + sin(TAU * 52.0 * t) * 0.12 + sin(TAU * 78.5 * t) * 0.06) * pow(sin(PI * t / seconds), 1.5)
	return out


## Tuuli: tasaista kohinaa, joka voimistuu ja heikkenee. Alku ja loppu sulautuvat toisiinsa.
func _wind(seconds: float) -> PackedFloat32Array:
	var long := _empty(seconds + 1.0)
	var a := 0.0
	var b := 0.0
	for i in long.size():
		var t := float(i) / RATE
		a = lerpf(_rng.randf_range(-1.0, 1.0), a, 0.965)
		b = lerpf(a, b, 0.9)
		long[i] = b * (0.65 + 0.35 * sin(TAU * t / seconds * 2.0))
	return _seamless(long, seconds)


func _seamless(long: PackedFloat32Array, seconds: float) -> PackedFloat32Array:
	var size := int(seconds * RATE)
	var over := long.size() - size
	var out := long.slice(0, size)
	for i in over:
		var t := float(i) / over
		out[i] = long[i] * sqrt(t) + long[size + i] * sqrt(1.0 - t)
	return out


## Kiskojen kolke ja jyrinä, neljä iskua sekunnissa pareittain.
func _train(seconds: float) -> PackedFloat32Array:
	var long := _empty(seconds + 0.5)
	var smooth := 0.0
	for i in long.size():
		smooth = lerpf(_rng.randf_range(-1.0, 1.0), smooth, 0.93)
		long[i] = smooth * 0.7
	var out := _seamless(long, seconds)
	for beat in int(seconds):
		for hit: Array in [[0.0, 1.0], [0.16, 0.7], [0.5, 0.9], [0.66, 0.6]]:
			var knock := _thud(0.12, 170.0, 0.5, hit[1] * 0.6)
			var start := int((beat + hit[0]) * RATE)
			for i in knock.size():
				out[(start + i) % out.size()] += knock[i]
	return out


## Hidas kitarakuvio a-mollissa. Kieli soitetaan Karplus-Strong-menetelmällä.
func _music() -> PackedFloat32Array:
	var beat := 0.46
	var chords: Array = [[45, 52, 57, 60, 64], [43, 50, 55, 59, 62], [41, 48, 53, 57, 60], [40, 47, 52, 56, 59]]
	var melody: Array = [69, -1, 72, 71, 69, -1, 64, -1, 67, -1, 71, 69, 67, -1, 62, -1, 65, -1, 69, 67, 65, -1, 60, -1, 64, -1, 68, 71, 76, -1, -1, -1]
	var rounds := 2
	var out := _empty(beat * 32 * rounds)
	for turn in rounds:
		for bar in 4:
			for i in 8:
				var start := int((turn * 32 + bar * 8 + i) * beat * RATE)
				var note: int = chords[bar][[0, 2, 3, 4, 1, 3, 4, 2][i]]
				_pluck(out, start, note, 0.5 if i % 4 else 0.75)
				var top: int = melody[bar * 8 + i]
				if turn == 1 and top > 0:
					_pluck(out, start, top, 0.6)
	return out


func _pluck(out: PackedFloat32Array, start: int, note: int, loud: float) -> void:
	var size := int(RATE / (440.0 * pow(2.0, (note - 69) / 12.0)))
	var string := PackedFloat32Array()
	string.resize(size)
	var last := 0.0
	for i in size:
		last = lerpf(_rng.randf_range(-1.0, 1.0), last, 0.5)
		string[i] = last
	for i in int(2.4 * RATE):
		var k := i % size
		var v := string[k]
		string[k] = (v + string[(k + 1) % size]) * 0.498
		out[(start + i) % out.size()] += v * loud
