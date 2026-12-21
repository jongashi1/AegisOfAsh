@tool
extends RefCounted
# Mirrored pixel canvas, matching the original software renderer's sprite transforms.

var ci: CanvasItem
var ox: int = 0
var oy: int = 0
var facing: int = 1
var flash: bool = false
var flash_color: Color = Color.WHITE
var scale: int = 1


func _init(canvas: CanvasItem, x: int, y: int, fac: int, fl: bool = false, sc: int = 1) -> void:
	ci = canvas
	ox = x
	oy = y
	facing = fac
	flash = fl
	scale = sc


func sx(lx: int, w: int = 1) -> int:
	return ox + lx * scale if facing > 0 else ox - (lx + w) * scale


func _col(c: Color) -> Color:
	return flash_color if flash else c


func px(lx: int, ly: int, c: Color) -> void:
	ci.draw_rect(Rect2(sx(lx, 1), oy + ly * scale, scale, scale), _col(c))


func rect(lx: int, ly: int, w: int, h: int, c: Color) -> void:
	ci.draw_rect(Rect2(sx(lx, w), oy + ly * scale, w * scale, h * scale), _col(c))


func blend_rect(lx: int, ly: int, w: int, h: int, c: Color, a: int) -> void:
	ci.draw_rect(Rect2(sx(lx, w), oy + ly * scale, w * scale, h * scale), Color(c.r, c.g, c.b, float(a) / 255.0))


func h_line(lx: int, ly: int, w: int, c: Color) -> void:
	rect(lx, ly, w, 1, c)


func thick_line(x0: int, y0: int, x1: int, y1: int, thickness: int, c: Color) -> void:
	var steps: int = maxi(maxi(absi(x1 - x0), absi(y1 - y0)), 1)
	for s in range(steps + 1):
		var t: float = float(s) / float(steps)
		var x: int = roundi(float(x0) + float(x1 - x0) * t)
		var y: int = roundi(float(y0) + float(y1 - y0) * t)
		var half: int = int(thickness * 0.5)
		rect(x - half, y - half, thickness, thickness, c)
