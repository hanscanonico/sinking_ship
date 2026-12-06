extends GutTest
## The sailor (assets/characters/sailor): the puppet every brawler's person (Figure,
## #878) follows. Its rig, its clips and the soles-to-crown frame the game measures a
## body by are what it is for; nothing of it is drawn.

const SEATS := 8
## How far off the soles and the crown the bare body may stand, in model units.
const NEAR := 0.01


func _model() -> Node3D:
	var model: Node3D = Brawler.MODEL.instantiate()
	add_child_autofree(model)
	return model


func test_the_puppet_stands_from_the_soles_to_the_crown() -> void:
	var skeleton: Skeleton3D = _model().get_node("Rig/Skeleton3D")
	var body: MeshInstance3D = skeleton.get_node(^"Sailor")
	var box := body.get_aabb()
	assert_almost_eq(box.position.y, 0.0, NEAR, "the soles on the deck")
	assert_almost_eq(box.end.y, Figure.SAILOR_CROWN, NEAR, "the crown")


func test_a_seat_draws_nothing_of_the_sailor() -> void:
	for seat in SEATS:
		var brawler := Brawler.new()
		add_child_autofree(brawler)
		brawler.setup(seat, SimFixtures.rules(), false)
		var sailor: Node = brawler.model_root().get_node("Rig/Skeleton3D")
		# Under its skeleton hang only a charge's sparks and the bonuses' bands: unskinned.
		var skinned := 0
		for drawn: MeshInstance3D in sailor.find_children("*", "MeshInstance3D", true, false):
			skinned += 1 if drawn.skin != null else 0
		assert_eq(skinned, 0, "seat %d draws only its person" % seat)
		assert_null(sailor.find_child("Sailor", true, false), "seat %d drops the puppet" % seat)
		assert_false(brawler.figure().meshes().is_empty(), "seat %d's person" % seat)


func test_every_clip_a_move_plays_is_the_puppets_own() -> void:
	var player: AnimationPlayer = _model().get_node("AnimationPlayer")
	for move: BrawlerAnimation.Move in BrawlerAnimation.CLIPS:
		var clip: StringName = BrawlerAnimation.CLIPS[move]
		assert_true(player.has_animation(clip), "the puppet plays %s" % clip)


func test_every_bone_a_pose_names_is_the_rigs_own() -> void:
	var skeleton: Skeleton3D = _model().get_node("Rig/Skeleton3D")
	var named: Array[StringName] = BrawlerPose.BONES.duplicate()
	named.append_array([&"head", BrawlerCharge.CHEST, FirstPersonArms.CHEST_BONE])
	named.append_array(BrawlerCharge.SHOULDERS)
	for bone: StringName in named:
		assert_ne(skeleton.find_bone(bone), -1, "the rig has %s" % bone)
	for bone in skeleton.get_bone_count():
		assert_false(skeleton.get_bone_name(bone).begins_with("DEF-"), "no borrowed bone names")
