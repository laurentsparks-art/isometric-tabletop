extends Node2D
const Canyon = preload("res://odm_canyon.gd")
const Pit = preload("res://odm_pit.gd")
var board
# Explored squares drawn as the drop (odm_canyon.gd), index -> true.
var drops: Dictionary = {}
# Explored pit squares (odm_pit.gd), index -> true, and the wall art their sides are cut from.
var holes: Dictionary = {}
var wall_art: Dictionary = {}
var floor_texture: Texture2D
var floor_region := Rect2()
var floor_material := ""

func configure() -> void:
	floor_texture = null
	floor_material = ""
	drops = {}
	holes = {}
	wall_art = {}
	if board == null or board.view.is_empty():
		return
	drops = Canyon.drops(board.view.terrain, board.width, board.height, board.view.get("explored", []))
	holes = Pit.holes(board.view.terrain, board.view.get("explored", []))
	if not holes.is_empty():
		wall_art = _wall()
	var requested := str(board.view.get("skin", {}).get("bind", {}).get(".", ""))
	var material: Dictionary = board.art.material(board.skin_id, ".", requested)
	var variant: Dictionary = material.get("variants", {}).get("default", {})
	if variant.is_empty():
		return
	floor_material = str(variant.get("file", ""))
	floor_texture = board.art.texture(str(variant.get("atlas", "")))
	floor_region = _region(variant)
	queue_redraw()

func _wall() -> Dictionary:
	var skin: Dictionary = board.art.manifest.get("skins", {}).get(board.skin_id, {})
	var material: Dictionary = board.art.material(board.skin_id, "#", str(board.view.get("skin", {}).get("bind", {}).get("#", "")))
	var variant: Dictionary = material.get("variants", {}).get("default", {})
	if variant.is_empty():
		return {}
	var texture: Texture2D = board.art.texture(str(skin.get("atlasOverrides", {}).get("#", variant.get("atlas", ""))))
	return {} if texture == null else {"texture": texture, "region": _region(variant, true)}

# A complete 128x64 floor diamond from its own guttered atlas region, or the
# whole region.
func _region(variant: Dictionary, whole := false) -> Rect2:
	var geometry: Dictionary = board.art.manifest.get("geometry", {})
	var region: Array = geometry.get("region", [128,384])
	var margin: Array = geometry.get("margin", [8,8])
	var separation: Array = geometry.get("separation", [16,16])
	var anchor: Array = geometry.get("anchor", [64,288])
	var cell: Array = variant.get("cell", [0,0])
	var corner := Vector2(int(margin[0]) + int(cell[0]) * (int(region[0]) + int(separation[0])), int(margin[1]) + int(cell[1]) * (int(region[1]) + int(separation[1])))
	return Rect2(corner, Vector2(int(region[0]), int(region[1]))) if whole else Rect2(corner + Vector2(0, int(anchor[1]) - 32), Vector2(128, 64))

# A found unseen wall stands on floor unless it hangs over the drop.
func needs_floor(tag: String, index := -1) -> bool:
	var skin: Dictionary = board.art.manifest.get("skins", {}).get(board.skin_id, {})
	return tag in ["+", "|", "^"] or (tag in ["#", "%"] and bool(skin.get("wallFloorSupport", false))) or (tag == "*" and not drops.has(index))

func supported_cells() -> Array[int]:
	var result: Array[int] = []
	if board == null or board.view.is_empty():
		return result
	for index in board.view.get("explored", []):
		var i := int(index)
		if i >= 0 and i < board.view.terrain.length() and needs_floor(board.view.terrain[i], i) and not result.has(i):
			result.append(i)
	return result

func _draw() -> void:
	if board == null or board.view.is_empty():
		return
	var skin: Dictionary = board.art.manifest.get("skins", {}).get(board.skin_id, {})
	var colour := Color(str(skin.get("supportColor", "#454741")))
	var visible: Dictionary = {}
	for index in board.view.get("visible", []):
		visible[int(index)] = true
	var known := {}
	for index in board.view.get("explored", []):
		var i := int(index)
		if i < 0 or i >= board.view.terrain.length() or board.view.terrain[i] == " ":
			continue
		known[i] = true
		if drops.has(i) or holes.has(i):
			continue
		var centre: Vector2 = board.logical_to_local(Vector2(i % board.width, i / board.width))
		var tint := Color.WHITE if visible.has(i) else Color(0.38,0.38,0.46)
		# The existing half-pixel seam guard stays under known cells only.
		var shape := PackedVector2Array([centre+Vector2(0,-32.5),centre+Vector2(64.5,0),centre+Vector2(0,32.5),centre+Vector2(-64.5,0)])
		draw_colored_polygon(shape,colour*tint)
		# Drops were skipped above, so an unseen wall here stands on floor.
		if board.view.terrain[i] in ["+", "|", "^", "*"] and floor_texture != null:
			draw_texture_rect_region(floor_texture,Rect2(centre-Vector2(64,32),Vector2(128,64)),floor_region,tint)
	if not drops.is_empty():
		Canyon.draw_drops(self, board, drops, func(i): return known.has(i), func(i): return Color.WHITE if visible.has(i) else Color(0.38,0.38,0.46), colour)
	if not holes.is_empty():
		var floor_art := {} if floor_texture == null else {"texture": floor_texture, "region": floor_region}
		Pit.draw(self, board, holes, func(i): return known.has(i), func(i): return Color.WHITE if visible.has(i) else Color(0.38,0.38,0.46), colour, wall_art, floor_art)
