extends RefCounted
# Level map, tile collision, physics and geometry helpers.

const Data = preload("res://scripts/data.gd")


class RectD extends RefCounted:
	var x: float = 0.0
	var y: float = 0.0
	var w: float = 0.0
	var h: float = 0.0

	func _init(px: float = 0.0, py: float = 0.0, pw: float = 0.0, ph: float = 0.0) -> void:
		x = px
		y = py
		w = pw
		h = ph

	func min_x() -> float: return x
	func max_x() -> float: return x + w
	func min_y() -> float: return y
	func max_y() -> float: return y + h
	func mid_x() -> float: return x + w * 0.5
	func mid_y() -> float: return y + h * 0.5

	func intersects(o: RectD) -> bool:
		return not (o.x >= x + w or o.x + o.w <= x or o.y >= y + h or o.y + o.h <= y)

	func inset(dx: float, dy: float) -> RectD:
		return RectD.new(x + dx, y + dy, w - dx * 2.0, h - dy * 2.0)

	func offset(dx: float, dy: float) -> RectD:
		return RectD.new(x + dx, y + dy, w, h)


class TileHit extends RefCounted:
	var col: int = 0
	var row: int = 0
	var tile: int = 0

	func _init(c: int, r: int, t: int) -> void:
		col = c
		row = r
		tile = t


class LevelMap extends RefCounted:
	var width: int = Data.MAP_WIDTH
	var height: int = Data.MAP_HEIGHT
	var tiles: PackedByteArray

	func _init() -> void:
		tiles = PackedByteArray()
		tiles.resize(width * height)
		for r in range(height):
			var row: String = Data.MAP_ROWS[r]
			for c in range(mini(width, row.length())):
				var t: int = Data.Tile.EMPTY
				match row[c]:
					"#": t = Data.Tile.SOLID
					"=": t = Data.Tile.PLATFORM
					"^": t = Data.Tile.SPIKE
					"W": t = Data.Tile.CRACKED
					"H": t = Data.Tile.WARD
					_: t = Data.Tile.EMPTY
				tiles[r * width + c] = t

	func raw_tile(col: int, row: int) -> int:
		if col < 0 or col >= width or row < 0 or row >= height:
			return Data.Tile.EMPTY
		return tiles[row * width + col]

	func tile_at(col: int, row: int) -> int:
		if col < 0 or col >= width or row >= height:
			return Data.Tile.SOLID
		if row < 0:
			return Data.Tile.EMPTY
		return tiles[row * width + col]

	func is_solid(col: int, row: int) -> bool:
		var t := tile_at(col, row)
		return t == Data.Tile.SOLID or t == Data.Tile.CRACKED or t == Data.Tile.WARD or t == Data.Tile.GATE

	func is_solid_at_world(x: float, y: float) -> bool:
		return is_solid(floori(x / 16.0), floori(y / 16.0))

	func is_platform(col: int, row: int) -> bool:
		return tile_at(col, row) == Data.Tile.PLATFORM

	func set_tile(col: int, row: int, t: int) -> void:
		if col < 0 or col >= width or row < 0 or row >= height:
			return
		tiles[row * width + col] = t

	func shatter_cracked(col: int, row: int) -> Array:
		if raw_tile(col, row) != Data.Tile.CRACKED:
			return []
		return flood_remove(col, row, Data.Tile.CRACKED)

	func shatter_ward(col: int, row: int) -> Array:
		if raw_tile(col, row) != Data.Tile.WARD:
			return []
		return flood_remove(col, row, Data.Tile.WARD)

	func flood_remove(start_col: int, start_row: int, kind: int) -> Array:
		var out: Array = []
		var stack: Array = [Vector2i(start_col, start_row)]
		while not stack.is_empty():
			var p: Vector2i = stack.pop_back()
			if raw_tile(p.x, p.y) != kind:
				continue
			set_tile(p.x, p.y, Data.Tile.EMPTY)
			out.append(p)
			stack.append(Vector2i(p.x + 1, p.y))
			stack.append(Vector2i(p.x - 1, p.y))
			stack.append(Vector2i(p.x, p.y + 1))
			stack.append(Vector2i(p.x, p.y - 1))
		return out

	func set_arena_gate(closed: bool) -> void:
		for r in range(27, 30):
			for c in range(78, 80):
				set_tile(c, r, Data.Tile.GATE if closed else Data.Tile.EMPTY)

	func tiles_overlapping(rc: RectD) -> Array:
		var out: Array = []
		var t := 16.0
		var c0 := floori(rc.min_x() / t)
		var c1 := floori((rc.max_x() - 0.001) / t)
		var r0 := floori(rc.min_y() / t)
		var r1 := floori((rc.max_y() - 0.001) / t)
		if c1 < c0 or r1 < r0:
			return out
		for r in range(r0, r1 + 1):
			for c in range(c0, c1 + 1):
				var tt := tile_at(c, r)
				if tt != Data.Tile.EMPTY:
					out.append(TileHit.new(c, r, tt))
		return out


class BodyResult extends RefCounted:
	var pos: Vector2 = Vector2.ZERO
	var vel: Vector2 = Vector2.ZERO
	var hit_wall: bool = false
	var hit_ceiling: bool = false
	var landed: bool = false
	var on_ground: bool = false


static func move_body(pos: Vector2, vel: Vector2, width: float, height: float, dt: float, map, use_platforms: bool = true, drop_through: bool = false) -> BodyResult:
	var T := 16.0
	var result := BodyResult.new()
	# X axis
	var dx: float = vel.x * dt
	if absf(dx) > 0.00001:
		pos.x += dx
		var y0 := floori((pos.y - height + 0.001) / T)
		var y1 := floori((pos.y - 0.001) / T)
		if dx > 0.0:
			var col := floori((pos.x + width * 0.5 - 0.001) / T)
			for r in range(y0, y1 + 1):
				if map.is_solid(col, r):
					pos.x = float(col) * T - width * 0.5 - 0.001
					vel.x = 0.0
					result.hit_wall = true
					break
		else:
			var col := floori((pos.x - width * 0.5) / T)
			for r in range(y0, y1 + 1):
				if map.is_solid(col, r):
					pos.x = float(col + 1) * T + width * 0.5 + 0.001
					vel.x = 0.0
					result.hit_wall = true
					break
	# Y axis
	var old_y: float = pos.y
	var dy: float = vel.y * dt
	if absf(dy) > 0.00001:
		pos.y += dy
		var c0 := floori((pos.x - width * 0.5 + 0.001) / T)
		var c1 := floori((pos.x + width * 0.5 - 0.001) / T)
		if dy > 0.0:
			var has_landing := false
			var landing_y: float = 0.0
			var row := floori(pos.y / T)
			for c in range(c0, c1 + 1):
				if map.is_solid(c, row) and not has_landing:
					has_landing = true
					landing_y = float(row) * T
			if use_platforms and not drop_through:
				var r_start := maxi(0, floori((old_y - 0.001) / T))
				var r_end := maxi(r_start, floori(pos.y / T))
				for r in range(r_start, r_end + 1):
					var top := float(r) * T
					if not (old_y <= top + 0.01 and pos.y >= top):
						continue
					var found := false
					for c in range(c0, c1 + 1):
						if map.is_platform(c, r):
							found = true
							break
					if found:
						if has_landing:
							if top < landing_y:
								landing_y = top
						else:
							has_landing = true
							landing_y = top
			if has_landing:
				pos.y = landing_y
				vel.y = 0.0
				result.landed = true
				result.on_ground = true
		elif dy < 0.0:
			var head_y: float = pos.y - height
			var row := floori(head_y / T)
			for c in range(c0, c1 + 1):
				if map.is_solid(c, row):
					pos.y = float(row + 1) * T + height + 0.001
					vel.y = 0.0
					result.hit_ceiling = true
					break
	result.pos = pos
	result.vel = vel
	return result
