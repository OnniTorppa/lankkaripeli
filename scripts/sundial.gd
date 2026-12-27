extends Control
## Aurinkokompassi: päivä ylhäällä, yö alhaalla, ja osoitin kiertää kellonajan mukaan. Tunnelissa taulu on musta.

const Rules := preload("res://scripts/rules.gd")

const DOTS := 25
const DOT := 3.0
const TOP_HOUR := 13.0           # päivän ja yön keskikohdat ovat pystysuorassa
const SUN := Vector2i(12, 5)
const MOON := Vector2i(12, 19)
const STARS: Array[Vector2i] = [Vector2i(7, 18), Vector2i(17, 17), Vector2i(9, 21), Vector2i(16, 21), Vector2i(12, 15)]

static var _faces: Dictionary = {}   # pimeys -> kuva

var hour := 12.0:
	set(value):
		if not is_equal_approx(hour, value):
			hour = value
			queue_redraw()
var dark := false:                   # tunnelissa
	set(value):
		dark = value
		queue_redraw()


func _init() -> void:
	custom_minimum_size = Vector2.ONE * DOTS * DOT
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


## Kellonajan suunta taululla: 0 = ylös, myötäpäivään.
static func angle_of(at: float) -> float:
	return (at - TOP_HOUR) / 24.0 * TAU


func _draw() -> void:
	if not _faces.has(dark):
		_faces[dark] = ImageTexture.create_from_image(_face(dark))
	draw_texture_rect(_faces[dark], Rect2(Vector2.ZERO, custom_minimum_size), false)
	if dark:
		return
	var way := Vector2.UP.rotated(angle_of(hour))
	var middle := Vector2.ONE * DOTS / 2.0
	for part: Array in [[2.4, Color("2a1a10")], [1.0, Color("fff2d0")]]:
		for i in range(0, 17):
			var c := ((middle + way * i * 0.5) - Vector2.ONE * 0.5).round()
			var wide: float = part[0]
			draw_rect(Rect2((c + Vector2.ONE * (0.5 - wide / 2.0)) * DOT, Vector2.ONE * wide * DOT), part[1])


static func _face(black: bool) -> Image:
	var out := Image.create(DOTS, DOTS, false, Image.FORMAT_RGBA8)
	var night: Array = Rules.section("alert")["night"]
	for x in DOTS:
		for y in DOTS:
			var from := Vector2(x, y) - Vector2.ONE * (DOTS - 1) / 2.0
			var far := from.length()
			if far > 12.4:
				continue
			var at := fposmod(Vector2.UP.angle_to(from) / TAU * 24.0 + TOP_HOUR, 24.0)
			var color := Color("0c0a0a")
			if far > 11.3:
				color = Color("5a3a1c")
			elif far > 10.2:
				color = Color("c89a50") if (x + y) % 5 > 0 else Color("a87a38")
			elif not black:
				var is_dark := at >= float(night[0]) or at < float(night[1])
				var edge := minf(absf(at - float(night[0])), absf(at - float(night[1])))
				if is_dark:
					color = Color("141a38") if edge > 0.8 else Color("2c2450")
				else:
					color = Color("e08a48") if edge < 0.9 else (Color("e8bc78") if edge < 1.9 else Color("58a4d8"))
			out.set_pixel(x, y, color)
	if black:
		return out
	for x in range(-3, 4):
		for y in range(-3, 4):
			var c := Vector2i(x, y)
			if c.length_squared() <= 5:
				out.set_pixelv(SUN + c, Color("ffd848") if c.length_squared() <= 2 else Color("f8b830"))
			elif c.length_squared() == 9:
				out.set_pixelv(SUN + c, Color("f8b830"))
			if c.length_squared() <= 5 and (c - Vector2i(1, -1)).length_squared() > 3:
				out.set_pixelv(MOON + c, Color("f0ead0"))
	for star in STARS:
		out.set_pixelv(star, Color("e8e8ff"))
	return out