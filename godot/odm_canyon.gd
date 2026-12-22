extends RefCounted
# OGM's mirror canyon (OGM src/lib/battlemap/types.ts and unseen.ts): five
# tags the author TileSet has no tiles for. None gets new painted art: each
# borrows the skin material of the tag it reads as and adds a procedural look,
# after the in-app board (OGM battleMapCanyon.tsx).
#
#   _  the drop: a void with cliff faces under every rim, drawn by GroundSupport
#   =  an unseen platform: the drop with a faint see-through floor over it
#   *  an unseen wall: its ground with a faint wall of force over it
#   %  a mirror wall: the skin's wall, silvered
#   :  a mirror pool: the skin's water, dark and glassy with a sky sheen
#
# OGM sends `=` and `*` only to the GM and to players once their party has
# found them (an unfound platform arrives as `_`, an unfound wall as the
# ground it looks like), so drawing them never gives a square away.

const Grid = preload("res://odm_projection.gd")
const CHASM = "_"
const PLATFORM = "="
const UNSEEN_WALL = "*"
const MIRROR_WALL = "%"
const MIRROR_POOL = ":"
# The tag whose skin material each one is drawn from ("" for none).
const BORROWS = {"_": "", "=": ".", "*": "#", "%": "#", ":": "~"}
const EFFECTS = {"=": "platform", "*": "hidden", "%": "mirror", ":": "pool"}
const VOID_FAR = Color("0c121d")
const VOID_NEAR = Color("05070d")
const FACE_DEPTH := 56.0
static var materials: Dictionary = {}

static func is_canyon(tag: String) -> bool:
	return BORROWS.has(tag)

# One shared material per look; the shaders read each tile's own texture.
static func effect(tag: String) -> ShaderMaterial:
	var kind: String = EFFECTS.get(tag, "")
	if kind.is_empty():
		return null
	if not materials.has(kind):
		var material := ShaderMaterial.new()
		var hidden := kind in ["hidden", "platform"]
		material.shader = load("res://shaders/hidden.gdshader" if hidden else "res://shaders/mirror.gdshader")
		if hidden:
			# A platform's floor is a thin diamond over the dark: a little more body.
			material.set_shader_parameter("body", 0.45 if kind == "platform" else 0.3)
		else:
			material.set_shader_parameter("pool", kind == "pool")
		materials[kind] = material
	return materials[kind]

# What each unseen wall stands over, read as OGM's apparentWalls reads it:
# each run takes the ground most of its neighbours show, a platform counting
# as the drop and a tie going to the drop. Walls, doors, mirrors and unknown
# squares are no ground to copy. Returns index -> tag.
static func apparent_walls(terrain: String, width: int, height: int) -> Dictionary:
	var out := {}
	var seen := {}
	for start in terrain.length():
		if terrain[start] != UNSEEN_WALL or seen.has(start):
			continue
		var run: Array[int] = []
		var votes := {}
		var queue: Array[int] = [start]
		seen[start] = true
		while not queue.is_empty():
			var index: int = queue.pop_back()
			run.append(index)
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var x: int = index % width + dx
					var y: int = index / width + dy
					if (dx == 0 and dy == 0) or x < 0 or y < 0 or x >= width or y >= height:
						continue
					var next := y * width + x
					var tag := terrain[next]
					if tag == UNSEEN_WALL:
						if not seen.has(next):
							seen[next] = true
							queue.append(next)
						continue
					var looks := CHASM if tag == PLATFORM else tag
					if looks in ["#", MIRROR_WALL, "+", "|", " "]:
						continue
					votes[looks] = votes.get(looks, 0) + 1
		var best := "."
		var most := 0
		for tag in votes:
			if votes[tag] > most or (votes[tag] == most and tag == CHASM):
				best = tag
				most = votes[tag]
		for index in run:
			out[index] = best
	return out

# The explored squares drawn as the drop: the chasm, a platform over it, and
# an unseen wall hung in the canyon's air.
static func drops(terrain: String, width: int, height: int, explored: Array) -> Dictionary:
	var under := apparent_walls(terrain, width, height) if terrain.contains(UNSEEN_WALL) else {}
	var out := {}
	for index in explored:
		var i := int(index)
		if i < 0 or i >= terrain.length():
			continue
		var tag := terrain[i]
		if tag == CHASM or tag == PLATFORM or (tag == UNSEEN_WALL and under.get(i, "") == CHASM):
			out[i] = true
	return out

static func diamond(centre: Vector2, grow := 0.5) -> PackedVector2Array:
	return PackedVector2Array([centre + Vector2(0, -32 - grow), centre + Vector2(64 + grow, 0), centre + Vector2(0, 32 + grow), centre + Vector2(-64 - grow, 0)])

# The logical square one step from `at` along a view axis, or -1 off the board.
static func view_step(board, at: Vector2i, step: Vector2i) -> int:
	var size := Vector2i(board.width, board.height)
	var view := Grid.to_view(Vector2(at), size, board.orientation) + Vector2(step)
	var p := Vector2i(Grid.to_logical(view, size, board.orientation).round())
	if p.x < 0 or p.y < 0 or p.x >= board.width or p.y >= board.height:
		return -1
	return p.y * board.width + p.x

# The drop seen from above, after OGM's Gorge: a dark floor far below, the far
# cliff faces (the two upper edges of the diamond on screen) falling away in
# the skin's own rock colour with a little strata, the near rims' shadow, and
# a lit lip wherever the drop meets ground someone has seen. Faces continue
# into the drop squares in front, so a wide canyon reads as one gorge.
static func draw_drops(canvas: CanvasItem, board, cells: Dictionary, known: Callable, tint_of: Callable, rock: Color) -> void:
	var shapes := {}
	for i in cells:
		var centre: Vector2 = board.logical_to_local(Vector2(i % board.width, i / board.width))
		shapes[i] = diamond(centre)
		var tint: Color = tint_of.call(i)
		var deep := PackedVector2Array(shapes[i])
		canvas.draw_polygon(deep, PackedColorArray([VOID_FAR * tint, VOID_FAR.lerp(VOID_NEAR, 0.5) * tint, VOID_NEAR * tint, VOID_FAR.lerp(VOID_NEAR, 0.5) * tint]))
	# [view step, edge from, edge to, far side]; corners run top, right, bottom, left.
	var sides := [[Vector2i(-1, 0), 3, 0, true], [Vector2i(0, -1), 0, 1, true], [Vector2i(1, 0), 1, 2, false], [Vector2i(0, 1), 2, 3, false]]
	for i in cells:
		var at := Vector2i(i % board.width, i / board.width)
		var corners: PackedVector2Array = diamond(board.logical_to_local(Vector2(at)), 0.0)
		var tint: Color = tint_of.call(i)
		for side in sides:
			var n := view_step(board, at, side[0])
			if n < 0 or cells.has(n) or not known.call(n):
				continue
			var a: Vector2 = corners[side[1]]
			var b: Vector2 = corners[side[2]]
			if side[3]:
				var clip: Array = [shapes[i]]
				for step in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1)]:
					var front := view_step(board, at, step)
					if cells.has(front):
						clip.append(shapes[front])
				_face(canvas, a, b, clip, rock, tint)
				canvas.draw_line(a, b, rock.lightened(0.35) * tint, 2.0, true)
			else:
				var shade := PackedVector2Array([a, b, b - Vector2(0, 14), a - Vector2(0, 14)])
				for part in Geometry2D.intersect_polygons(shade, shapes[i]):
					var colours := PackedColorArray()
					for p in part:
						colours.append(Color(0, 0, 0, 0.6 * (1.0 - clampf(_below(p, a, b) / -14.0, 0.0, 1.0))))
					canvas.draw_polygon(part, colours)
				canvas.draw_line(a, b, rock.lightened(0.15) * tint, 1.5, true)

# How far `p` lies below the edge a-b, in pixels (negative above it).
static func _below(p: Vector2, a: Vector2, b: Vector2) -> float:
	return p.y - lerpf(a.y, b.y, clampf((p.x - a.x) / (b.x - a.x), 0.0, 1.0))

static func _face(canvas: CanvasItem, a: Vector2, b: Vector2, clip: Array, rock: Color, tint: Color) -> void:
	var face := PackedVector2Array([a, b, b + Vector2(0, FACE_DEPTH), a + Vector2(0, FACE_DEPTH)])
	var lit := rock.lightened(0.05)
	for shape in clip:
		for part in Geometry2D.intersect_polygons(face, shape):
			var colours := PackedColorArray()
			for p in part:
				var t := clampf(_below(p, a, b) / FACE_DEPTH, 0.0, 1.0)
				var c := lit.lerp(rock.darkened(0.6), t).lerp(VOID_NEAR, t * t)
				c.a = 1.0 - t * t * 0.9
				colours.append(c * tint)
			canvas.draw_polygon(part, colours)
		# Two faint strata lines along the rock, as OGM's Strata.
		for depth in [9.0, 20.0]:
			var line := PackedVector2Array([a + Vector2(0, depth), b + Vector2(0, depth)])
			for piece in Geometry2D.clip_polyline_with_polygon(line, shape):
				canvas.draw_polyline(piece, Color(0, 0, 0, 0.45 - depth / 60.0) * tint, 1.0, true)
