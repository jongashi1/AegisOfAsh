extends RefCounted
# Shared UI palette and menu panel/button primitives.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const PixelFont = preload("res://scripts/pixel_font.gd")

const COLOR_FRAME_DARK := 0x0D0917
const COLOR_GOLD := 0xE5B45A
const COLOR_GOLD_DARK := 0xB07A3C
const COLOR_GOLD_LIGHT := 0xFFE08A
const COLOR_DIVIDER := 0x3D2E57
const COLOR_TEXT_SHADOW := 0x0B0714
const COLOR_OVERLAY_DARK := 0x05030A

static func draw_menu_panel(ci: CanvasItem, px: int, py: int, pw: int, ph: int) -> void:
	D.rect(ci, px - 2, py - 2, pw + 4, ph + 4, Data.rgb(COLOR_FRAME_DARK))
	D.rect(ci, px, py, pw, ph, Data.rgb(0x181126))
	D.rect(ci, px, py, pw, ph, Data.rgb(0x221832))
	D.rect(ci, px + 2, py + 2, pw - 4, ph - 4, Data.rgb(0x171024))
	D.h_line(ci, px, py, pw, Data.rgb(COLOR_GOLD))
	D.h_line(ci, px, py + ph - 1, pw, Data.rgb(COLOR_GOLD))
	D.v_line(ci, px, py, ph, Data.rgb(COLOR_GOLD))
	D.v_line(ci, px + pw - 1, py, ph, Data.rgb(COLOR_GOLD))
	D.h_line(ci, px + 6, py + 5, pw - 12, Data.rgb(0x6E4E35))
	D.h_line(ci, px + 6, py + ph - 6, pw - 12, Data.rgb(0x6E4E35))
	for dx in [px + 8, px + pw - 11]:
		D.rect(ci, dx, py + 8, 3, 3, Data.rgb(COLOR_GOLD_LIGHT))
		D.rect(ci, dx, py + ph - 11, 3, 3, Data.rgb(COLOR_GOLD_LIGHT))

static func draw_menu_button(ci: CanvasItem, rect: Rect2, label: String, selected: bool, hovered: bool, scale: int = 1) -> void:
	var bx: int = int(rect.position.x)
	var by: int = int(rect.position.y)
	var bw: int = int(rect.size.x)
	var bh: int = int(rect.size.y)
	if selected:
		D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(COLOR_GOLD))
	elif hovered:
		D.rect(ci, bx - 1, by - 1, bw + 2, bh + 2, Data.rgb(0x8D6B45))
	D.rect(ci, bx, by, bw, bh, Data.rgb(0x2E2046) if selected else Data.rgb(0x1B132A))
	D.h_line(ci, bx + 2, by + 2, bw - 4, Data.rgb(0x5A4378) if selected else Data.rgb(0x32264A))
	var ty: int = by + int((bh - PixelFont.height(scale)) / 2.0)
	if selected:
		D.rect(ci, bx + 5, by + int((bh - 3) / 2.0), 3, 3, Data.rgb(COLOR_GOLD_LIGHT))
		D.rect(ci, bx + 6, by + int((bh - 3) / 2.0) + 1, 1, 1, Data.rgb(0xFFF8E4))
		PixelFont.draw(ci, label, bx + int(bw / 2.0), ty, Data.rgb(0xFFF4D0), scale, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))
	elif hovered:
		PixelFont.draw(ci, label, bx + int(bw / 2.0), ty, Data.rgb(0xFFE4B0), scale, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))
	else:
		PixelFont.draw(ci, label, bx + int(bw / 2.0), ty, Data.rgb(0xCFC0E0), scale, PixelFont.ALIGN_CENTER, Data.rgb(COLOR_TEXT_SHADOW))
