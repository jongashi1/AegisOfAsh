extends RefCounted
# Frame composition: world, covers, HUD, banners, overlays and title screen.

const Data = preload("res://scripts/data.gd")
const D = preload("res://scripts/draw.gd")
const Style = preload("res://scripts/render/renderer_style.gd")
const TextureAssets = preload("res://scripts/assets.gd")
const Assets = preload("res://scripts/render/renderer_assets.gd")
const WorldRender = preload("res://scripts/render/renderer_world.gd")
const Hud = preload("res://scripts/render/renderer_hud.gd")
const Inventory = preload("res://scripts/render/renderer_inventory.gd")
const Menus = preload("res://scripts/render/renderer_menus.gd")

# Native 1280x720 output is produced by scaling the 480x270 logical canvas by 8/3.
const SCALE := 8.0 / 3.0

# Shared menu/inventory palette.
const COLOR_FRAME_DARK = Style.COLOR_FRAME_DARK
const COLOR_GOLD = Style.COLOR_GOLD
const COLOR_GOLD_DARK = Style.COLOR_GOLD_DARK
const COLOR_GOLD_LIGHT = Style.COLOR_GOLD_LIGHT
const COLOR_DIVIDER = Style.COLOR_DIVIDER
const COLOR_TEXT_SHADOW = Style.COLOR_TEXT_SHADOW
const COLOR_OVERLAY_DARK = Style.COLOR_OVERLAY_DARK
const ARMOR_ICON = Inventory.ARMOR_ICON



static func worn_blade_texture() -> Texture2D:
	return TextureAssets.worn_blade_texture()


static func no_shield_texture() -> Texture2D:
	return TextureAssets.no_shield_texture()


static func no_armor_texture() -> Texture2D:
	return TextureAssets.no_armor_texture()


static func plain_shield_texture() -> Texture2D:
	return TextureAssets.plain_shield_texture()


static func leather_set_texture() -> Texture2D:
	return TextureAssets.leather_set_texture()


static func ember_plate_texture() -> Texture2D:
	return TextureAssets.ember_plate_texture()


static func iron_mail_texture() -> Texture2D:
	return TextureAssets.iron_mail_texture()


static func aegis_core_texture() -> Texture2D:
	return TextureAssets.aegis_core_texture()


static func draw_aegis_core_icon(ci: CanvasItem, x: int, y: int) -> void:
	Assets.draw_aegis_core_icon(ci, x, y)


static func spark_texture() -> Texture2D:
	return TextureAssets.spark_texture()


static func draw_spark_icon(ci: CanvasItem, x: int, y: int) -> void:
	Assets.draw_spark_icon(ci, x, y)


static func flames_texture() -> Texture2D:
	return TextureAssets.flames_texture()


static func strawlmet_texture() -> Texture2D:
	return TextureAssets.strawlmet_texture()


static func draw_flames_icon(ci: CanvasItem, x: int, y: int, alpha: float = 1.0) -> void:
	Assets.draw_flames_icon(ci, x, y, alpha)


static func emberbrand_texture() -> Texture2D:
	return TextureAssets.emberbrand_texture()


static func draw_emberbrand_icon(ci: CanvasItem, x: int, y: int) -> void:
	Assets.draw_emberbrand_icon(ci, x, y)


static func draw_worn_blade_icon(ci: CanvasItem, x: int, y: int) -> void:
	Assets.draw_worn_blade_icon(ci, x, y)


static func draw_plain_shield_icon(ci: CanvasItem, x: int, y: int) -> void:
	Assets.draw_plain_shield_icon(ci, x, y)


static func fist_texture() -> Texture2D:
	return TextureAssets.fist_texture()


static func draw_fist_icon(ci: CanvasItem, x: int, y: int) -> void:
	Assets.draw_fist_icon(ci, x, y)


static func draw_no_shield_icon(ci: CanvasItem, x: int, y: int) -> void:
	Assets.draw_no_shield_icon(ci, x, y)


static func background_texture(name: String) -> Texture2D:
	return TextureAssets.background_texture(name)


static func draw_background_picture(ci: CanvasItem, name: String, alpha: float = 1.0) -> void:
	Assets.draw_background_picture(ci, name, alpha)


static func room_picture(g, room_id: int) -> String:
	return WorldRender.room_picture(g, room_id)


static func tile_visible_in_room(col: int, row: int, room: int) -> bool:
	return WorldRender.tile_visible_in_room(col, row, room)


static func tile_visible_in_rooms(col: int, row: int, rooms: Array) -> bool:
	return WorldRender.tile_visible_in_rooms(col, row, rooms)


static func room_x_span(room: int) -> Vector2:
	return WorldRender.room_x_span(room)


static func draw_frame(ci: CanvasItem, g) -> void:
	# All game drawing happens in the 480x270 logical space, scaled to 1280x720.
	ci.draw_set_transform(Vector2.ZERO, 0.0, Vector2(SCALE, SCALE))
	ci.draw_rect(Rect2(0, 0, Data.WIDTH, Data.HEIGHT), Color.BLACK)
	if g.screen == Data.ScreenState.TITLE:
		render_title_screen(ci, g)
		return
	render_world(ci, g)
	render_hud(ci, g)
	if g.screen == Data.ScreenState.PLAYING and g.show_touch_controls:
		render_touch_controls(ci, g)
	if g.screen == Data.ScreenState.PAUSED:
		if g.pause_options_open:
			render_more_menu(ci, g)
		else:
			render_pause_overlay(ci, g)
	if g.screen == Data.ScreenState.INVENTORY:
		render_inventory_overlay(ci, g)
	if g.screen == Data.ScreenState.ENDING:
		render_ending_overlay(ci, g)
	if g.screen == Data.ScreenState.PLAYING:
		if g.player.dead:
			var a: int = clampi(int(g.player.death_timer / 1.2 * 190.0), 0, 190)
			D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(COLOR_OVERLAY_DARK), a)
		elif g.fade_in > 0.0:
			var a2: int = clampi(int(g.fade_in / 0.85 * 255.0), 0, 255)
			D.blend_rect(ci, 0, 0, Data.WIDTH, Data.HEIGHT, Data.rgb(COLOR_OVERLAY_DARK), a2)


static func current_player_pose(g) -> int:
	return WorldRender.current_player_pose(g)


static func render_world(ci: CanvasItem, g) -> void:
	WorldRender.render_world(ci, g)


static func _draw_wall_strip(ci: CanvasItem, x0: int, w: int, inner_on_right: bool) -> void:
	WorldRender._draw_wall_strip(ci, x0, w, inner_on_right)


static func draw_room_edge_fillers(ci: CanvasItem, g, cam: Vector2, rooms: Array) -> void:
	WorldRender.draw_room_edge_fillers(ci, g, cam, rooms)


static func _ca(c: Color, a: float) -> Color:
	return WorldRender._ca(c, a)


static func _ai(a: int, f: float) -> int:
	return WorldRender._ai(a, f)


static func draw_surface_earth_cover(ci: CanvasItem, g, cam: Vector2, alpha: float = 1.0) -> void:
	WorldRender.draw_surface_earth_cover(ci, g, cam, alpha)


static func draw_underground_top_cover(ci: CanvasItem, g, cam: Vector2, alpha: float = 1.0) -> void:
	WorldRender.draw_underground_top_cover(ci, g, cam, alpha)


static func draw_world_decor(ci: CanvasItem, g, cam: Vector2, rooms: Array) -> void:
	WorldRender.draw_world_decor(ci, g, cam, rooms)


static func draw_visible_tiles(ci: CanvasItem, g, cam: Vector2, rooms: Array) -> void:
	WorldRender.draw_visible_tiles(ci, g, cam, rooms)


static func render_hud(ci: CanvasItem, g) -> void:
	Hud.render_hud(ci, g)


static func render_touch_controls(ci: CanvasItem, g) -> void:
	Hud.render_touch_controls(ci, g)


static func draw_zone_banner(ci: CanvasItem, g) -> void:
	Hud.draw_zone_banner(ci, g)


static func draw_big_banner(ci: CanvasItem, g) -> void:
	Hud.draw_big_banner(ci, g)


static func draw_pause_button(ci: CanvasItem, index: int, label: String, selected: bool, hovered: bool) -> void:
	Menus.draw_pause_button(ci, index, label, selected, hovered)


static func render_pause_overlay(ci: CanvasItem, g) -> void:
	Menus.render_pause_overlay(ci, g)




static func draw_armor_icon(ci: CanvasItem, x: int, y: int, tier: int) -> void:
	Inventory.draw_armor_icon(ci, x, y, tier)


static func draw_equipment_icon(ci: CanvasItem, slot: int, item: int, center_x: int, center_y: int) -> void:
	Inventory.draw_equipment_icon(ci, slot, item, center_x, center_y)


static func item_art_bounds(slot: int, item: int) -> Vector2i:
	return Inventory.item_art_bounds(slot, item)


static func item_preview_scale(slot: int, item: int) -> int:
	return Inventory.item_preview_scale(slot, item)


static func item_grid_scale(slot: int, item: int) -> int:
	return Inventory.item_grid_scale(slot, item)


static func item_texture_rect(slot: int, item: int) -> Rect2:
	return Inventory.item_texture_rect(slot, item)


static func item_texture(slot: int, item: int) -> Texture2D:
	return Inventory.item_texture(slot, item)


static func _scaled_px(ci: CanvasItem, ax: int, ay: int, x: int, y: int, s: int, c: Color) -> void:
	Inventory._scaled_px(ci, ax, ay, x, y, s, c)


static func _scaled_rect(ci: CanvasItem, ax: int, ay: int, x: int, y: int, w: int, h: int, s: int, c: Color) -> void:
	Inventory._scaled_rect(ci, ax, ay, x, y, w, h, s, c)


static func draw_no_shield_art(ci: CanvasItem, ax: int, ay: int, s: int) -> void:
	Inventory.draw_no_shield_art(ci, ax, ay, s)


static func draw_no_armor_art(ci: CanvasItem, ax: int, ay: int, s: int) -> void:
	Inventory.draw_no_armor_art(ci, ax, ay, s)


# Draws an item's pixel art at an exact integer scale, centred on (cx, cy).
static func draw_item_art_centered(ci: CanvasItem, slot: int, item: int, cx: int, cy: int, scale: int) -> void:
	Inventory.draw_item_art_centered(ci, slot, item, cx, cy, scale)


static func draw_inventory_tab(ci: CanvasItem, slot: int, selected: bool, hovered: bool) -> void:
	Inventory.draw_inventory_tab(ci, slot, selected, hovered)


static func draw_inventory_page_tab(ci: CanvasItem, index: int, selected: bool, hovered: bool) -> void:
	Inventory.draw_inventory_page_tab(ci, index, selected, hovered)


static func draw_inventory_nav(ci: CanvasItem, g) -> void:
	Inventory.draw_inventory_nav(ci, g)


static func draw_flames_counter(ci: CanvasItem, g) -> void:
	Inventory.draw_flames_counter(ci, g)


static func draw_inventory_description_box(ci: CanvasItem, g, slot: int, item: int) -> void:
	Inventory.draw_inventory_description_box(ci, g, slot, item)


static func draw_inventory_preview(ci: CanvasItem, g, slot: int, item: int) -> void:
	Inventory.draw_inventory_preview(ci, g, slot, item)


static func wrap_inventory_text(text: String, max_chars: int) -> Array:
	return Inventory.wrap_inventory_text(text, max_chars)


static func draw_inventory_detail(ci: CanvasItem, slot: int, item: int, current_item: int) -> void:
	Inventory.draw_inventory_detail(ci, slot, item, current_item)


static func draw_inventory_primary_button(ci: CanvasItem, rect: Rect2, label: String, hovered: bool) -> void:
	Inventory.draw_inventory_primary_button(ci, rect, label, hovered)


static func draw_inventory_equipped_button(ci: CanvasItem, rect: Rect2, label: String) -> void:
	Inventory.draw_inventory_equipped_button(ci, rect, label)


static func choice_item_scale(slot: int, item: int) -> int:
	return Inventory.choice_item_scale(slot, item)


static func render_inventory_choice_overlay(ci: CanvasItem, g) -> void:
	Inventory.render_inventory_choice_overlay(ci, g)


static func render_stats_overlay(ci: CanvasItem, g) -> void:
	Inventory.render_stats_overlay(ci, g)


static func render_inventory_overlay(ci: CanvasItem, g) -> void:
	Inventory.render_inventory_overlay(ci, g)



static func render_ending_overlay(ci: CanvasItem, g) -> void:
	Menus.render_ending_overlay(ci, g)


static func draw_menu_panel(ci: CanvasItem, px: int, py: int, pw: int, ph: int) -> void:
	Style.draw_menu_panel(ci, px, py, pw, ph)


static func draw_menu_button(ci: CanvasItem, rect: Rect2, label: String, selected: bool, hovered: bool, scale: int = 1) -> void:
	Style.draw_menu_button(ci, rect, label, selected, hovered, scale)


static func render_title_backdrop(ci: CanvasItem, g) -> void:
	Menus.render_title_backdrop(ci, g)


static func render_title_screen(ci: CanvasItem, g) -> void:
	Menus.render_title_screen(ci, g)


static func render_main_menu(ci: CanvasItem, g) -> void:
	Menus.render_main_menu(ci, g)


static func render_play_menu(ci: CanvasItem, g) -> void:
	Menus.render_play_menu(ci, g)


static func render_more_menu(ci: CanvasItem, g) -> void:
	Menus.render_more_menu(ci, g)


static func render_areas_menu(ci: CanvasItem, g) -> void:
	Menus.render_areas_menu(ci, g)
