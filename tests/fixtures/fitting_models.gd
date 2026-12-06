class_name FittingModels
extends RefCounted
## test_committed_models' rows for her fittings brought over from the Unity port
## (tools/port_models.py, #874): each model's budget class and the check of its box, a
## method taking the model's box that asserts on the test it was made for.

## How far off its box a model may stand, in metres (test_committed_models.TOLERANCE).
const TOLERANCE := 0.02


## Every fitting's row, its checks asserting on [param test].
static func rows(test: GutTest) -> Dictionary:
	var porthole := Vector2.ONE * ShipFittings.PORTHOLE_RADIUS * 2.0
	var rows := {
		"porthole_inner": ["hero", _rings_its_glass.bind(porthole, "porthole_inner", test)],
		"porthole_outer": ["furniture", _rings_its_glass.bind(porthole, "porthole_outer", test)],
		"window_frame":
		["furniture", _rings_its_glass.bind(ShipFittings.WINDOW_SIZE, "window_frame", test)],
	}
	var doors := {
		"door_steel_leaf": ["hero", Vector3(-0.017, 0.013, -0.056), Vector3(1.171, 2.13, 0.041)],
		"door_steel_hinge": ["furniture", Vector3(-0.035, -0.1, -0.08), Vector3(0.035, 0.1, 0.017)],
		"door_steel_bar": ["wall decor", Vector3(-0.06, 0.0, 0.0), Vector3(0.0, 0.15, 0.04)],
		"door_steel_corner": ["wall decor", Vector3(-0.06, -0.26, 0.0), Vector3(0.26, 0.06, 0.04)],
		"door_steel_sill": ["wall decor", Vector3(0.0, 0.0, -0.03), Vector3(1.0, 0.014, 0.05)],
		"door_wood_leaf": ["hero", Vector3(-0.008, 0.009, -0.122), Vector3(1.094, 2.093, 0.058)],
		"door_wood_casing": ["wall decor", Vector3(-0.075, 0.0, 0.0), Vector3(0.0, 1.0, 0.022)],
		"door_wood_block": ["wall decor", Vector3(-0.079, 0.0, 0.0), Vector3(0.0, 0.079, 0.037)],
		"door_wood_sill": ["wall decor", Vector3(0.0, 0.0, -0.03), Vector3(1.0, 0.012, 0.03)],
		"door_wood_lining": ["wall decor", Vector3(0.0, 0.0, -1.0), Vector3(0.012, 1.0, 0.0)],
		"door_wood_transom": ["wall decor", Vector3(0.0, 0.0, -0.05), Vector3(1.0, 1.0, -0.02)],
	}
	for name: String in doors:
		var row: Array = doors[name]
		var wanted := AABB(row[1], row[2] - row[1])
		rows[name] = [row[0], _is_the_door_part_the_port_made.bind(wanted, name, test)]
	return rows


## A pane's fitting (ShipFittings._pane), made for [param glass] across and up: square
## round its middle, wider and taller than its glass, its back on its wall — set
## ShipFittings.MODEL_PROUD off it — and no deeper off it than a wall fitting may stand
## (FurnishingCheck), so it never comes between a body and its wall.
static func _rings_its_glass(box: AABB, glass: Vector2, name: String, test: GutTest) -> void:
	test.assert_almost_eq(box.get_center().x, 0.0, TOLERANCE, name + ": square across its glass")
	test.assert_gte(box.size.x, glass.x, name + ": round its glass, across")
	test.assert_lte(box.position.y, -glass.y * 0.5, name + ": round its glass, under it")
	test.assert_gte(box.end.y, glass.y * 0.5, name + ": round its glass, over it")
	var back := -ShipFittings.MODEL_PROUD - 0.001
	test.assert_gte(box.position.z, back, name + ": nothing in its wall")
	var reach: float = preload("res://tools/furnishing_check.gd").TOLERANCE
	test.assert_lte(box.end.z, reach, name + ": flat to its wall")


## A part of a door (DoorFittings), the Unity port's as tools/port_models.py brings it
## over: the box it was modelled in, which DoorFittings lays it by — across +x, up +y and
## out of its wall +z, from its pivot — to within TOLERANCE.
static func _is_the_door_part_the_port_made(
	box: AABB, wanted: AABB, name: String, test: GutTest
) -> void:
	test.assert_lt((box.position - wanted.position).length(), TOLERANCE, name + ": its pivot")
	test.assert_lt((box.end - wanted.end).length(), TOLERANCE, name + ": its far corner")
