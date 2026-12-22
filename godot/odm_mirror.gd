extends Node2D
# Reflections in OGM's mirrors. The in-app board draws mirror glass but no
# reflections; on this table standees stand upright, so a token on or beside
# a mirror pool is mirrored into the water, and a token in front of a mirror
# wall's visible face is mirrored into that face. Each copy is a flipped,
# faded draw of the token's own standee, clipped (CLIP_CHILDREN_ONLY) to the
# mirror it falls in, so nothing is drawn outside a mirror square. Copies are
# made only of tokens the snapshot already shows.
const Canyon = preload("res://odm_canyon.gd")
const Grid = preload("res://odm_projection.gd")
const Token = preload("res://odm_token.gd")
const POOL_TONE = Color(0.72, 0.84, 1.0, 0.42)
const WALL_TONE = Color(0.85, 0.93, 1.0, 0.5)
# A pool copy is foreshortened: we look down at the water at a slant.
const POOL_SQUASH := 0.8
# The pool's layer shares z -1 with the ground layer; a far-down sort point
# draws it after the water, and its drawing is shifted back by as much.
const AFTER_GROUND := Vector2(0, 1000000)
const SHORE = Color(0.94, 0.97, 1.0, 0.85)
var board
var count := 0

# Draws only the clip shape: its children show inside it.
class Mask extends Node2D:
	var shapes: Array[PackedVector2Array] = []
	var texture: Texture2D
	var rect := Rect2()
	var region := Rect2()
	func _draw() -> void:
		draw_set_transform(-position if z_index < 0 else Vector2.ZERO)
		for shape in shapes:
			draw_colored_polygon(shape, Color.WHITE)
		if texture != null:
			draw_texture_rect_region(texture, rect, region)

class Copies extends Node2D:
	var figures: Array[Dictionary] = []
	func _draw() -> void:
		for figure in figures:
			var marker = figure.marker
			var token: Dictionary = marker.token
			var f := float(token.get("footprint", 1))
			var lift := 16.0 if token.get("elevation", "") == "flying" else 0.0
			var colour: Color = figure.colour * (Color(0.55, 0.55, 0.55) if token.get("down", false) else Color.WHITE)
			draw_set_transform(figure.at, 0.0, figure.scale)
			if marker.art_texture != null:
				var size := Vector2(marker.art_texture.get_size()) * minf(1.65, 1.0 + (f - 1) * 0.25)
				draw_texture_rect(marker.art_texture, Rect2(Vector2(-size.x / 2, -size.y - lift + 8), size), false, colour)
			else:
				var tone: Color = Token.COLOURS.get(token.get("kind", "prop"), Color.WHITE) * colour
				draw_line(Vector2.ZERO, Vector2(0, -28 - lift), tone, 5)
				draw_circle(Vector2(0, -28 - lift), 17, Color("171525") * colour)
			draw_set_transform(Vector2.ZERO)

# OGM's crisp silver rim where a mirror pool meets its shore.
class Shore extends Node2D:
	var lines: Array[Dictionary] = []
	func _draw() -> void:
		draw_set_transform(-position)
		for line in lines:
			draw_line(line.a, line.b, SHORE * line.tint, 1.5, true)

# Added in code so the approved tabletop scene stays byte-identical: right
# after the ground layer, y-sorted with the walls it reflects in.
static func attach(board: Node2D) -> Node2D:
	var node := Node2D.new()
	node.name = "Mirrors"
	node.set_script(load("res://odm_mirror.gd"))
	node.y_sort_enabled = true
	node.board = board
	board.add_child(node)
	board.move_child(node, board.ground_layer.get_index() + 1)
	return node

func clear() -> void:
	for child in get_children():
		remove_child(child)
		child.queue_free()
	count = 0

func reflections() -> int:
	return count

func rebuild() -> void:
	clear()
	if board == null or board.view.is_empty():
		return
	var visible := {}
	for index in board.view.get("visible", []):
		visible[int(index)] = true
	var pools := {}
	var walls: Array[Vector2i] = []
	for cell in board.render_cells:
		if cell.tag == Canyon.MIRROR_POOL:
			pools[cell.at.y * board.width + cell.at.x] = cell.at
		elif cell.tag == Canyon.MIRROR_WALL:
			walls.append(cell.at)
	if not pools.is_empty():
		_pool(pools, visible)
	for at in walls:
		for step in [Vector2i(1, 0), Vector2i(0, 1)]:
			_wall(at, step, visible)

func _tone(base: Color, marker, visible: Dictionary) -> Color:
	var token: Dictionary = marker.token
	return base * (Color.WHITE if visible.has(int(token.y) * board.width + int(token.x)) else Color(0.38, 0.38, 0.46))

func _covers(token: Dictionary, index: int, ring: int) -> bool:
	var f := int(token.get("footprint", 1))
	return Rect2i(int(token.x) - ring, int(token.y) - ring, f + ring * 2, f + ring * 2).has_point(Vector2i(index % board.width, index / board.width))

# One mask of every pool square, copies of every token on or beside one.
func _pool(pools: Dictionary, visible: Dictionary) -> void:
	var mask := Mask.new()
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	# Above the ground layer's water, below every token and structure.
	mask.z_index = -1
	mask.position = AFTER_GROUND
	var copies := Copies.new()
	copies.position = -AFTER_GROUND
	var shore := Shore.new()
	shore.z_index = -1
	shore.position = AFTER_GROUND + Vector2(0, 1)
	var sides := [[Vector2i(-1, 0), 3, 0], [Vector2i(0, -1), 0, 1], [Vector2i(1, 0), 1, 2], [Vector2i(0, 1), 2, 3]]
	for index in pools:
		var corners := Canyon.diamond(board.logical_to_local(Vector2(pools[index])), 0.0)
		mask.shapes.append(corners)
		var tint := Color.WHITE if visible.has(index) else Color(0.38, 0.38, 0.46)
		for side in sides:
			var n := Canyon.view_step(board, pools[index], side[0])
			if n >= 0 and not pools.has(n) and board.view.terrain[n] != " ":
				shore.lines.append({"a": corners[side[1]], "b": corners[side[2]], "tint": tint})
	add_child(shore)
	for marker in board.markers.values():
		if not pools.keys().any(func(index): return _covers(marker.token, index, 1)):
			continue
		var lift := 16.0 if marker.token.get("elevation", "") == "flying" else 0.0
		var at: Vector2 = marker.position + Vector2(0, 8 + lift + POOL_SQUASH * (8 - lift))
		copies.figures.append({"marker": marker, "at": at, "scale": Vector2(1, -POOL_SQUASH), "colour": _tone(POOL_TONE, marker, visible)})
	if copies.figures.is_empty():
		mask.free()
		copies.free()
		return
	mask.add_child(copies)
	add_child(mask)
	count += copies.figures.size()

# A wall's face toward the view step (down-right or down-left on screen) is
# the half of its tile on that side. A token standing there is mirrored
# across the face, so its copy stands inside the wall, flipped.
func _wall(at: Vector2i, step: Vector2i, visible: Dictionary) -> void:
	var tile: Dictionary = board.art_tiles.get("tiles", {}).get(Canyon.MIRROR_WALL + ":default", {})
	var front := Canyon.view_step(board, at, step)
	if tile.is_empty() or front < 0:
		return
	var size := Vector2i(board.width, board.height)
	var wall_view := Grid.to_view(Vector2(at), size, board.orientation)
	var centre: Vector2 = board.logical_to_local(Vector2(at))
	var mask := Mask.new()
	mask.clip_children = CanvasItem.CLIP_CHILDREN_ONLY
	# Sorted just after the wall's own tile, before anything in front of it.
	mask.position = centre + Vector2(0, 0.5)
	var copies := Copies.new()
	for marker in board.markers.values():
		var token: Dictionary = marker.token
		if not _covers(token, front, 0):
			continue
		var f := float(token.get("footprint", 1))
		var view := Grid.to_view(Vector2(float(token.x) + (f - 1) / 2, float(token.y) + (f - 1) / 2), size, board.orientation)
		if step.x != 0:
			view.x = 2 * (wall_view.x + 0.5) - view.x
		else:
			view.y = 2 * (wall_view.y + 0.5) - view.y
		var mirrored: Vector2 = board.logical_to_local(Grid.to_logical(view, size, board.orientation))
		copies.figures.append({"marker": marker, "at": mirrored - mask.position, "scale": Vector2(-1, 1), "colour": _tone(WALL_TONE, marker, visible)})
	if copies.figures.is_empty():
		mask.free()
		copies.free()
		return
	var source: TileSetAtlasSource = board.layer.tile_set.get_source(tile.source)
	var region := Rect2(source.get_tile_texture_region(tile.atlas))
	var origin := Vector2(source.get_tile_data(tile.atlas, 0).texture_origin)
	var half := region.size.x / 2
	# A view step along x lands down-right on screen: the tile's right half.
	var right := step.x != 0
	mask.texture = source.texture
	mask.rect = Rect2(Vector2(0.0 if right else -half, -region.size.y / 2 - 0.5) - origin, Vector2(half, region.size.y))
	mask.region = Rect2(region.position + Vector2(half if right else 0.0, 0), Vector2(half, region.size.y))
	mask.add_child(copies)
	add_child(mask)
	count += copies.figures.size()
