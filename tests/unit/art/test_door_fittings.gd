extends GutTest
## Her doors (DoorFittings, #874): the Unity port's frames and leaves on her doorways,
## laid out from her layout alone. Every leaf lies open on its face of its wall, within
## its reach of it and clear of whatever stands there, and no two leaves meet.

const SHIPS: Array[String] = ["steamer", "freighter", "ferry"]
## How far into its wall a leaf's vertex may stand, in metres.
const SLACK := 0.001


func _space(ship: String) -> ShipSpace:
	return ShipSpace.new(load("res://data/ships/%s.tres" % ship))


func _leaves(space: ShipSpace) -> Array[DoorFittings.Doorway]:
	var leaves: Array[DoorFittings.Doorway] = []
	var laid := DoorFittings.doorways(space)
	for lintel: ShipBlocker in laid:
		if laid[lintel].face >= 0:
			leaves.append(laid[lintel])
	return leaves


func test_the_steamer_has_a_door_of_every_kind() -> void:
	var kinds := {}
	var laid := DoorFittings.doorways(_space("steamer"))
	for lintel: ShipBlocker in laid:
		kinds[laid[lintel].kind] = true
	for kind: DoorFittings.Kind in DoorFittings.Kind.values():
		assert_true(kinds.has(kind), "a %s door" % DoorFittings.Kind.keys()[kind])
	assert_gt(_leaves(_space("steamer")).size(), 0, "a leaf open somewhere")


func test_a_watertight_door_stands_where_her_structure_has_one() -> void:
	var space := _space("steamer")
	var laid := DoorFittings.doorways(space)
	for lintel: ShipBlocker in laid:
		var doorway: DoorFittings.Doorway = laid[lintel]
		if doorway.kind != DoorFittings.Kind.WATERTIGHT:
			continue
		var middle := Vector2(lintel.area.get_center())
		var found := false
		for opening: ShipOpening in space.layout.structure.openings:
			var at := Vector2(opening.centre.x, opening.centre.z)
			if opening.kind == ShipOpening.Kind.WATERTIGHT_DOOR and at.distance_to(middle) < 0.3:
				found = true
		assert_true(found, "a watertight door under %s" % lintel.resource_scene_unique_id)
		assert_eq(doorway.face, -1, "a watertight door slides: no leaf swings open")


## Every vertex of [param doorway]'s leaf, where it is drawn.
static func _drawn(doorway: DoorFittings.Doorway) -> PackedVector3Array:
	var place := DoorFittings.leaf_place(doorway)
	var mesh := ShipModel.named(DoorFittings.leaf_model(doorway)).mesh
	var drawn := PackedVector3Array()
	for surface in mesh.get_surface_count():
		for vertex: Vector3 in mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX]:
			drawn.append(place * vertex)
	return drawn


func test_every_leaf_lies_on_its_face_within_its_reach() -> void:
	for ship in SHIPS:
		var space := _space(ship)
		for doorway: DoorFittings.Doorway in _leaves(space):
			var face := doorway.low if doorway.face == 0 else doorway.high
			var wall := doorway.point(0.0, face, 0.0)
			var out := doorway.outward(doorway.face)
			var near := INF
			var far := -INF
			for vertex: Vector3 in _drawn(doorway):
				near = minf(near, (vertex - wall).dot(out))
				far = maxf(far, (vertex - wall).dot(out))
			var named := "%s's leaf at %s" % [ship, wall]
			assert_gte(near, -SLACK, named + ": nothing of it in its wall")
			assert_lte(far, DoorFittings.LEAF_OFF, named + ": flat to its wall")


func test_no_leaf_lies_over_another_or_where_anything_stands() -> void:
	for ship in SHIPS:
		var space := _space(ship)
		var lain: Array[Rect2] = []
		for doorway: DoorFittings.Doorway in _leaves(space):
			var drawn := _drawn(doorway)
			var plan := Rect2(Vector2(drawn[0].x, drawn[0].z), Vector2.ZERO)
			for vertex: Vector3 in drawn:
				plan = plan.expand(Vector2(vertex.x, vertex.z))
			var top := doorway.sill + DoorFittings.LEAF_TOP
			assert_true(space.clear(plan, doorway.sill, top), "%s: clear at %s" % [ship, plan])
			for other: Rect2 in lain:
				assert_false(other.intersects(plan), "%s: two leaves at %s" % [ship, plan])
			lain.append(plan)


func test_her_leaves_are_laid_the_same_every_time() -> void:
	var first := _leaves(_space("ferry"))
	var faces := []
	for doorway in first:
		faces.append([doorway.point(doorway.from, doorway.low, doorway.sill), doorway.face])
	# Another ship between, so the ferry is laid out afresh.
	_leaves(_space("steamer"))
	var again := _leaves(_space("ferry"))
	assert_eq(again.size(), first.size(), "as many leaves")
	for index in mini(again.size(), first.size()):
		var doorway := again[index]
		var seen := [doorway.point(doorway.from, doorway.low, doorway.sill), doorway.face]
		assert_eq(seen, faces[index], "leaf %d where it was" % index)
