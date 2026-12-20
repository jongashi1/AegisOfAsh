extends RefCounted
# Hand-built 5x7 bitmap font, drawn with Godot canvas primitives.

const ALIGN_LEFT := 0
const ALIGN_CENTER := 1
const ALIGN_RIGHT := 2

const GLYPHS := {
	" ": [0, 0, 0, 0, 0, 0, 0],
	"A": [14, 17, 17, 31, 17, 17, 17],
	"B": [30, 17, 17, 30, 17, 17, 30],
	"C": [14, 17, 16, 16, 16, 17, 14],
	"D": [30, 17, 17, 17, 17, 17, 30],
	"E": [31, 16, 16, 30, 16, 16, 31],
	"F": [31, 16, 16, 30, 16, 16, 16],
	"G": [14, 17, 16, 23, 17, 17, 15],
	"H": [17, 17, 17, 31, 17, 17, 17],
	"I": [31, 4, 4, 4, 4, 4, 31],
	"J": [7, 2, 2, 2, 2, 18, 12],
	"K": [17, 18, 20, 24, 20, 18, 17],
	"L": [16, 16, 16, 16, 16, 16, 31],
	"M": [17, 27, 21, 21, 17, 17, 17],
	"N": [17, 25, 21, 19, 17, 17, 17],
	"O": [14, 17, 17, 17, 17, 17, 14],
	"P": [30, 17, 17, 30, 16, 16, 16],
	"Q": [14, 17, 17, 17, 21, 18, 13],
	"R": [30, 17, 17, 30, 20, 18, 17],
	"S": [15, 16, 16, 14, 1, 1, 30],
	"T": [31, 4, 4, 4, 4, 4, 4],
	"U": [17, 17, 17, 17, 17, 17, 14],
	"V": [17, 17, 17, 17, 17, 10, 4],
	"W": [17, 17, 17, 21, 21, 27, 17],
	"X": [17, 17, 10, 4, 10, 17, 17],
	"Y": [17, 17, 10, 4, 4, 4, 4],
	"Z": [31, 1, 2, 4, 8, 16, 31],
	"0": [14, 17, 19, 21, 25, 17, 14],
	"1": [4, 12, 4, 4, 4, 4, 14],
	"2": [14, 17, 1, 2, 4, 8, 31],
	"3": [30, 1, 1, 14, 1, 1, 30],
	"4": [2, 6, 10, 18, 31, 2, 2],
	"5": [31, 16, 30, 1, 1, 17, 14],
	"6": [6, 8, 16, 30, 17, 17, 14],
	"7": [31, 1, 2, 4, 8, 8, 8],
	"8": [14, 17, 17, 14, 17, 17, 14],
	"9": [14, 17, 17, 15, 1, 2, 12],
	".": [0, 0, 0, 0, 0, 12, 12],
	",": [0, 0, 0, 0, 6, 4, 8],
	"!": [4, 4, 4, 4, 4, 0, 4],
	"?": [14, 17, 1, 2, 4, 0, 4],
	":": [0, 4, 4, 0, 4, 4, 0],
	";": [0, 4, 4, 0, 4, 4, 8],
	"-": [0, 0, 0, 31, 0, 0, 0],
	"+": [0, 4, 4, 31, 4, 4, 0],
	"/": [1, 2, 2, 4, 8, 8, 16],
	"(": [2, 4, 8, 8, 8, 4, 2],
	")": [8, 4, 2, 2, 2, 4, 8],
	"[": [14, 8, 8, 8, 8, 8, 14],
	"]": [14, 2, 2, 2, 2, 2, 14],
	"<": [2, 4, 8, 16, 8, 4, 2],
	">": [8, 4, 2, 1, 2, 4, 8],
	"=": [0, 0, 31, 0, 31, 0, 0],
	"'": [4, 4, 0, 0, 0, 0, 0],
	"\"": [10, 10, 0, 0, 0, 0, 0],
	"%": [25, 26, 2, 4, 8, 11, 19],
	"&": [12, 18, 20, 8, 21, 18, 13],
	"*": [0, 21, 14, 31, 14, 21, 0],
	"#": [10, 10, 31, 10, 31, 10, 10],
	"_": [0, 0, 0, 0, 0, 0, 31],
	"^": [4, 10, 17, 0, 0, 0, 0],
	"~": [0, 0, 8, 21, 2, 0, 0],
	"|": [4, 4, 4, 4, 4, 4, 4],
}


static func width(text: String, scale: int = 1) -> int:
	var n: int = text.length()
	if n == 0:
		return 0
	return n * 6 * scale - scale


static func height(scale: int = 1) -> int:
	return 7 * scale


static var _upper_cache: Dictionary = {}
static var _glyph_pixel_cache: Dictionary = {}


static func _glyph(ch: String) -> Array:
	return GLYPHS.get(ch, GLYPHS[" "])


static func _upper(text: String) -> String:
	if _upper_cache.has(text):
		return _upper_cache[text]
	var up: String = text.to_upper()
	_upper_cache[text] = up
	return up


static func _glyph_pixels(ch: String) -> Array:
	if _glyph_pixel_cache.has(ch):
		return _glyph_pixel_cache[ch]
	var bits: Array = _glyph(ch)
	var pixels: Array = []
	for ri in range(7):
		var row_bits: int = bits[ri]
		if row_bits == 0:
			continue
		for ci2 in range(5):
			if (row_bits & (1 << (4 - ci2))) != 0:
				pixels.append(Vector2i(ci2, ri))
	_glyph_pixel_cache[ch] = pixels
	return pixels


static func draw_raw(ci: CanvasItem, text: String, x: int, y: int, color: Color, scale: int) -> void:
	var cursor: int = x
	for i in range(text.length()):
		var ch: String = text[i]
		var pixels: Array = _glyph_pixels(ch)
		if scale == 1:
			for p in pixels:
				ci.draw_rect(Rect2(cursor + p.x, y + p.y, 1, 1), color)
		else:
			for p in pixels:
				ci.draw_rect(Rect2(cursor + p.x * scale, y + p.y * scale, scale, scale), color)
		cursor += 6 * scale


static func draw(ci: CanvasItem, text: String, x: int, y: int, color: Color, scale: int = 1, align: int = 0, shadow = null, shadow_offset = null) -> void:
	var up: String = _upper(text)
	var w: int = width(up, scale)
	var start_x: int = x
	if align == ALIGN_CENTER:
		start_x = x - w / 2
	elif align == ALIGN_RIGHT:
		start_x = x - w
	if shadow != null:
		var off: int = scale if shadow_offset == null else int(shadow_offset)
		draw_raw(ci, up, start_x + off, y + off, shadow, scale)
	draw_raw(ci, up, start_x, y, color, scale)


static func draw_outlined(ci: CanvasItem, text: String, x: int, y: int, color: Color, outline: Color, shadow, scale: int = 5, align: int = 0, dither_highlight = null) -> void:
	var up: String = _upper(text)
	var w: int = width(up, scale)
	var start_x: int = x
	if align == ALIGN_CENTER:
		start_x = x - w / 2
	elif align == ALIGN_RIGHT:
		start_x = x - w
	var o: int = maxi(1, scale / 2)
	if shadow != null:
		draw_raw(ci, up, start_x + o * 2, y + o * 2, shadow, scale)
	var offs: Array = [[-o, 0], [o, 0], [0, -o], [0, o], [-o, -o], [o, -o], [-o, o], [o, o]]
	for d in offs:
		draw_raw(ci, up, start_x + d[0], y + d[1], outline, scale)
	draw_raw(ci, up, start_x, y, color, scale)
	if dither_highlight != null and scale >= 2:
		var hi: Color = dither_highlight
		var cursor: int = start_x
		for i in range(up.length()):
			var bits: Array = _glyph(up[i])
			for ri in range(7):
				var row_bits: int = bits[ri]
				for ci2 in range(5):
					if (row_bits & (1 << (4 - ci2))) == 0:
						continue
					var above_on: bool = ri > 0 and (bits[ri - 1] & (1 << (4 - ci2))) != 0
					var left_on: bool = ci2 > 0 and (row_bits & (1 << (4 - (ci2 - 1)))) != 0
					if not above_on or not left_on:
						ci.draw_rect(Rect2(cursor + ci2 * scale, y + ri * scale, scale, maxi(1, scale / 3)), hi)
			cursor += 6 * scale


# Unused by current screens; retained as a public multi-line drawing helper.
static func draw_wrapped(ci: CanvasItem, lines: Array, x: int, y: int, line_height: int, color: Color, scale: int = 1, align: int = 0, shadow = null) -> void:
	for i in range(lines.size()):
		draw(ci, str(lines[i]), x, y + i * line_height, color, scale, align, shadow)
