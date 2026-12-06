class_name DoorFittings
extends RefCounted
## Her doors (#874), as the Unity port draws them (its DoorFittings), from her layout
## alone: a doorway is a gap under a lintel (ShipArt.DOOR_FROM), NARROWEST to WIDEST
## wide and LOWEST high or more, in a wall no thicker than WALL_THICK, and it is dressed
## as what it leads to: a panelled wooden door between two rooms people live in (her
## cells' kind, ACCOMMODATION, either side); a heavy steel frame round a watertight
## door's; a steel weathertight door everywhere else, to the weather and her working
## spaces. Each frame is the port's models (tools/port_models.py) laid on both faces of
## the wall from short pieces to the doorway's own width and height, its sill across
## the foot; a leaf is its model scaled to the doorway and stands open, back against
## the wall (OPEN), where her layout leaves it room: wall behind it, a deck under it,
## nothing standing, no stair, no glass and no other leaf where it lies. Her doors are
## doorways in the sim, open and never shut: nothing here closes or narrows a way. The
## frame stands on the wall round the gap, and a leaf lies within LEAF_OFF of its wall,
## where no body's centre comes. Every leaf is laid out once for the whole of her, in her
## blockers' order (_lay), so a stretch drawn alone draws the doors the whole ship does.

enum Kind { WATERTIGHT, STEEL, WOOD }

## The doorway every part was modelled for, which a leaf is scaled from.
const WIDE := 1.1
const HIGH := 2.1
## A steel leaf's hinge pin: how far proud of the wall and outside the jamb; a wooden
## leaf's, how far proud.
const PIN_OUT := 0.085
const PIN_ASIDE := 0.045
const WOOD_PIN_OUT := 0.012
## How long a piece of the steel frame's straight run is as modelled, how long one is
## laid (a few pieces' worth, its rivet drawn out with it, so a frame is a few dozen
## triangles), how far its rounded corner reaches along each leg, and how wide its band.
const BAR := 0.15
const STEEL_RUN := 0.45
const CORNER := 0.26
const BAND := 0.06
## How far a leaf stands open, and how far off its wall any of it may stand: its knob
## or its dogs, its far edge turned OPEN short of flat — never so far as a body's centre
## comes to a wall (its radius, 0.4).
const OPEN := deg_to_rad(176.0)
const LEAF_OFF := 0.25
## How much wall a leaf wants past its own width, how far it is kept from the wall's
## face, how high what it lies over is kept clear, and how far round it no glass of
## her structure's may reach, in metres.
const LEAF_PAST := 0.08
## How far past its width a leaf's rectangle reaches along its wall.
const LEAF_REACH_PAST := 0.1
const LEAF_CLEAR := 0.015
const LEAF_TOP := 2.0
const GLASS_CLEAR := 0.05
## A doorway: its width, its height at the least, and its wall's thickness at the most.
const NARROWEST := 0.55
const WIDEST := 1.6
const LOWEST := 1.7
const WALL_THICK := 0.3
## The highest door: a doorway higher has a board over its door (a transom).
const TALLEST := 2.2
## How far a probe stands off a face to ask what is beyond it, how high, and how near
## two walls stand to be one line.
const PROBE := 0.3
const PROBE_UP := 1.0
const NEAR := 0.011
## The steps a leaf's wall is sampled at, and the cells her walls are found by.
const WALL_STEP := 0.1
const WALL_CELL := 2.0
## The hinges a steel leaf hangs on, over its sill as modelled.
const HINGES: Array[float] = [0.38, 1.72]
## The parts (assets/models, from the Unity port).
const STEEL_LEAF := "door_steel_leaf"
const STEEL_HINGE := "door_steel_hinge"
const STEEL_BAR := "door_steel_bar"
const STEEL_CORNER := "door_steel_corner"
const STEEL_SILL := "door_steel_sill"
const WOOD_LEAF := "door_wood_leaf"
const WOOD_CASING := "door_wood_casing"
const WOOD_BLOCK := "door_wood_block"
const WOOD_SILL := "door_wood_sill"
const WOOD_LINING := "door_wood_lining"
const WOOD_TRANSOM := "door_wood_transom"

## Her doorways laid out (_lay), for the layout they were laid out for: by lintel, its
## Doorway; and every leaf's rectangle of her plan and its sill, in laying order.
static var _laid_for: ShipLayout
static var _doorways := {}
static var _leaves: Array[Rect2] = []
static var _leaf_sills := PackedFloat32Array()
static var _walls: SpatialIndex
static var _guard := Mutex.new()


## One doorway, as _lay found it: its wall along x or z, its jambs along the wall, the
## wall's faces across it, its sill and its head; its kind; and where its leaf lies
## open — the face (0 its low one, 1 its high one) and whether at its from jamb — or
## -1 for none.
class Doorway:
	var along_x: bool
	var from: float
	var to: float
	var low: float
	var high: float
	var sill: float
	var head: float
	var kind: Kind
	var face := -1
	var at_from := true

	func width() -> float:
		return to - from

	## A point of ship space on its wall's line: so far along it, so far across, so high.
	func point(along: float, across: float, height: float) -> Vector3:
		return Vector3(along, height, across) if along_x else Vector3(across, height, along)

	## Its wall's way along, in ship space.
	func along() -> Vector3:
		return Vector3.RIGHT if along_x else Vector3.BACK

	## Its wall's way out of face [param side].
	func outward(side: int) -> Vector3:
		var across := Vector3.BACK if along_x else Vector3.RIGHT
		return across * (-1.0 if side == 0 else 1.0)

	## How high its door is: the gap, but a gap over TALLEST takes a door HIGH and a
	## transom over it.
	func door() -> float:
		var gap := head - sill
		return gap if gap <= TALLEST else HIGH


## Draws the door under [param lintel] into [param mesh], on [param space]'s deck at
## [param deck]: its frame on both faces of its wall and its leaf where one was laid;
## false where the gap is no doorway (_doorway), which ShipArt frames plain.
static func build(mesh: ShipMesh, space: ShipSpace, lintel: ShipBlocker, deck: float) -> bool:
	var doorway: Doorway = _laid(space).get(lintel)
	if doorway == null or not is_equal_approx(doorway.sill, deck):
		return false
	var width := doorway.width()
	var door := doorway.door()
	var over := doorway.head - doorway.sill - door
	var thick := doorway.high - doorway.low
	var along := doorway.along()
	for side in 2:
		var face := doorway.low if side == 0 else doorway.high
		var outward := doorway.outward(side)
		var from := doorway.point(doorway.from, face, doorway.sill)
		var to := doorway.point(doorway.to, face, doorway.sill)
		var inside := not space.outdoors(
			(from + to) * 0.5 + outward * PROBE + Vector3.UP * PROBE_UP
		)
		if doorway.kind == Kind.WOOD:
			_wooden(mesh, from, to, along, outward, width, door)
		else:
			var painted := {}
			if doorway.kind == Kind.WATERTIGHT or inside:
				painted = {ShipPaints.white: ShipPaints.steel}
			_steel(mesh, from, to, along, outward, width, door, painted, doorway.kind)
		if side != 0:
			continue
		if doorway.kind == Kind.WOOD:
			# The boards lining the doorway through the wall, and over its door.
			var lined := Vector3(1.0, thick, door)
			_put(mesh, WOOD_LINING, _stand(from, along, outward, Vector3.UP, lined))
			_put(mesh, WOOD_LINING, _stand(to, -along, outward, Vector3.UP, lined))
			var head := from + Vector3.UP * door
			var spanned := Vector3(1.0, thick, width)
			_put(mesh, WOOD_LINING, _stand(head, Vector3.DOWN, outward, along, spanned))
		if over > 0.02:
			var board := Vector3(width, thick / 0.07, over)
			var boarded := {}
			if doorway.kind != Kind.WOOD:
				var plate := (
					ShipPaints.steel if doorway.kind == Kind.WATERTIGHT else ShipPaints.white
				)
				boarded = {ShipPaints.teak: plate}
			var place := _stand(from + Vector3.UP * door, along, outward, Vector3.UP, board)
			_put(mesh, WOOD_TRANSOM, place, boarded)
	if doorway.face >= 0:
		_leaf(mesh, space, doorway, door)
	return true


## Every doorway of [param space]'s layout, by its lintel, laid out once a layout.
static func _laid(space: ShipSpace) -> Dictionary:
	_guard.lock()
	if _laid_for != space.layout:
		_lay(space)
	var laid := _doorways
	_guard.unlock()
	return laid


## Finds every doorway of [param space]'s layout, its kind and where its leaf lies: on
## the first face and the first jamb with the wall to carry it and room to lie in, clear
## of every leaf laid before it, in her blockers' order.
static func _lay(space: ShipSpace) -> void:
	var layout := space.layout
	_laid_for = layout
	_doorways = {}
	_leaves = []
	_leaf_sills = PackedFloat32Array()
	_walls = SpatialIndex.new(SpatialIndex.bounds_of(layout), WALL_CELL)
	for index in layout.blockers.size():
		var wall := layout.blockers[index]
		if wall.shape == ShipBlocker.Shape.BOX and space.is_wall(wall):
			_walls.insert(index, wall.area.grow(NEAR), wall.bottom, wall.top)
	var cells := CellMap.new(layout.structure) if layout.structure != null else null
	for blocker: ShipBlocker in layout.blockers:
		if blocker.shape != ShipBlocker.Shape.BOX or not space.is_wall(blocker):
			continue
		var deck := space.deck_under(blocker.area.get_center(), blocker.bottom)
		if is_nan(deck) or blocker.bottom - deck <= ShipArt.DOOR_FROM:
			continue
		var doorway := _doorway(space, blocker, deck)
		if doorway == null:
			continue
		doorway.kind = _kind_of(layout, cells, doorway)
		_doorways[blocker] = doorway
		if doorway.kind != Kind.WATERTIGHT:
			_find_leaf(space, doorway)


## The doorway under [param lintel] over [param deck], or null where the gap is none:
## too narrow or wide, too low, in too thick a wall, or with an end past the deck.
static func _doorway(space: ShipSpace, lintel: ShipBlocker, deck: float) -> Doorway:
	var area := lintel.area
	var doorway := Doorway.new()
	doorway.along_x = area.size.x >= area.size.y
	doorway.from = area.position.x if doorway.along_x else area.position.y
	doorway.to = area.end.x if doorway.along_x else area.end.y
	doorway.low = area.position.y if doorway.along_x else area.position.x
	doorway.high = area.end.y if doorway.along_x else area.end.x
	doorway.sill = deck
	doorway.head = lintel.bottom
	var width := doorway.width()
	if width < NARROWEST or width > WIDEST or doorway.high - doorway.low > WALL_THICK:
		return null
	if doorway.head - doorway.sill < LOWEST:
		return null
	var across := (doorway.low + doorway.high) * 0.5
	for jamb: float in [doorway.from, doorway.to]:
		var at := doorway.point(jamb, across, 0.0)
		if not is_equal_approx(space.deck_under(Vector2(at.x, at.z), lintel.bottom), deck):
			return null
	return doorway


## What [param doorway] is dressed as: a watertight door where her structure has one in
## it, a wooden one where both its sides are her accommodation, else steel.
static func _kind_of(layout: ShipLayout, cells: CellMap, doorway: Doorway) -> Kind:
	if cells == null:
		return Kind.STEEL
	var middle := (doorway.from + doorway.to) * 0.5
	var across := (doorway.low + doorway.high) * 0.5
	for opening: ShipOpening in layout.structure.openings:
		if opening.kind != ShipOpening.Kind.WATERTIGHT_DOOR:
			continue
		var at := doorway.point(middle, across, opening.centre.y)
		if (
			opening.centre.distance_to(at) < PROBE
			and opening.centre.y > doorway.sill
			and opening.centre.y < doorway.head
		):
			return Kind.WATERTIGHT
	for side: float in [doorway.low - PROBE, doorway.high + PROBE]:
		var cell := cells.cell_at(doorway.point(middle, side, doorway.sill + PROBE_UP))
		if cell == CellMap.NONE:
			return Kind.STEEL
		if layout.structure.cells[cell].kind != FloodCell.Kind.ACCOMMODATION:
			return Kind.STEEL
	return Kind.WOOD


## Lays [param doorway]'s leaf on the first face and jamb that will carry it: a steel
## door opens onto the weather where it has any.
static func _find_leaf(space: ShipSpace, doorway: Doorway) -> void:
	var wood := doorway.kind == Kind.WOOD
	var width := doorway.width()
	var sides: Array[int] = [0, 1]
	var middle := (doorway.from + doorway.to) * 0.5
	var probe := doorway.point(middle, doorway.low - PROBE, doorway.sill + PROBE_UP)
	if not wood and not space.outdoors(probe):
		sides = [1, 0]
	for side in sides:
		var face := doorway.low if side == 0 else doorway.high
		var away := -1.0 if side == 0 else 1.0
		for at_from: bool in [true, false]:
			var jamb := doorway.from if at_from else doorway.to
			var way := -1.0 if at_from else 1.0
			if not _walled(space, doorway, jamb, way, width + LEAF_PAST):
				continue
			var far := jamb + way * (width + LEAF_REACH_PAST)
			var a := doorway.point(minf(jamb, far), face + away * LEAF_CLEAR, 0.0)
			var b := doorway.point(maxf(jamb, far), face + away * LEAF_OFF, 0.0)
			var lies := Rect2(Vector2(a.x, a.z), Vector2.ZERO).expand(Vector2(b.x, b.z))
			if not _clear(space, lies, doorway.sill):
				continue
			_leaves.append(lies)
			_leaf_sills.append(doorway.sill)
			doorway.face = side
			doorway.at_from = at_from
			return


## Whether [param doorway]'s wall runs on unbroken from [param jamb], [param way] along
## it, for [param length]: a wall of its line standing on its sill to a door's height.
static func _walled(
	space: ShipSpace, doorway: Doorway, jamb: float, way: float, length: float
) -> bool:
	var across := (doorway.low + doorway.high) * 0.5
	var steps := ceili(length / WALL_STEP)
	for step in steps + 1:
		var along := jamb + way * minf(step * WALL_STEP + NEAR, length)
		var at := doorway.point(along, across, 0.0)
		var spot := Vector2(at.x, at.z)
		var found := false
		for index: int in _walls.near(Rect2(spot, Vector2.ZERO)):
			var wall := space.layout.blockers[index]
			if (
				wall.bottom <= doorway.sill + NEAR
				and wall.top >= doorway.sill + LOWEST
				and wall.area.grow(NEAR).has_point(spot)
			):
				found = true
				break
		if not found:
			return false
	return true


## Whether a leaf may lie over [param lies], a rectangle of her plan, on a deck at
## [param sill]: the deck under it, nothing standing in it nor any stair, no leaf laid
## there already, and no glass of her structure's near it.
static func _clear(space: ShipSpace, lies: Rect2, sill: float) -> bool:
	if not space.clear(lies, sill, sill + LEAF_TOP):
		return false
	for index in _leaves.size():
		if absf(_leaf_sills[index] - sill) < LEAF_TOP and _leaves[index].intersects(lies):
			return false
	var structure := space.layout.structure
	if structure == null:
		return true
	var wide := lies.grow(GLASS_CLEAR)
	for opening: ShipOpening in structure.openings:
		if opening.kind not in [ShipOpening.Kind.WINDOW, ShipOpening.Kind.PORTHOLE]:
			continue
		var half := opening.size * 0.5
		if opening.centre.y + half.y <= sill or opening.centre.y - half.y >= sill + LEAF_TOP:
			continue
		var glass := Rect2(opening.centre.x - half.x, opening.centre.z - half.z, half.x * 2.0, 0.0)
		glass.size.y = half.z * 2.0
		if wide.intersects(glass, true):
			return false
	return true


## [param doorway]'s leaf, open where it was laid, its door [param door] high.
static func _leaf(mesh: ShipMesh, space: ShipSpace, doorway: Doorway, door: float) -> void:
	var place := leaf_place(doorway)
	var inside := not space.outdoors(place.origin + Vector3.UP * PROBE_UP)
	if doorway.kind == Kind.WOOD:
		_put(mesh, WOOD_LEAF, place)
		return
	var painted := {ShipPaints.white: ShipPaints.steel} if inside else {}
	_put(mesh, STEEL_LEAF, place, painted)
	var along := doorway.along() * (1.0 if doorway.at_from else -1.0)
	var outward := doorway.outward(doorway.face)
	for height: float in HINGES:
		var hinge := place.origin + Vector3.UP * height * door / HIGH
		_put(mesh, STEEL_HINGE, _stand(hinge, along, outward, Vector3.UP))


## Where [param doorway]'s leaf is set down, open, back against its wall: its hinge pin
## at the jamb it was laid at, scaled to the doorway, turned OPEN out of it.
static func leaf_place(doorway: Doorway) -> Transform3D:
	var face := doorway.low if doorway.face == 0 else doorway.high
	var jamb := doorway.from if doorway.at_from else doorway.to
	var along := doorway.along() * (1.0 if doorway.at_from else -1.0)
	var outward := doorway.outward(doorway.face)
	var corner := doorway.point(jamb, face, doorway.sill)
	var scale := Vector3(doorway.width() / WIDE, 1.0, doorway.door() / HIGH)
	var pin := corner + outward * WOOD_PIN_OUT
	if doorway.kind != Kind.WOOD:
		pin = corner - along * PIN_ASIDE * scale.x + outward * PIN_OUT
	var across := along * cos(OPEN) + outward * sin(OPEN)
	var facing := outward * cos(OPEN) - along * sin(OPEN)
	return _stand(pin, across, facing, Vector3.UP, scale)


## The model [param doorway]'s leaf is drawn as.
static func leaf_model(doorway: Doorway) -> String:
	return WOOD_LEAF if doorway.kind == Kind.WOOD else STEEL_LEAF


## Whether an open leaf lies at [param point] of [param space]'s ship, or within
## [param margin] of it along its wall: so nothing else is hung there (DeckLights).
static func leaf_over(space: ShipSpace, point: Vector3, margin: float) -> bool:
	_laid(space)
	var at := Vector2(point.x, point.z)
	for index in _leaves.size():
		var sill := _leaf_sills[index]
		if point.y >= sill and point.y <= sill + LEAF_TOP:
			if _leaves[index].grow(margin).has_point(at):
				return true
	return false


## Every doorway of [param space]'s layout, by its lintel (_lay).
static func doorways(space: ShipSpace) -> Dictionary:
	return _laid(space)


## A steel frame on one face — its jambs from [param from] and [param to] (on the face,
## at the sill) up [param door], rounded at its head's corners where there is room, and
## its sill — painted as [param painted] has it; a watertight door's square.
static func _steel(
	mesh: ShipMesh,
	from: Vector3,
	to: Vector3,
	along: Vector3,
	outward: Vector3,
	width: float,
	door: float,
	painted: Dictionary,
	kind: Kind
) -> void:
	var rounded := kind != Kind.WATERTIGHT and width > CORNER * 2.0 + 0.05
	rounded = rounded and door > CORNER + 0.3
	var run := door - CORNER if rounded else door
	var pieces := maxi(1, roundi(run / STEEL_RUN))
	var jamb := Vector3(1.0, 1.0, run / pieces / BAR)
	for piece in pieces:
		var rise := Vector3.UP * run * piece / pieces
		_put(mesh, STEEL_BAR, _stand(from + rise, along, outward, Vector3.UP, jamb), painted)
		_put(mesh, STEEL_BAR, _stand(to + rise, -along, outward, Vector3.UP, jamb), painted)
	var head := from + Vector3.UP * door
	var reach := CORNER if rounded else -BAND
	if rounded:
		_put(mesh, STEEL_CORNER, _stand(head, along, outward, Vector3.UP), painted)
		var other := to + Vector3.UP * door
		_put(mesh, STEEL_CORNER, _stand(other, -along, outward, Vector3.UP), painted)
	var span := width - reach * 2.0
	pieces = maxi(1, roundi(span / STEEL_RUN))
	var lintel := Vector3(1.0, 1.0, span / pieces / BAR)
	for piece in pieces:
		var at := head + along * (reach + span * piece / pieces)
		_put(mesh, STEEL_BAR, _stand(at, Vector3.DOWN, outward, along, lintel), painted)
	_put(mesh, STEEL_SILL, _stand(from, along, outward, Vector3.UP, Vector3(width, 1.0, 1.0)))


## A wooden door's casing on one face — up its jambs from [param from] and [param to],
## a block at each head corner, across its head — and its brass sill.
static func _wooden(
	mesh: ShipMesh,
	from: Vector3,
	to: Vector3,
	along: Vector3,
	outward: Vector3,
	width: float,
	door: float
) -> void:
	var tall := Vector3(1.0, 1.0, door)
	var head := Vector3.UP * door
	_put(mesh, WOOD_CASING, _stand(from, along, outward, Vector3.UP, tall))
	_put(mesh, WOOD_CASING, _stand(to, -along, outward, Vector3.UP, tall))
	_put(mesh, WOOD_BLOCK, _stand(from + head, along, outward, Vector3.UP))
	_put(mesh, WOOD_BLOCK, _stand(to + head, -along, outward, Vector3.UP))
	var spanned := Vector3(1.0, 1.0, width)
	_put(mesh, WOOD_CASING, _stand(from + head, Vector3.DOWN, outward, along, spanned))
	_put(mesh, WOOD_SILL, _stand(from, along, outward, Vector3.UP, Vector3(width, 1.0, 1.0)))


## Where a part goes, by the axes it was modelled along (tools/port_models.py): its
## across (+x) along [param across], its way out of its wall (+z) along [param outward]
## and its up (+y) along [param up], at [param at], drawn out by [param drawn] along
## each of them (across, out, up), as the Unity port's Fittings.Stand. The three need
## not be a turn: a part set down mirrored is drawn mirrored.
static func _stand(
	at: Vector3, across: Vector3, outward: Vector3, up: Vector3, drawn := Vector3.ONE
) -> Transform3D:
	return Transform3D(Basis(across * drawn.x, up * drawn.z, outward * drawn.y), at)


static func _put(mesh: ShipMesh, part: String, place: Transform3D, paints := {}) -> void:
	mesh.model(ShipModel.named(part), place, paints)
