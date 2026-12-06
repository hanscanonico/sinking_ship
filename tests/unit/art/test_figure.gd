extends GutTest
## Every seat is drawn as a person (Figure, #878): who it is comes from the seat alone
## (FigureLook), its body wears only its own clothes, each drawn in the figure shader under
## its tint, and it stands as tall as its share of the sailor it follows, in the pose the
## sailor's skeleton is in — a woman's skirt hung round her legs.

const SEATS := 16
const LIMBS: Array[StringName] = [&"upperarm_l", &"lowerarm_l", &"thigh_r", &"calf_r", &"spine_03"]
const LIMB_ENDS: Array[StringName] = [&"lowerarm_l", &"hand_l", &"calf_r", &"foot_r", &"neck_01"]
const SAILOR_LIMBS: Array[StringName] = [
	&"upperarm_l", &"lowerarm_l", &"thigh_r", &"calf_r", &"chest"
]

var _ship: Node3D
var _rules: BrawlRules


func before_each() -> void:
	_ship = Node3D.new()
	add_child_autofree(_ship)
	_rules = SimFixtures.rules()


func test_a_seat_is_always_the_same_person() -> void:
	for seat in SEATS:
		var one := FigureLook.new(seat)
		var again := FigureLook.new(seat)
		assert_eq(one.body, again.body, "seat %d's body" % seat)
		assert_eq(one.tint("Jacket.Coat"), again.tint("Jacket.Coat"), "seat %d's coat" % seat)
		assert_true(ResourceLoader.exists(one.file()), "seat %d's body is in the game" % seat)


func test_eight_seats_in_a_row_are_men_and_women_of_several_builds() -> void:
	var bodies := {}
	var women := 0
	for seat in 8:
		var look := FigureLook.new(seat)
		bodies[look.body] = true
		women += 1 if look.is_woman else 0
	assert_between(women, 2, 3, "two or three women")
	assert_gte(bodies.size(), 5, "of five builds or more")


func test_a_woman_wears_a_skirt_and_a_man_his_outfit() -> void:
	for seat in SEATS:
		var look := FigureLook.new(seat)
		assert_true(look.wears("Body"), "seat %d has a body" % seat)
		assert_true(look.wears(look.dressed()), "seat %d is dressed" % seat)
		assert_eq(look.wears("Skirt"), look.is_woman, "seat %d's skirt" % seat)
		assert_false(
			look.is_woman and look.wears("Moustache"), "seat %d: no woman's moustache" % seat
		)
		assert_false(look.wears("Cap") and look.wears("Bowler"), "seat %d wears one hat" % seat)
		if look.outfit == "Suit":
			assert_true(
				look.wears("Shoes") and not look.wears("Boots"), "seat %d: a suit's shoes" % seat
			)


func test_a_coat_is_the_seats_colour_over_the_weaves_grey() -> void:
	var grey := Color(FigureLook.GREY, FigureLook.GREY, FigureLook.GREY).linear_to_srgb()
	assert_almost_eq(FigureLook.over(grey).r, 1.0, 0.001, "the grey itself needs no tint")
	var look := FigureLook.new(0)
	var coat := look.tint("Jacket.Coat").srgb_to_linear()
	var wanted := look.upper.srgb_to_linear()
	assert_almost_eq(coat.r * FigureLook.GREY, wanted.r, 0.001, "the coat comes out its colour")
	assert_ne(FigureLook.new(0).upper, FigureLook.new(1).upper, "two seats, two colours")


func test_a_figure_wears_only_its_own_clothes_in_the_figure_shader() -> void:
	for seat in 8:
		var body := _body(seat)
		var figure := body.figure()
		assert_gt(figure.meshes().size(), 2, "seat %d is drawn" % seat)
		for mesh: MeshInstance3D in figure.meshes():
			assert_true(
				figure.look.wears(String(mesh.name)), "seat %d wears %s" % [seat, mesh.name]
			)
			for surface in mesh.mesh.get_surface_count():
				var material := mesh.get_surface_override_material(surface) as ShaderMaterial
				assert_not_null(material, "seat %d's %s has its material" % [seat, mesh.name])
				assert_true(
					material.shader in [Figure.SHADER, Figure.CARDS],
					"seat %d's %s is in the figure shader" % [seat, mesh.name]
				)


func test_a_figure_stands_its_share_of_the_sailors_height() -> void:
	for seat in 8:
		var body := _body(seat)
		var figure := body.figure()
		var crown: float = Figure._crowns_of(figure.look)["crown"]
		var standing := crown * figure.scale.y * body.model_root().scale.y
		assert_almost_eq(
			standing, _rules.body_height * figure.look.height, 0.002, "seat %d's height" % seat
		)
		assert_gte(
			Brawler.headgear(seat, _rules), standing - 0.002, "seat %d's hat is over it" % seat
		)


func test_a_figures_soles_stand_on_the_deck() -> void:
	for seat in 8:
		var body := _body(seat)
		var root := body.model_root()
		var lowest := INF
		for drawn: MeshInstance3D in body.figure().meshes():
			var into := root.global_transform.affine_inverse() * drawn.global_transform
			lowest = minf(lowest, (into * drawn.get_aabb()).position.y)
		assert_almost_eq(lowest * root.scale.y, 0.0, 0.005, "seat %d's soles" % seat)


func test_a_figure_turns_its_limbs_as_the_sailor_does() -> void:
	for seat in [0, 1]:
		var body := _body(seat)
		for action: PlayerState.Action in [PlayerState.Action.WINDUP, PlayerState.Action.ACTIVE]:
			await _pose(body, action)
			var figure := body.figure()
			for limb in LIMBS.size():
				var drawn := (
					figure.bone_position(LIMB_ENDS[limb]) - figure.bone_position(LIMBS[limb])
				)
				var sailor := _sailor_way(body, SAILOR_LIMBS[limb])
				assert_lt(
					rad_to_deg(drawn.angle_to(sailor)),
					25.0,
					"seat %d, %s: %s points as the sailor's" % [seat, action, LIMBS[limb]]
				)


func test_a_figures_hands_are_near_the_sailors() -> void:
	var body := _body(0)
	await _pose(body, PlayerState.Action.ACTIVE)
	for hand: StringName in [&"hand_l", &"hand_r"]:
		var apart := body.figure().bone_position(hand).distance_to(body.bone_position(hand))
		assert_lt(apart, 0.15, "%s lands within a hand of the sailor's" % hand)


func test_a_seats_own_arms_are_its_arms_alone_at_the_sailors_wrists() -> void:
	var body := _body(0)
	body.show_as_own_arms(BrawlerAnimation.CLIPS, BrawlerAnimation.POSES, [], 0.05)
	await _pose(body, PlayerState.Action.ACTIVE)
	var figure := body.figure()
	for mesh: MeshInstance3D in figure.meshes():
		assert_true(figure.look.on_arms(String(mesh.name)), "%s is on the arms" % mesh.name)
		assert_null(mesh.material_overlay, "%s has no outline" % mesh.name)
	var middle := (body.bone_position(&"hand_l") + body.bone_position(&"hand_r")) * 0.5
	var held := (figure.bone_position(&"hand_l") + figure.bone_position(&"hand_r")) * 0.5
	assert_almost_eq(held.distance_to(middle), 0.0, 0.01, "the wrists are the sailor's")


func test_a_womans_skirt_hangs_past_her_legs_in_a_stride() -> void:
	var seat := 1
	assert_true(FigureLook.new(seat).is_woman)
	var body := _body(seat)
	await _pose(body, PlayerState.Action.ACTIVE)
	var skeleton := body.figure().skeleton()
	var skirt := FigureSkirt.of(skeleton)
	assert_not_null(skirt, "she has a skirt")
	var figure := body.figure()
	var hips := (figure.bone_position(&"thigh_l") + figure.bone_position(&"thigh_r")) * 0.5
	var widest := 0.0
	for bone: int in skirt.bones():
		var hem := skeleton.find_bone(skeleton.get_bone_name(bone) + FigureSkirt.HEM)
		var at := skeleton.global_transform * skeleton.get_bone_global_pose(hem).origin
		assert_lt(at.y, hips.y - 0.3, "%s hangs down" % skeleton.get_bone_name(bone))
		widest = maxf(widest, Vector2(at.x - hips.x, at.z - hips.z).length())
	for foot: StringName in [&"calf_l", &"calf_r"]:
		var knee := body.figure().bone_position(foot)
		var out := Vector2(knee.x - hips.x, knee.z - hips.z).length()
		assert_gte(widest + 0.01, out, "the hem stands out past the %s" % foot)


func _body(seat: int) -> Brawler:
	var body := Brawler.new()
	_ship.add_child(body)
	body.setup(seat, _rules, false)
	return body


## Poses [param body] in [param action] until the pose has settled.
func _pose(body: Brawler, action: PlayerState.Action) -> void:
	var entry: Dictionary = SimFixtures.sim(1).snapshot()["seats"][0]
	entry["action"] = action
	for _frame in 20:
		body.show_state(entry, entry, 1.0)
		await get_tree().process_frame
	body.show_state(entry, entry, 1.0)


## The way the sailor's [param bone] points, in the world.
func _sailor_way(body: Brawler, bone: StringName) -> Vector3:
	var skeleton: Skeleton3D = body.model_root().get_node("Rig/Skeleton3D")
	var pose := skeleton.get_bone_global_pose(skeleton.find_bone(bone))
	return skeleton.global_transform.basis * pose.basis.y
