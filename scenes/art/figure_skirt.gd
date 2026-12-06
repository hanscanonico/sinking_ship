class_name FigureSkirt
extends RefCounted
## A woman's skirt hung from her hips as cloth hangs, not swung with them as one piece:
## the Unity port's SkirtHang (#229 there), for a Figure (#878). Under her hips it is
## carried by bones of its own round her (skirt_00 to skirt_07, each with a bone at its
## hem, _hem), which the sailor she follows has none of: after each pose every one is
## swung, about the middle of her hips, so its hem lies down from them — down the world on
## her feet, down her legs in the sea —, as far down as it hangs at rest, round where her
## two legs cross that height, and out past the leg further that way. So she can lean and
## the skirt still hangs, a stride draws it after both legs, and a leg thrown back stays
## under its hem. Every length is in the figure's own metres.

const PREFIX := "skirt_"
const HEM := "_hem"
## How far past a leg its hem stands: the leg's half-width and the cloth's ease.
const CLEAR := 0.07
## How far the middle of its hem goes from under her hips after her legs.
const MOVE := 0.35
## How much further out than at rest a leg can push its hem: a narrow skirt is no bell.
const SPREAD := 0.25
## How much wider its hem stands in the sea than on her feet.
const WIDER := 1.3
const LEGS: Array[StringName] = [&"thigh_l", &"calf_l", &"foot_l", &"thigh_r", &"calf_r", &"foot_r"]

var _bones: PackedInt32Array
var _hems: PackedInt32Array
var _legs: PackedInt32Array


## The skirt of [param skeleton], or null for a figure that wears none.
static func of(skeleton: Skeleton3D) -> FigureSkirt:
	var skirt := FigureSkirt.new()
	var at := 0
	while true:
		var bone := skeleton.find_bone("%s%02d" % [PREFIX, at])
		if bone < 0:
			break
		var hem := skeleton.find_bone("%s%02d%s" % [PREFIX, at, HEM])
		if hem < 0:
			return null
		skirt._bones.append(bone)
		skirt._hems.append(hem)
		at += 1
	for leg: StringName in LEGS:
		var bone := skeleton.find_bone(leg)
		if bone < 0:
			return null
		skirt._legs.append(bone)
	return skirt if skirt._bones.size() >= 3 else null


## Hangs it in [param global], every bone's pose in the skeleton's space as Figure.follow
## has just set it — the skirt's and its hems' at rest under her hips — with [param down]
## the world's down in that space, or down her legs when [param afloat]; leaves each skirt
## bone's new pose in [param global] (its hem's is left as it was).
func hang(global: Array[Transform3D], down: Vector3, afloat: bool) -> void:
	if afloat:
		var hips := (global[_legs[0]].origin + global[_legs[3]].origin) * 0.5
		var feet := (global[_legs[2]].origin + global[_legs[5]].origin) * 0.5 - hips
		if feet.length_squared() > 1e-6:
			down = feet.normalized()
	var origin := global[_bones[0]].origin
	var from: Array[Vector3] = []
	var axis := Vector3.ZERO
	for at in _bones.size():
		from.append(global[_hems[at]].origin - origin)
		axis += from[at]
	axis = axis.normalized() if axis.length_squared() > 1e-8 else down
	var level := Quaternion(axis, down)
	var length := 0.0
	for at in _bones.size():
		length += from[at].dot(axis)
	length = maxf(length / _bones.size(), 0.3)
	var left := _at_hem(global, 0, origin, down, length)
	var right := _at_hem(global, 3, origin, down, length)
	var middle := ((left + right) * 0.5).limit_length(MOVE)
	for at in _bones.size():
		var around := level * (from[at] - axis * from[at].dot(axis))
		var outward := around.normalized()
		var radius := around.length() * (WIDER if afloat else 1.0)
		var reach := radius
		for leg: Vector3 in [left, right]:
			var past := (leg - middle).dot(outward) + CLEAR
			reach = maxf(reach, minf(past, radius + SPREAD))
		var flat := down * length + middle + outward * reach
		var bone := _bones[at]
		global[bone].basis = (
			Basis(Quaternion(from[at].normalized(), flat.normalized())) * global[bone].basis
		)


## Where the leg whose thigh is [param first] of LEGS crosses the hem's height down from
## the hips, else its point furthest down, as an offset across from them.
func _at_hem(
	global: Array[Transform3D], first: int, origin: Vector3, down: Vector3, length: float
) -> Vector3:
	var found := Vector3.INF
	var lowest := global[_legs[first]].origin
	var deepest := -INF
	for joint in range(first, first + 3):
		var point := global[_legs[joint]].origin
		var along := (point - origin).dot(down)
		if along > deepest:
			deepest = along
			lowest = point
		if joint == first:
			continue
		var before := global[_legs[joint - 1]].origin
		var was := (before - origin).dot(down)
		if (was - length) * (along - length) <= 0.0 and absf(along - was) > 1e-6:
			found = before.lerp(point, (length - was) / (along - was))
	var offset := (lowest if found == Vector3.INF else found) - origin
	return offset - down * offset.dot(down)


## The skirt's bones, each turned in hang().
func bones() -> PackedInt32Array:
	return _bones
