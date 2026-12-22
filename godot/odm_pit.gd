extends RefCounted
# OGM's pit (`&`, OGM src/lib/battlemap/types.ts): a hole ten feet deep with a
# floor to stand on, unlike the canyon's drop. It is built from the skin's own
# approved art and nothing new: the skin's wall block seen from inside the
# hole for its two far sides, and the skin's floor at the bottom, in shade.
# Pit squares side by side share one hole.

const Canyon = preload("res://odm_canyon.gd")
const PIT = "&"
# How far down the pit floor lies on screen. A true ten feet would hide the
# floor of a one-square pit behind its near rim.
const DEPTH := 26.0
const SHADE := Color(0.5, 0.48, 0.5)

# The explored pit squares, index -> true.
static func holes(terrain: String, explored: Array) -> Dictionary:
	var out := {}
	if not terrain.contains(PIT):
		return out
	for index in explored:
		var i := int(index)
		if i >= 0 and i < terrain.length() and terrain[i] == PIT:
			out[i] = true
	return out

# A figure wholly in a pit stands on its floor. One in the air does not.
static func sink(terrain: String, width: int, token: Dictionary) -> float:
	if str(token.get("elevation", "")) == "flying":
		return 0.0
	var size := maxi(1, int(token.get("footprint", 1)))
	for dy in size:
		for dx in size:
			var x := int(token.x) + dx
			var i := (int(token.y) + dy) * width + x
			if x < 0 or x >= width or i < 0 or i >= terrain.length() or terrain[i] != PIT:
				return 0.0
	return DEPTH

# `wall` and `floor` are {texture, region}: the 128x384 wall block with its
# base diamond centred at (64, 288), and the 128x64 floor diamond.
static func draw(canvas: CanvasItem, board, cells: Dictionary, known: Callable, tint_of: Callable, rock: Color, wall: Dictionary, floor_art: Dictionary) -> void:
	for i in cells:
		var at := Vector2i(i % board.width, i / board.width)
		var centre: Vector2 = board.logical_to_local(Vector2(at))
		var shape := Canyon.diamond(centre)
		var tint: Color = tint_of.call(i)
		canvas.draw_colored_polygon(shape, rock.darkened(0.65) * tint)
		# The floor of this square and of the three behind it: lowered, each
		# reaches into the squares in front.
		for step in [Vector2i(-1, -1), Vector2i(-1, 0), Vector2i(0, -1), Vector2i.ZERO]:
			var from := Canyon.view_step(board, at, step)
			if not cells.has(from):
				continue
			var low: Vector2 = board.logical_to_local(Vector2(from % board.width, from / board.width)) + Vector2(0, DEPTH)
			for part in Geometry2D.intersect_polygons(Canyon.diamond(low), shape):
				_textured(canvas, part, floor_art, low - Vector2(64, 32), SHADE * tint)
	# [view step, edge from, edge to, far side]; corners run top, right, bottom, left.
	var sides := [[Vector2i(-1, 0), 3, 0, true], [Vector2i(0, -1), 0, 1, true], [Vector2i(1, 0), 1, 2, false], [Vector2i(0, 1), 2, 3, false]]
	for i in cells:
		var at := Vector2i(i % board.width, i / board.width)
		var centre: Vector2 = board.logical_to_local(Vector2(at))
		var corners := Canyon.diamond(centre, 0.0)
		var tint: Color = tint_of.call(i)
		for side in sides:
			var n := Canyon.view_step(board, at, side[0])
			if n < 0 or cells.has(n) or not known.call(n):
				continue
			var a: Vector2 = corners[side[1]]
			var b: Vector2 = corners[side[2]]
			if side[3]:
				# The square behind as a wall block standing on the pit's floor:
				# the face it turns to us is the pit's far side.
				var block: Vector2 = board.logical_to_local(Vector2(n % board.width, n / board.width)) + Vector2(-64, DEPTH - 288)
				var clip: Array = [Canyon.diamond(centre)]
				for step in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					var front := Canyon.view_step(board, at, step)
					if cells.has(front):
						clip.append(Canyon.diamond(board.logical_to_local(Vector2(front % board.width, front / board.width))))
				var face := PackedVector2Array([a, b, b + Vector2(0, DEPTH), a + Vector2(0, DEPTH)])
				for hole in clip:
					for part in Geometry2D.intersect_polygons(face, hole):
						# A hedge or a crystal has gaps: the skin's rock shows behind.
						canvas.draw_colored_polygon(part, rock.darkened(0.35) * tint)
						_textured(canvas, part, wall, block, Color(0.86, 0.84, 0.86) * tint)
						_fade(canvas, part, a, b, DEPTH, 0.0, 0.55)
					# What the wall keeps off the floor at its foot.
					var foot := PackedVector2Array([a + Vector2(0, DEPTH), b + Vector2(0, DEPTH), b + Vector2(0, DEPTH + 9), a + Vector2(0, DEPTH + 9)])
					for part in Geometry2D.intersect_polygons(foot, hole):
						_fade(canvas, part, a + Vector2(0, DEPTH), b + Vector2(0, DEPTH), 9.0, 0.5, 0.0)
				canvas.draw_line(a, b, rock.lightened(0.3) * tint, 2.0, true)
			else:
				var near := PackedVector2Array([a, b, b - Vector2(0, 10), a - Vector2(0, 10)])
				for part in Geometry2D.intersect_polygons(near, Canyon.diamond(centre)):
					_fade(canvas, part, a - Vector2(0, 10), b - Vector2(0, 10), 10.0, 0.0, 0.5)
				canvas.draw_line(a, b, rock.lightened(0.15) * tint, 1.5, true)

static func _textured(canvas: CanvasItem, points: PackedVector2Array, art: Dictionary, origin: Vector2, tint: Color) -> void:
	if art.is_empty():
		return
	var size: Vector2 = art.texture.get_size()
	var region: Rect2 = art.region
	var uvs := PackedVector2Array()
	for p in points:
		uvs.append((region.position + (p - origin).clamp(Vector2.ZERO, region.size)) / size)
	canvas.draw_colored_polygon(points, tint, uvs, art.texture)

# Black over `points`, from one strength at the edge a-b to another `depth` below it.
static func _fade(canvas: CanvasItem, points: PackedVector2Array, a: Vector2, b: Vector2, depth: float, first: float, last: float) -> void:
	var colours := PackedColorArray()
	for p in points:
		var top := lerpf(a.y, b.y, clampf((p.x - a.x) / (b.x - a.x), 0.0, 1.0))
		colours.append(Color(0, 0, 0, lerpf(first, last, clampf((p.y - top) / depth, 0.0, 1.0))))
	canvas.draw_polygon(points, colours)
