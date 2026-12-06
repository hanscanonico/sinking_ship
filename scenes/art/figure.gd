class_name Figure
extends Node3D
## One seat drawn as a person (#878): a MakeHuman body from the Unity port
## (assets/characters/figures, tools/figures/export_figure.py), dressed as its FigureLook
## says, its every slot drawn in figure.gdshader, and posed each frame as the sailor's
## skeleton is (follow()).
##
## The sailor stays the puppet: its clips and the poses laid over them (BrawlerAnimation,
## BrawlerPose), the clinch and the carry all move its bones, and the figure takes each
## mapped bone's turn from its rest in the sailor's space (BONES) onto its own rest, the two
## rests being the same T-pose. Its hips and root move as the sailor's do, in proportion.
## Only rotations are taken elsewhere, so the figure keeps its own lengths and build.

const SHADER := preload("res://scenes/art/figure.gdshader")
const CARDS := preload("res://scenes/art/figure_cards.gdshader")
const HANDS := preload("res://assets/characters/figures/textures/hands_glow.png")
const MAPS := "res://assets/characters/figures/textures/%s_%s.%s"
const SKELETON := ^"Rig/Skeleton3D"
## Each set of slots ("Jacket" of "Jacket.Coat"): its maps' name ("" for a slot drawn in its
## tint alone, "*" for the seat's skin), how rough it is (the port's HDRP smoothness, a mask's
## where it had one) and how many times its map repeats to the UV (the port's tiling of the
## tweed, laid in metres).
const SETS := {
	"Skin": ["*", 0.64, 1.0],
	"Eyes": ["eyes", 0.15, 1.0],
	"Brows": ["brows", 0.8, 1.0],
	"Hair": ["hair", 0.68, 1.0],
	"HairUp": ["hair_up", 0.68, 1.0],
	"HairCrop": ["hair_crop", 0.68, 1.0],
	"HairSlick": ["hair_slick", 0.55, 1.0],
	"Moustache": ["hair", 0.68, 1.0],
	"Hand": ["hand", 0.85, 1.0],
	"Jacket": ["jacket", 0.85, 1.0],
	"Suit": ["suit", 0.78, 1.0],
	"Blouse": ["blouse", 0.8, 1.0],
	"Boots": ["boots", 0.55, 1.0],
	"Shoes": ["shoes", 0.5, 1.0],
	"Cap": ["tweed", 0.85, 6.25],
	"Braces": ["tweed", 0.85, 20.0],
	"Waistcoat": ["tweed", 0.85, 12.5],
	"Bowler": ["tweed", 0.85, 25.0],
	"Hat": ["tweed", 0.85, 25.0],
	"Skirt": ["tweed", 0.85, 4.545],
	"Hatband": ["", 0.45, 1.0],
	"Collar": ["", 0.55, 1.0],
	"Tie": ["", 0.4, 1.0],
	"Buttons": ["", 0.5, 1.0],
	"Ribbon": ["", 0.5, 1.0],
	"Stockings": ["", 0.7, 1.0],
}
## The sets drawn as cards, cut out by their map's alpha.
const CARD_SETS: Array[String] = ["Brows", "Hair", "HairUp", "HairCrop", "HairSlick", "Moustache"]
## Which of the sailor's bones each of the figure's turns as (assets/characters/sailor).
const BONES := {
	&"Root": &"root",
	&"pelvis": &"pelvis",
	&"spine_01": &"spine_01",
	&"spine_02": &"spine_02",
	&"spine_03": &"chest",
	&"neck_01": &"neck",
	&"head": &"head",
}
const SIDED := {
	&"clavicle": &"clavicle",
	&"upperarm": &"upperarm",
	&"lowerarm": &"lowerarm",
	&"hand": &"hand",
	&"thigh": &"thigh",
	&"calf": &"calf",
	&"foot": &"foot",
	&"ball": &"toe",
	&"index_01": &"fingers",
	&"middle_01": &"fingers",
	&"ring_01": &"fingers",
	&"pinky_01": &"fingers",
	&"thumb_01": &"thumb",
}
## The sailor's fingers bend at two joints and the figure's at three: the sailor's last bend
## is shared between the figure's last two, the middle one taking CURL of it, so a fist
## curls as far in all and no further.
const CURLED := {
	&"index_02": [&"fingers", &"fingertips", CURL],
	&"middle_02": [&"fingers", &"fingertips", CURL],
	&"ring_02": [&"fingers", &"fingertips", CURL],
	&"pinky_02": [&"fingers", &"fingertips", CURL],
	&"thumb_02": [&"thumb", &"thumbtip", CURL],
	&"index_03": [&"fingers", &"fingertips", 1.0],
	&"middle_03": [&"fingers", &"fingertips", 1.0],
	&"ring_03": [&"fingers", &"fingertips", 1.0],
	&"pinky_03": [&"fingers", &"fingertips", 1.0],
	&"thumb_03": [&"thumb", &"thumbtip", 1.0],
}
const CURL := 0.6
## The bones that move as well as turn: the root and the hips.
const MOVED: Array[StringName] = [&"Root", &"pelvis"]
## What a body wears on its feet, and its feet: the lowest of them it wears stands on
## the floor.
const SOLES: Array[String] = ["Body", "Boots", "Shoes"]
## The sailor's crown at rest, in its model's units (Brawler.MODEL).
const SAILOR_CROWN := 1.83

## Each body's file read once: its crown and the top of each hat, at rest.
static var _crowns: Dictionary = {}

var look: FigureLook
var _skeleton: Skeleton3D
var _materials: Array[ShaderMaterial] = []
## Per figure bone, in an order with every parent before its children.
var _order: PackedInt32Array
var _parent: PackedInt32Array
## Per figure bone: the sailor's bone it turns as (-1 for none), and its curl's two.
var _source: PackedInt32Array
var _curl_from: PackedInt32Array
var _curl_to: PackedInt32Array
var _curl: PackedFloat32Array
## Per figure bone: its rest, global and local, and per sailor bone its global rest.
var _rest: Array[Transform3D] = []
var _local: Array[Transform3D] = []
var _puppet_rest: Array[Transform3D] = []
## A length in the sailor's skeleton over the same in the figure's.
var _ratio := 1.0
var _arms_only := false
## A woman's skirt, hung after each pose; null for none.
var _skirt: FigureSkirt


## Dresses [param seat]'s figure, at its height, sized against the sailor it follows.
func setup(seat: int) -> void:
	look = FigureLook.new(seat)
	var model: Node3D = (load(look.file()) as PackedScene).instantiate()
	model.name = "Model"
	add_child(model)
	_skeleton = model.get_node(SKELETON)
	# Its soles on the floor: the lowest of what it wears on its feet (SOLES) — a
	# MakeHuman boot's heel reaches a little under its origin, a shoe's less.
	var sole := 0.0
	for child: Node in _skeleton.get_children():
		var mesh := child as MeshInstance3D
		if mesh == null:
			continue
		if not look.wears(String(mesh.name)):
			mesh.free()
			continue
		if String(mesh.name) in SOLES:
			sole = minf(sole, mesh.get_aabb().position.y)
		_dress(mesh)
	var crowns := _crowns_of(look)
	scale = Vector3.ONE * (SAILOR_CROWN / crowns["crown"] * look.height)
	_ratio = 1.0 / scale.x
	position.y = -sole * scale.y


## How tall [param seat]'s figure stands, hat and all, as a share of the sim's body.
static func headgear(seat: int) -> float:
	var seen := FigureLook.new(seat)
	var crowns := _crowns_of(seen)
	var top: float = crowns["crown"]
	for hat: String in ["Cap", "Bowler", "Hat"]:
		if seen.wears(hat):
			top = maxf(top, crowns.get(hat, top))
	return seen.height * top / crowns["crown"]


## Poses the figure as [param puppet], the sailor's skeleton, stands now, a skirt hung
## down the world or, [param afloat], down the legs.
func follow(puppet: Skeleton3D, afloat := false) -> void:
	if _puppet_rest.is_empty():
		_bind(puppet)
	var count := _order.size()
	var turned: Array[Quaternion] = []
	turned.resize(count)
	var global: Array[Transform3D] = []
	global.resize(count)
	for bone: int in _order:
		var parent := _parent[bone]
		var above := Transform3D.IDENTITY if parent < 0 else global[parent]
		var source := _source[bone]
		var at := _rest[bone]
		if source >= 0:
			var turn := _turn(puppet, source)
			at.basis = Basis(turn * _rest[bone].basis.get_rotation_quaternion())
		elif _curl_to[bone] >= 0:
			var base := _turn(puppet, _curl_from[bone])
			var tip := _turn(puppet, _curl_to[bone])
			var on := Quaternion.IDENTITY.slerp(tip * base.inverse(), _curl[bone]) * base
			at.basis = Basis(on * _rest[bone].basis.get_rotation_quaternion())
		else:
			at = above * _local[bone]
		if source >= 0 and StringName(_skeleton.get_bone_name(bone)) in MOVED:
			var moved := puppet.get_bone_global_pose(source).origin - _puppet_rest[source].origin
			at.origin = _rest[bone].origin + moved * _ratio
		else:
			at.origin = (above * _local[bone]).origin
		global[bone] = at
		var local := above.affine_inverse() * at
		_skeleton.set_bone_pose_rotation(bone, local.basis.get_rotation_quaternion())
		_skeleton.set_bone_pose_position(bone, local.origin)
	if _arms_only:
		_pin_wrists(puppet)
	if _skirt != null:
		var down := (_skeleton.global_basis.inverse() * Vector3.DOWN).normalized()
		_skirt.hang(global, down, afloat)
		for bone: int in _skirt.bones():
			var local := global[_parent[bone]].affine_inverse() * global[bone]
			_skeleton.set_bone_pose_rotation(bone, local.basis.get_rotation_quaternion())


## Sets [param name] on every surface the figure is drawn with.
func paint(name: StringName, value: Variant) -> void:
	for material: ShaderMaterial in _materials:
		material.set_shader_parameter(name, value)


## Draws only its arms (FirstPersonArms): its body, its outfit and its cuffs, cut to what
## the arms move; nothing else, no shadow and no outline. Its wrists are held where the sailor's are
## (_pin_wrists), so its hands stand where the first person's poses were made to show them.
func show_arms_only() -> void:
	_arms_only = true
	for child: Node in _skeleton.get_children():
		var mesh := child as MeshInstance3D
		if mesh == null:
			continue
		if not look.on_arms(String(mesh.name)):
			mesh.free()
			continue
		mesh.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		# The outline (Brawler's heat edge) would ring the whole body the cut hides.
		mesh.material_overlay = null
	paint(&"arms_only", true)


## The meshes it is drawn with.
func meshes() -> Array[MeshInstance3D]:
	var out: Array[MeshInstance3D] = []
	for child: Node in _skeleton.get_children():
		if child is MeshInstance3D and not child.is_queued_for_deletion():
			out.append(child)
	return out


## The figure's skeleton.
func skeleton() -> Skeleton3D:
	return _skeleton


## Where the figure's [param bone] is drawn, in the world.
func bone_position(bone: StringName) -> Vector3:
	var pose := _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))
	return _skeleton.global_transform * pose.origin


## Moves the figure so the middle of its wrists is the middle of [param puppet]'s: a
## person's arms are shorter than the sailor's and its hands smaller, and the eye sees
## its own arms alone.
func _pin_wrists(puppet: Skeleton3D) -> void:
	var into := (get_parent() as Node3D).global_transform.affine_inverse()
	var wanted := Vector3.ZERO
	var held := Vector3.ZERO
	for hand: String in ["hand_l", "hand_r"]:
		wanted += puppet.get_bone_global_pose(puppet.find_bone(hand)).origin
		held += _skeleton.get_bone_global_pose(_skeleton.find_bone(hand)).origin
	wanted = into * (puppet.global_transform * (wanted * 0.5))
	var at := into * (_skeleton.global_transform * (held * 0.5))
	position += wanted - at


## How the sailor's bone [param source] is turned from its rest, in the skeleton's space.
func _turn(puppet: Skeleton3D, source: int) -> Quaternion:
	var now := puppet.get_bone_global_pose(source).basis.get_rotation_quaternion()
	return now * _puppet_rest[source].basis.get_rotation_quaternion().inverse()


func _bind(puppet: Skeleton3D) -> void:
	var count := _skeleton.get_bone_count()
	_parent.resize(count)
	_source.resize(count)
	_curl_from.resize(count)
	_curl_to.resize(count)
	_curl.resize(count)
	_rest.resize(count)
	_local.resize(count)
	for bone in count:
		_parent[bone] = _skeleton.get_bone_parent(bone)
		_rest[bone] = _skeleton.get_bone_global_rest(bone)
		_local[bone] = _skeleton.get_bone_rest(bone)
		var name := StringName(_skeleton.get_bone_name(bone))
		_source[bone] = puppet.find_bone(_sailor_bone(name))
		_curl_from[bone] = -1
		_curl_to[bone] = -1
		var side := name.right(2)
		var curled: Array = CURLED.get(StringName(name.left(-2)), [])
		if not curled.is_empty() and side in ["_l", "_r"]:
			_curl_from[bone] = puppet.find_bone(String(curled[0]) + side)
			_curl_to[bone] = puppet.find_bone(String(curled[1]) + side)
			_curl[bone] = curled[2]
	for bone in puppet.get_bone_count():
		_puppet_rest.append(puppet.get_bone_global_rest(bone))
	_skirt = FigureSkirt.of(_skeleton)
	_order = PackedInt32Array()
	var open: Array[int] = []
	for bone in count:
		if _parent[bone] < 0:
			open.append(bone)
	while not open.is_empty():
		var bone: int = open.pop_front()
		_order.append(bone)
		for child: int in _skeleton.get_bone_children(bone):
			open.append(child)


## The sailor's bone the figure's [param name] turns as, or "" for none.
static func _sailor_bone(name: StringName) -> String:
	if BONES.has(name):
		return String(BONES[name])
	var side := String(name).right(2)
	if side in ["_l", "_r"]:
		var stem := StringName(String(name).left(-2))
		if SIDED.has(stem):
			return String(SIDED[stem]) + side
	return ""


func _dress(mesh: MeshInstance3D) -> void:
	for surface in mesh.mesh.get_surface_count():
		var slot := mesh.mesh.surface_get_material(surface).resource_name
		var kit := slot.get_slice(".", 0)
		var made: Array = SETS.get(kit, ["", 0.8, 1.0])
		var material := ShaderMaterial.new()
		material.shader = CARDS if kit in CARD_SETS else SHADER
		var maps: String = made[0]
		if maps == "*":
			maps = look.skin
			material.set_shader_parameter(&"hands", HANDS)
		if maps != "":
			var base := MAPS % [maps, "base", "png" if kit in CARD_SETS else "jpg"]
			material.set_shader_parameter(&"albedo_map", load(base))
			var normal := MAPS % [maps, "normal", "jpg"]
			if ResourceLoader.exists(normal):
				material.set_shader_parameter(&"normal_map", load(normal))
				material.set_shader_parameter(&"has_normal", true)
		material.set_shader_parameter(&"tint", look.tint(slot))
		material.set_shader_parameter(&"roughness", made[1])
		material.set_shader_parameter(&"uv_scale", made[2])
		material.set_shader_parameter(&"flash_colour", ArtPalette.HAND_FLASH)
		material.set_shader_parameter(&"heat_colour", ArtPalette.CHARGE)
		material.set_shader_parameter(&"heat_core", ArtPalette.CHARGE_CORE)
		mesh.set_surface_override_material(surface, material)
		_materials.append(material)
	if mesh.mesh.get_blend_shape_count() > 0:
		for group: Array in FigureLook.FACES:
			for shape: String in group:
				var index := mesh.find_blend_shape_by_name(shape)
				if index >= 0:
					mesh.set_blend_shape_value(index, look.face(shape))


## [param seen]'s body's crown and the top of each of its hats, at rest, read once.
static func _crowns_of(seen: FigureLook) -> Dictionary:
	var file := seen.file()
	if not _crowns.has(file):
		var model: Node = (load(file) as PackedScene).instantiate()
		var skeleton: Skeleton3D = model.get_node(SKELETON)
		var tops := {}
		for child: Node in skeleton.get_children():
			if child is MeshInstance3D:
				tops[String(child.name)] = (child as MeshInstance3D).get_aabb().end.y
		tops["crown"] = tops["Body"]
		_crowns[file] = tops
		model.free()
	return _crowns[file]
