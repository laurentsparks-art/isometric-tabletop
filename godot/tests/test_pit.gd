extends SceneTree
# OGM's pit (`&`): every explored one is a hole with a floor, cut from the
# skin's own wall and floor art, in all four rotations and never past the fog;
# whoever is in it stands on its floor.
const Pit = preload("res://odm_pit.gd")
var checks := 0
var failures := 0
func verify(ok: bool, label: String) -> void:
	checks += 1
	if not ok:
		failures += 1
		push_error(label)
func _initialize() -> void:
	call_deferred("run_tests")

func run_tests() -> void:
	var board = load("res://tabletop.tscn").instantiate()
	root.add_child(board)
	await process_frame
	var fixture: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://fixtures/pit.json"))
	var pits: Array[int] = []
	for i in fixture.terrain.length():
		if fixture.terrain[i] == Pit.PIT:
			pits.append(i)
	var ground = board.get_node("GroundSupport")
	var rev := 0
	for skin in board.art.manifest.skins:
		rev += 1
		var next: Dictionary = fixture.duplicate(true)
		next.skin = {"id": skin, "bind": board.art.manifest.skins[skin].bind}
		board.apply_snapshot({"revision": rev, "view": next})
		verify(ground.holes.keys() == pits, "Every pit square is a hole " + skin)
		verify(not ground.wall_art.is_empty() and ground.wall_art.region.size == Vector2(128, 384), "Sides cut from the skin's own wall " + skin)
		for q in 4:
			board._change_orientation(q)
			verify(board.terrain_cell_count() == next.explored.size(), "Every explored square drawn %s q=%d" % [skin, q])
			for id in ["faller", "flyer", "straddler"]:
				var token: Dictionary = board.markers[id].token
				var f := float(token.footprint)
				var level: Vector2 = board.logical_to_local(Vector2(float(token.x) + (f - 1) / 2, float(token.y) + (f - 1) / 2))
				verify(board.markers[id].position == level + Vector2(0, Pit.DEPTH if id == "faller" else 0.0), "%s stands at the right height %s q=%d" % [id, skin, q])
			await process_frame
		board._change_orientation(0)
	var fogged: Dictionary = fixture.duplicate(true)
	fogged.explored = fogged.explored.filter(func(i): return not pits.has(int(i)))
	fogged.visible = fogged.explored
	board.apply_snapshot({"revision": rev + 1, "view": fogged})
	verify(ground.holes.is_empty() and board.terrain_cell_count() == fogged.explored.size(), "No pit through fog")
	var bare: Dictionary = fixture.duplicate(true)
	bare.erase("skin")
	board.apply_snapshot({"revision": rev + 2, "view": bare})
	await process_frame
	verify(ground.holes.size() == pits.size(), "A pit without a skin is still drawn")
	board.apply_snapshot({"revision": rev + 3, "view": null})
	verify(board.terrain_cell_count() == 0, "Closure clears the pits")
	board.queue_free()
	await process_frame
	print("ODM_PIT_TESTS checks=%d failures=%d" % [checks, failures])
	quit(0 if failures == 0 else 1)
