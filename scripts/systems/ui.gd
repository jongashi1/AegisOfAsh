extends RefCounted
# Title, pause, options, areas, inventory and equipment menu state handling.

const Data = preload("res://scripts/data.gd")
const Constants = preload("res://scripts/constants.gd")
const Entities = preload("res://scripts/entities.gd")

const SoundEffect = Constants.SoundEffect
const InputState = Entities.InputState
static func _step_title_menu(g, input: InputState) -> void:
	if g.menu_page == Data.MenuPage.MORE:
		g._step_options_menu(input)
		return
	if g.menu_page == Data.MenuPage.AREAS:
		g._step_areas_menu(input)
		return
	var count: int = Data.menu_button_count(g.menu_page, g.menu_area_expanded)
	if count <= 0:
		return
	g.menu_hover = Data.menu_button_at(g.menu_page, input.pointer_pos, g.menu_area_expanded)
	if input.pointer_pressed and g.menu_hover >= 0:
		g.menu_selection = g.menu_hover
		g._activate_menu_button(g.menu_selection)
		return
	if input.pause_pressed:
		if g.menu_page == Data.MenuPage.MAIN:
			g.quit_confirmed = true
		else:
			g._back_to_main_menu()
		return
	if input.menu_left_pressed or input.menu_up_pressed:
		g.menu_selection = (g.menu_selection + count - 1) % count
		g.play(SoundEffect.SELECT)
	elif input.menu_right_pressed or input.menu_down_pressed:
		g.menu_selection = (g.menu_selection + 1) % count
		g.play(SoundEffect.SELECT)
	elif input.confirm_pressed:
		g._activate_menu_button(g.menu_selection)

static func _step_options_menu(g, input: InputState, from_pause: bool = false) -> void:
	if g.controls.is_capturing():
		if input.cancel_pressed or input.pointer_pressed:
			g.controls.cancel_capture()
			g.play(SoundEffect.SELECT)
			return
		if input.captured_key >= 0:
			g.controls.bind_key(g.controls.capturing_action, input.captured_key)
			g.play(SoundEffect.SELECT)
			return
		if input.captured_joy_button >= 0:
			g.controls.bind_button(g.controls.capturing_action, input.captured_joy_button)
			g.play(SoundEffect.SELECT)
			return
		return
	var count: int = Data.menu_button_count(Data.MenuPage.MORE)
	g.menu_selection = clampi(g.menu_selection, 0, count - 1)
	g.menu_hover = Data.menu_button_at(Data.MenuPage.MORE, input.pointer_pos)
	if input.pointer_pressed and g.menu_hover >= 0:
		g.menu_selection = g.menu_hover
		g._activate_options_item(g.menu_selection, from_pause)
		return
	if input.pause_pressed:
		g._leave_options_menu(from_pause)
		return
	if input.menu_left_pressed or input.menu_up_pressed:
		g.menu_selection = (g.menu_selection + count - 1) % count
		g.play(SoundEffect.SELECT)
	elif input.menu_right_pressed or input.menu_down_pressed:
		g.menu_selection = (g.menu_selection + 1) % count
		g.play(SoundEffect.SELECT)
	elif input.confirm_pressed:
		g._activate_options_item(g.menu_selection, from_pause)

static func _activate_options_item(g, index: int, from_pause: bool = false) -> void:
	if index >= 0 and index < Data.options_action_count():
		g.controls.start_capture(index)
		g.play(SoundEffect.SELECT)
	elif index == Data.options_reset_index():
		g.controls.reset_defaults()
		g.play(SoundEffect.SELECT)
	elif index == Data.options_back_index():
		g._leave_options_menu(from_pause)

static func _leave_options_menu(g, from_pause: bool) -> void:
	if from_pause or g.pause_options_open:
		g.controls.cancel_capture()
		g.pause_options_open = false
		g.menu_selection = 0
		g.menu_hover = -1
		g.pause_selection = Data.PauseButton.OPTIONS
		g.pause_hover = -1
		g.play(SoundEffect.SELECT)
	else:
		g._back_to_main_menu()

static func _back_to_main_menu(g) -> void:
	g.controls.cancel_capture()
	g.menu_page = Data.MenuPage.MAIN
	g.menu_selection = 0
	g.menu_hover = -1
	g.menu_area_expanded = -1
	g.play(SoundEffect.SELECT)

static func _open_menu_page(g, page: int) -> void:
	g.controls.cancel_capture()
	g.menu_page = page
	g.menu_selection = 0
	g.menu_hover = -1
	if page == Data.MenuPage.AREAS:
		g.menu_area_expanded = -1
	g.play(SoundEffect.SELECT)

static func _activate_menu_button(g, index: int) -> void:
	match g.menu_page:
		Data.MenuPage.MAIN:
			match index:
				Data.MainMenuButton.PLAY:
					g._open_menu_page(Data.MenuPage.PLAY)
				Data.MainMenuButton.MORE:
					g._open_menu_page(Data.MenuPage.MORE)
				Data.MainMenuButton.QUIT:
					g.quit_confirmed = true
				Data.MainMenuButton.EDITOR:
					g.editor_requested = true
		Data.MenuPage.PLAY:
			match index:
				Data.PlayMenuButton.NEW_GAME:
					g.start_new_run()
				Data.PlayMenuButton.AREAS:
					g._open_menu_page(Data.MenuPage.AREAS)
				Data.PlayMenuButton.BACK:
					g._back_to_main_menu()
		Data.MenuPage.MORE:
			g._activate_options_item(index)
		Data.MenuPage.AREAS:
			g._activate_areas_menu_item(index)

static func _step_areas_menu(g, input: InputState) -> void:
	var items: Array = Data.areas_menu_items(g.menu_area_expanded)
	var count: int = items.size()
	if count <= 0:
		return
	g.menu_selection = clampi(g.menu_selection, 0, count - 1)
	g.menu_hover = Data.areas_menu_item_at(input.pointer_pos, g.menu_area_expanded)
	if input.pointer_pressed and g.menu_hover >= 0:
		g.menu_selection = g.menu_hover
		g._activate_areas_menu_item(g.menu_selection)
		return
	if input.pause_pressed:
		g._open_menu_page(Data.MenuPage.PLAY)
		return
	if input.menu_left_pressed or input.menu_up_pressed:
		g.menu_selection = (g.menu_selection + count - 1) % count
		g.play(SoundEffect.SELECT)
	elif input.menu_right_pressed or input.menu_down_pressed:
		g.menu_selection = (g.menu_selection + 1) % count
		g.play(SoundEffect.SELECT)
	elif input.confirm_pressed:
		g._activate_areas_menu_item(g.menu_selection)

static func _activate_areas_menu_item(g, index: int) -> void:
	var items: Array = Data.areas_menu_items(g.menu_area_expanded)
	if index < 0 or index >= items.size():
		return
	var item: Dictionary = items[index]
	match str(item["type"]):
		"area":
			var area_index: int = int(item["area"])
			if g.menu_area_expanded == area_index:
				g.menu_area_expanded = -1
			else:
				g.menu_area_expanded = area_index
			# Keep selection on the same area header after expanding/collapsing.
			var new_items: Array = Data.areas_menu_items(g.menu_area_expanded)
			g.menu_selection = 0
			for i in range(new_items.size()):
				var it: Dictionary = new_items[i]
				if str(it["type"]) == "area" and int(it["area"]) == area_index:
					g.menu_selection = i
					break
			g.menu_hover = -1
			g.play(SoundEffect.SELECT)
		"level":
			g.start_level(int(item["checkpoint"]))
		"back":
			g._open_menu_page(Data.MenuPage.PLAY)

static func _step_paused(g, input: InputState) -> void:
	if g.pause_options_open:
		g._step_options_menu(input, true)
		return
	g.pause_hover = Data.pause_button_at(input.pointer_pos)
	if input.quit_pressed:
		g.quit_confirmed = true
		return
	if input.pointer_pressed and g.pause_hover >= 0:
		g.pause_selection = g.pause_hover
		g._activate_pause_selection()
		return
	if input.menu_left_pressed or input.menu_up_pressed:
		g.pause_selection = (g.pause_selection + Data.PAUSE_BUTTON_COUNT - 1) % Data.PAUSE_BUTTON_COUNT
		g.play(SoundEffect.SELECT)
	elif input.menu_right_pressed or input.menu_down_pressed:
		g.pause_selection = (g.pause_selection + 1) % Data.PAUSE_BUTTON_COUNT
		g.play(SoundEffect.SELECT)
	elif input.restart_pressed:
		g._activate_pause_selection_at(Data.PauseButton.RESTART)
	elif input.pause_pressed:
		g.screen = Data.ScreenState.PLAYING
		g.play(SoundEffect.SELECT)
	elif input.confirm_pressed:
		g._activate_pause_selection()

static func _activate_pause_selection(g) -> void:
	g._activate_pause_selection_at(g.pause_selection)

static func _activate_pause_selection_at(g, index: int) -> void:
	match index:
		Data.PauseButton.RESUME:
			g.screen = Data.ScreenState.PLAYING
			g.play(SoundEffect.SELECT)
		Data.PauseButton.RESTART:
			g.screen = Data.ScreenState.PLAYING
			g.perform_respawn(true)
		Data.PauseButton.MAIN_MENU:
			g.return_to_title()
			g.play(SoundEffect.SELECT)
		Data.PauseButton.OPTIONS:
			g.pause_options_open = true
			g.controls.cancel_capture()
			g.menu_selection = 0
			g.menu_hover = -1
			g.pause_hover = -1
			g.play(SoundEffect.SELECT)
		Data.PauseButton.QUIT:
			g.quit_confirmed = true

static func _clear_inventory_hover(g) -> void:
	g.inventory_hover_tab = -1
	g.inventory_hover_item = -1
	g.inventory_hover_equip = false
	g.inventory_hover_back = false
	g.inventory_hover_close = false
	g.inventory_stats_hover = -1
	g.inventory_hover_stats_spend = false
	g.inventory_hover_description = false

static func _open_inventory(g) -> void:
	if g.player.equipped_weapon == Data.WeaponKind.EMBERBRAND:
		g.player.owned_weapons[Data.WeaponKind.EMBERBRAND] = true
	if g.player.equipped_shield == Data.ShieldKind.AEGIS_CORE:
		g.player.owned_shields[Data.ShieldKind.AEGIS_CORE] = true
	g.screen = Data.ScreenState.INVENTORY
	g.inventory_page = Data.InventoryPage.INVENTORY
	g.inventory_menu_selection = 0
	g.inventory_menu_hover = -1
	g.inventory_slot = Data.EquipSlot.WEAPON
	g.inventory_item = g.equipment_current(Data.EquipSlot.WEAPON)
	g.inventory_stats_index = 0
	g.inventory_stats_hover = -1
	g.inventory_description_open = false
	g._clear_inventory_hover()
	g.play(SoundEffect.SELECT)

static func _close_inventory(g) -> void:
	g.screen = Data.ScreenState.PLAYING
	g.inventory_menu_hover = -1
	g._clear_inventory_hover()
	g.play(SoundEffect.SELECT)

static func _back_to_inventory_menu(g) -> void:
	# No intermediate choice screen remains; Back/close exits the interface.
	_close_inventory(g)

static func _choose_inventory_page(g, index: int) -> void:
	if index < 0 or index >= Data.INVENTORY_MENU_OPTIONS.size():
		return
	if index == 0:
		g.inventory_page = Data.InventoryPage.INVENTORY
	elif index == 1:
		g.inventory_page = Data.InventoryPage.STATS
	g.inventory_menu_selection = index
	g.inventory_description_open = false
	g._clear_inventory_hover()
	g.play(SoundEffect.SELECT)

static func _step_inventory_choice(g, input: InputState) -> void:
	if g.inventory_page == Data.InventoryPage.CHOICE:
		g.inventory_page = Data.InventoryPage.INVENTORY
	_step_inventory(g, input)

static func _step_inventory_stats(g, input: InputState) -> void:
	_step_inventory(g, input)

static func _select_inventory_tab(g, slot: int) -> void:
	if slot < 0 or slot >= Data.EQUIP_SLOT_COUNT:
		return
	g.inventory_slot = slot
	g.inventory_item = g.equipment_current(slot)
	g.inventory_description_open = false
	var options: Array = g.equipment_options(slot)
	if not options.has(g.inventory_item) and not options.is_empty():
		g.inventory_item = int(options[0])

static func _equip_inventory_selection(g) -> bool:
	if g.inventory_item == g.equipment_current(g.inventory_slot):
		g.play(SoundEffect.DENY_SOFT)
		return false
	if not g.equipment_options(g.inventory_slot).has(g.inventory_item):
		g.play(SoundEffect.DENY_SOFT)
		return false
	g._equip_item(g.inventory_slot, g.inventory_item)
	g.play(SoundEffect.SELECT)
	return true

static func _cycle_inventory_selection(g, dir: int) -> void:
	var options: Array = g.equipment_options(g.inventory_slot)
	if options.size() <= 1:
		g.play(SoundEffect.DENY_SOFT)
		return
	var idx: int = options.find(g.inventory_item)
	if idx < 0:
		idx = 0
	else:
		idx = (idx + dir + options.size()) % options.size()
	g.inventory_item = int(options[idx])
	g.inventory_description_open = false
	g.play(SoundEffect.SELECT)

static func _step_inventory(g, input: InputState) -> void:
	if g.inventory_page == Data.InventoryPage.CHOICE:
		g.inventory_page = Data.InventoryPage.INVENTORY
	g._clear_inventory_hover()
	var pos: Vector2 = input.pointer_pos
	var on_inventory: bool = g.inventory_page == Data.InventoryPage.INVENTORY
	var hovered_page: int = Data.inventory_page_at(pos)
	g.inventory_menu_hover = hovered_page
	g.inventory_hover_close = Data.inventory_close_rect().has_point(pos)
	var hovered_tab: int = -1
	var hovered_grid: int = -1
	var options: Array = []
	var hovered_stats_row: int = -1
	if on_inventory:
		hovered_tab = Data.inventory_tab_at(pos)
		hovered_grid = Data.inventory_grid_at(pos)
		options = g.equipment_options(g.inventory_slot)
		g.inventory_hover_tab = hovered_tab
		g.inventory_hover_equip = Data.inventory_equip_rect().has_point(pos)
		var desc_rect: Rect2 = Data.inventory_description_box_rect() if g.inventory_description_open else Data.inventory_description_toggle_rect()
		g.inventory_hover_description = desc_rect.has_point(pos)
		if hovered_grid >= 0 and hovered_grid < options.size():
			g.inventory_hover_item = int(options[hovered_grid])
	else:
		hovered_stats_row = Data.inventory_stats_row_at(pos)
		g.inventory_stats_hover = hovered_stats_row
		g.inventory_hover_stats_spend = Data.inventory_stats_spend_rect().has_point(pos)
	if input.pointer_pressed:
		if g.inventory_hover_close:
			g._close_inventory()
			return
		if hovered_page >= 0:
			var target_page: int = Data.InventoryPage.INVENTORY if hovered_page == 0 else Data.InventoryPage.STATS
			if g.inventory_page != target_page or g.inventory_menu_selection != hovered_page:
				g._choose_inventory_page(hovered_page)
			return
		if on_inventory:
			if g.inventory_hover_description:
				g.inventory_description_open = not g.inventory_description_open
				g.inventory_hover_description = (Data.inventory_description_box_rect() if g.inventory_description_open else Data.inventory_description_toggle_rect()).has_point(pos)
				g.play(SoundEffect.SELECT)
				return
			if g.inventory_hover_equip:
				g._equip_inventory_selection()
				return
			if hovered_tab >= 0:
				if hovered_tab != g.inventory_slot:
					g._select_inventory_tab(hovered_tab)
					g.play(SoundEffect.SELECT)
				elif g.inventory_item != g.equipment_current(hovered_tab):
					# Clicking the active tab snaps selection back to what is equipped.
					g.inventory_item = g.equipment_current(hovered_tab)
					g.inventory_description_open = false
					g.play(SoundEffect.SELECT)
				return
			if hovered_grid >= 0:
				if hovered_grid < options.size():
					var clicked_item: int = int(options[hovered_grid])
					if clicked_item == g.inventory_item:
						# A second click on the selected square equips it.
						g._equip_inventory_selection()
					else:
						g.inventory_item = clicked_item
						g.inventory_description_open = false
						g.play(SoundEffect.SELECT)
				else:
					g.play(SoundEffect.DENY_SOFT)
				return
		elif g.inventory_hover_stats_spend:
			if g.spend_spark(g.inventory_stats_index):
				g.play(SoundEffect.SELECT)
			else:
				g.play(SoundEffect.DENY_SOFT)
		elif hovered_stats_row >= 0:
			if g.inventory_stats_index != hovered_stats_row:
				g.inventory_stats_index = hovered_stats_row
				g.play(SoundEffect.SELECT)
		return
	if input.inventory_pressed or input.pause_pressed or input.cancel_pressed:
		g._close_inventory()
		return
	if input.menu_page_prev_pressed or input.menu_page_next_pressed:
		var next_index: int = 1 if on_inventory else 0
		g._choose_inventory_page(next_index)
		return
	if not on_inventory:
		var stat_count: int = Data.Progression.STAT_COUNT
		if input.menu_up_pressed or input.menu_left_pressed:
			g.inventory_stats_index = (g.inventory_stats_index + stat_count - 1) % stat_count
			g.play(SoundEffect.SELECT)
		elif input.menu_down_pressed or input.menu_right_pressed:
			g.inventory_stats_index = (g.inventory_stats_index + 1) % stat_count
			g.play(SoundEffect.SELECT)
		elif input.confirm_pressed:
			if g.spend_spark(g.inventory_stats_index):
				g.play(SoundEffect.SELECT)
			else:
				g.play(SoundEffect.DENY_SOFT)
		return
	if input.menu_left_pressed:
		g._select_inventory_tab((g.inventory_slot + Data.EQUIP_SLOT_COUNT - 1) % Data.EQUIP_SLOT_COUNT)
		g.play(SoundEffect.SELECT)
	elif input.menu_right_pressed:
		g._select_inventory_tab((g.inventory_slot + 1) % Data.EQUIP_SLOT_COUNT)
		g.play(SoundEffect.SELECT)
	elif input.menu_up_pressed:
		g._cycle_inventory_selection(-1)
	elif input.menu_down_pressed:
		g._cycle_inventory_selection(1)
	elif input.confirm_pressed:
		g._equip_inventory_selection()

static func equipment_current(g, slot: int) -> int:
	match slot:
		Data.EquipSlot.WEAPON:
			return g.equipped_weapon_kind()
		Data.EquipSlot.SHIELD:
			return g.equipped_shield_kind()
		Data.EquipSlot.ARMOR:
			return g.player.equipped_armor
	return 0

static func equipped_shield_kind(g) -> int:
	return g.player.equipped_shield

static func equipment_options(g, slot: int) -> Array:
	match slot:
		Data.EquipSlot.WEAPON:
			var weapons: Array = [Data.WeaponKind.FIST]
			weapons.append(Data.WeaponKind.WORN_BLADE)
			if g.player.owns_weapon(Data.WeaponKind.EMBERBRAND):
				weapons.append(Data.WeaponKind.EMBERBRAND)
			return weapons
		Data.EquipSlot.SHIELD:
			var shields: Array = [Data.ShieldKind.NO_SHIELD]
			shields.append(Data.ShieldKind.PLAIN_SHIELD)
			if g.player.owns_shield(Data.ShieldKind.AEGIS_CORE):
				shields.append(Data.ShieldKind.AEGIS_CORE)
			return shields
		Data.EquipSlot.ARMOR:
			var armors: Array = [Data.ArmorKind.NO_ARMOR]
			armors.append(Data.ArmorKind.GARB)
			if g.player.owns_armor(Data.ArmorKind.MAIL):
				armors.append(Data.ArmorKind.MAIL)
			if g.player.owns_armor(Data.ArmorKind.PLATE):
				armors.append(Data.ArmorKind.PLATE)
			if g.player.owns_armor(Data.ArmorKind.STRAWLET):
				armors.append(Data.ArmorKind.STRAWLET)
			return armors
	return []

static func _equip_item(g, slot: int, item: int) -> void:
	match slot:
		Data.EquipSlot.WEAPON:
			g.player.equipped_weapon = item
			if item == Data.WeaponKind.EMBERBRAND:
				g.player.owned_weapons[Data.WeaponKind.EMBERBRAND] = true
		Data.EquipSlot.SHIELD:
			match item:
				Data.ShieldKind.NO_SHIELD:
					g.player.equipped_shield = Data.ShieldKind.NO_SHIELD
					g.player.blocking = false
				Data.ShieldKind.AEGIS_CORE:
					g.player.equipped_shield = Data.ShieldKind.AEGIS_CORE
					g.player.owned_shields[Data.ShieldKind.AEGIS_CORE] = true
				_:
					g.player.equipped_shield = Data.ShieldKind.PLAIN_SHIELD
		Data.EquipSlot.ARMOR:
			g._equip_armor(item)

static func _equip_armor(g, index: int) -> void:
	if not Data.EQUIPMENT_CATALOG[Data.EquipSlot.ARMOR].has(index):
		index = clampi(index, 0, Data.ARMOR_COUNT - 1)
	if index == g.player.equipped_armor:
		return
	if index != Data.ArmorKind.NO_ARMOR:
		g.player.owned_armors[index] = true
	# Armor changes Protection/abilities; heart capacity stays fixed.
	g.player.equipped_armor = index

static func _wants_quit(g, input: InputState) -> bool:
	if g.quit_confirmed:
		return true
	return input.pause_pressed and g.screen == Data.ScreenState.ENDING
