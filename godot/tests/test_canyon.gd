extends SceneTree
# OGM's five mirror canyon tags: every explored one is drawn (no holes), from
# the skin's own materials, in all four rotations, and never past the fog.
const Canyon = preload("res://odm_canyon.gd")
var checks := 0
var failures := 0
func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func _initialize() -> void:
	call_deferred("run_tests")

func cell_tile(board, tag: String, i: int) -> Dictionary:
	var at: Vector2i = board.logical_to_cell(Vector2i(i % board.width, i / board.width))
	var layer: TileMapLayer = board.surface_layer(tag)
	if layer.get_cell_source_id(at) < 0:
		return {}
	var source: TileSetAtlasSource = layer.tile_set.get_source(layer.get_cell_source_id(at))
	return {"source": source, "data": source.get_tile_data(layer.get_cell_atlas_coords(at), 0)}

func run_tests() -> void:
	var board = load("res://tabletop.tscn").instantiate()
	root.add_child(board)
	await process_frame
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://fixtures/canyon.json"))
	var shaders := {"=": "hidden", "*": "hidden", "%": "mirror", ":": "mirror"}
	var rev := 0
	for skin in board.art.manifest.skins:
		rev += 1
		var next: Dictionary = fixture.duplicate(true)
		next.skin = {"id": skin, "bind": board.art.manifest.skins[skin].bind}
		board.apply_snapshot({"revision": rev, "view": next})
		var ground = board.get_node("GroundSupport")
		for q in 4:
			board._change_orientation(q)
			verify(board.terrain_cell_count() == next.explored.size(), "Every explored canyon square drawn %s q=%d" % [skin, q])
			for tag in shaders:
				var i: int = next.terrain.find(tag)
				var tile := cell_tile(board, tag, i)
				verify(not tile.is_empty(), "Canyon tile placed %s %s q=%d" % [skin, tag, q])
				if tile.is_empty():
					continue
				verify(tile.data.get_custom_data("ODM-TAG") == tag, "Canyon tile tagged " + tag)
				verify(tile.data.material != null and tile.data.material.shader.resource_path.ends_with(shaders[tag] + ".gdshader"), "Canyon effect %s %s" % [skin, tag])
				var borrowed: Dictionary = board.art.material(skin, Canyon.BORROWS[tag], str(next.skin.bind.get(Canyon.BORROWS[tag], "")))
				var atlas: String = str(board.art.manifest.skins[skin].get("atlasOverrides", {}).get(Canyon.BORROWS[tag], borrowed.variants.default.atlas))
				verify(tile.source.texture.resource_path.ends_with(atlas), "Borrows the skin's own %s art %s %s" % [Canyon.BORROWS[tag], skin, tag])
			var chasm: int = next.terrain.find("_")
			var at: Vector2i = board.logical_to_cell(Vector2i(chasm % board.width, chasm / board.width))
			verify(board.layer.get_cell_source_id(at) == -1 and board.ground_layer.get_cell_source_id(at) == -1, "The drop has no tile " + skin)
			verify(ground.drops.keys() == [chasm, chasm + 1], "Drop drawn under the chasm and the platform only " + skin)
			verify(ground.supported_cells().has(chasm + 2), "Unseen wall over floor stands on floor " + skin)
		board._change_orientation(0)
	# The mirror pool and the token in front of the mirror wall are reflected.
	var mirrored: Dictionary = fixture.duplicate(true)
	mirrored.skin = {"id": "stone-dungeon", "bind": {}}
	mirrored.tokens.append({"id": "wader", "kind": "pc", "name": "Wader", "x": 7, "y": 4, "mine": false, "down": false, "footprint": 1})
	rev += 1
	board.apply_snapshot({"revision": rev, "view": mirrored})
	var mirrors: Node2D = board.mirrors
	verify(mirrors.get_index() == board.ground_layer.get_index() + 1, "Reflections sort after the ground layer")
	# The pool (7,4) reflects Wader in it, the barrel and the large foe beside
	# it: three copies at every quarter. The wall (6,4) reflects only what
	# stands before one of its two visible faces: Wader at q=0 and q=1, the
	# large foe at q=1 and q=2, nobody at q=3, when both stand behind it.
	var expected := {0: 4, 1: 5, 2: 4, 3: 3}
	for q in 4:
		board._change_orientation(q)
		verify(mirrors.reflections() == expected[q], "Reflections at q=%d: %d" % [q, mirrors.reflections()])
		var walls := 0
		for mask in mirrors.get_children():
			if "lines" in mask:
				verify(mask.lines.size() == 4, "Shore rim on the pool's four sides q=%d" % q)
				continue
			verify(mask.clip_children == CanvasItem.CLIP_CHILDREN_ONLY, "Copies clipped to the mirror")
			verify(mask.shapes.size() == 1 or mask.texture != null, "Pool mask holds the pool, wall mask the wall")
			walls += 1 if mask.texture != null else 0
		verify(walls == expected[q] - 3, "One wall mask per lit face with a token q=%d" % q)
	board._change_orientation(0)
	# Fog: an unexplored canyon square is not drawn, nor reflected in.
	var fogged: Dictionary = mirrored.duplicate(true)
	fogged.explored = fogged.explored.filter(func(i): return int(i) < 40 or int(i) > 48)
	fogged.visible = fogged.visible.filter(func(i): return int(i) < 40 or int(i) > 48)
	rev += 1
	board.apply_snapshot({"revision": rev, "view": fogged})
	verify(board.terrain_cell_count() == fogged.explored.size(), "Fogged canyon squares absent")
	verify(board.get_node("GroundSupport").drops.is_empty() and mirrors.reflections() == 0, "No drop or reflection through fog")
	# Without a skin each canyon tag falls back to the author tile it borrows.
	var bare: Dictionary = fixture.duplicate(true)
	bare.erase("skin")
	rev += 1
	board.apply_snapshot({"revision": rev, "view": bare})
	verify(board.terrain_cell_count() == bare.explored.size(), "Author fallback leaves no holes")
	# OGM's apparentWalls: a run takes the ground most neighbours show.
	verify(Canyon.apparent_walls("_*_", 3, 1) == {1: "_"}, "Wall hung over the drop")
	verify(Canyon.apparent_walls(".*.", 3, 1) == {1: "."}, "Wall across a corridor")
	verify(Canyon.apparent_walls("=*.", 3, 1) == {1: "_"}, "A platform counts as the drop; a tie goes to the drop")
	verify(Canyon.apparent_walls("#*#", 3, 1) == {1: "."}, "Walls are no ground: floor")
	verify(Canyon.apparent_walls("_** .", 5, 1) == {1: "_", 2: "_"}, "A run shares one ground; unknown squares do not vote")
	rev += 1
	board.apply_snapshot({"revision": rev, "view": null})
	verify(board.terrain_cell_count() == 0 and mirrors.reflections() == 0, "Closure clears canyon visuals")
	board.queue_free()
	await process_frame
	print("ODM_CANYON_TESTS checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
