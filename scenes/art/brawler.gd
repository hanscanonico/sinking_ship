class_name Brawler
extends Node3D
## One seat, drawn: a person of 1912 (Figure, #878), its coat, shirt or blouse in its
## seat's colour, over a soft disc at its feet. MatchView places and turns it; it poses
## itself from the seat's two snapshot entries and reads nothing else (D5). The sailor
## (MODEL) is the puppet the figure follows: its clips and poses move the bones, and it
## is not drawn.

const MODEL := preload("res://assets/characters/sailor/sailor.glb")
const OUTLINE := preload("res://scenes/art/outline.gdshader")
## The sailor is authored facing +z; a seat faces +x.
const MODEL_TURN := PI * 0.5
## How much of their depth past the eye's near plane a seat's own arms are drawn at
## (figure.gdshaderinc): squashed this close, no wall the eye stands back from can come
## between it and the fists, though they still hide each other as they should.
const OWN_DEPTH := 0.05
## The disc sits just off the feet so it never fights the deck.
const FEET_LIFT := 0.03
const DISC_ALPHA := 0.4
const DISC_SHOVING_ALPHA := 0.55
## The hands' glow: held through a wind-up, building through a charge, full as
## the shove lands and fading over FLASH_FADE after.
const WINDUP_GLOW := 0.8
const CHARGE_GLOW := 0.2
const CHARGE_PULSE := 14.0
const FLASH_FADE := 0.15
## A seat's own hands glow this much of that, under its eye: enough to feel the
## shove land, not so much that the hands wash out to a blank shape.
const OWN_GLOW := 0.5
## A shove coming, as its heat (figure.gdshaderinc): a wind-up's — enough to read
## across a deck — rising through a charge to 1 when it is full, and cooling over
## FLASH_FADE once the shove has landed. Its outline turns from ink to the heat's
## colour by a wind-up's heat — a saturated ember that holds against a sunlit deck as
## a paler one would not — widens with the distance by HEAT_REACH a metre at full
## heat, in model units, so the edge stays a line on the screen out to the far side of
## the deck, and throbs as the charge comes full, from BEAT_FROM.
const WINDUP_HEAT := 0.4
const HEAT_REACH := 0.006
const BEAT_FROM := 0.7
## The disc at the feet warms this much toward the heat's colour at full heat.
const DISC_HEAT := 0.85
## Two bodies nearer than CLINCH_RANGE may reach into each other. A hand —
## CLINCH_HAND long past the wrist — reaching toward the other between CLINCH_LOW and
## CLINCH_HIGH over the feet, and within CLINCH_WIDE of the line between them, stops
## at the other's front: its chest, CLINCH_CHEST from its middle, or the fists it
## holds up ahead of it, as far as halfway between them. In metres. The hand meets
## the other only where its chest stands: the band is over the other's feet as well,
## so a body up or down a stair is reached past. However near the other, the arm
## reaches CLINCH_FOLD out from the shoulder at the least, never folded back onto it.
const CLINCH_RANGE := 1.4
## The moves whose arms reach out from the body: a shove, as it eases back, and a brace.
const REACHING: Array[BrawlerAnimation.Move] = [
	BrawlerAnimation.Move.SHOVE, BrawlerAnimation.Move.RECOVER, BrawlerAnimation.Move.BRACE
]
const CLINCH_CHEST := 0.17
const CLINCH_HAND := 0.1
const CLINCH_LOW := 0.75
const CLINCH_HIGH := 1.8
const CLINCH_WIDE := 0.4
const CLINCH_FOLD := 0.18
## A seat with a bonus wears its kind's mark (#307), in greybox until each kind's own is
## made: a band round its chest in the kind's colour, lit from within as the bonus was
## (BonusGreybox.lit_from_within), so it reads from every side, from above and in a dark
## room. In the sailor's units, riding MARK_BONE: the band's middle at rest, its outer
## half-widths across and front to back, its inner edge as a share of them — clear of the
## thickest coat — and how deep it is. A seat with bonuses of more than one kind wears a
## band for each, the first kind's at MARK_AT and each next MARK_STEP under the last, at
## most MARK_BANDS of them.
const MARK_BONE := &"spine_02"
const MARK_AT := Vector3(0.0, 1.22, 0.005)
const MARK_HALF := Vector2(0.235, 0.2)
const MARK_INNER := 0.88
const MARK_DEPTH := 0.07
const MARK_STEP := 0.1
const MARK_BANDS := 3

static var _disc_texture: GradientTexture2D

var seat: int
var _player: AnimationPlayer
var _skeleton: Skeleton3D
var _model: Node3D
var _colour: Color
var _feet_disc: MeshInstance3D
## The marker over the local seat, or null on any other.
var _marker: MeshInstance3D
## The bands of the bonuses' marks (wear_bonuses), each made as the first is worn there, and
## the kinds they are the marks of, one per kind worn.
var _marks: Array[MeshInstance3D] = []
var _worn: Array[BonusKind] = []
var _figure: Figure
## The clip for each move: the crew's, unless drawn as a seat's own arms.
var _clips: Dictionary = BrawlerAnimation.CLIPS
var _poses: BrawlerPose
var _feet_material: StandardMaterial3D
## The outline of the body, which a shove coming lights.
var _outlines: Array[ShaderMaterial] = []
## A charge's sparks and speed lines, on the chest; null on a seat's own arms.
var _charge: BrawlerCharge
## The rules' ticks at which a held shove becomes a charge and is full, and a
## charge's walk, m/s.
var _charge_from: int
var _charge_full: int
var _charge_walk: float
var _move: BrawlerAnimation.Move = BrawlerAnimation.Move.IDLE
## The move its hands and heat show: _move but in a crawl space, where the clip crawls
## and the hands still telegraph the shove the body is making.
var _acting: BrawlerAnimation.Move = BrawlerAnimation.Move.IDLE
## Seconds since the move its hands show began.
var _since := 0.0
var _glow := 0.0
## The heat drawn now, and at the moment the last shove landed.
var _heat := 0.0
var _landed_heat := 0.0
## Whether the disc shows a shove, as it was last coloured.
var _shoving := false
## The stagger last drawn, so a renewed stagger replays its flinch once.
var _stagger := 0
## The model's scale at rest, which a hit-stop's squash works from.
var _rest_scale := Vector3.ONE
## Seconds since the last hit-stop drawn ended; INF before the first.
var _unsquashing := INF
## Whether a hit-stop squashes the model: never a seat's own arms, held under its eye.
var _squashes := true
## Whether a hit-stop holds the pose: never a seat's own arms, which take a
## stagger's recoil the moment the shove lands.
var _freezes := true
## How much of the glow the hands show: OWN_GLOW on a seat's own arms.
var _glow_scale := 1.0


## Builds [param seat_id]'s brawler at the rules' body size; [param local] puts a
## marker overhead.
func setup(seat_id: int, rules: BrawlRules, local: bool) -> void:
	seat = seat_id
	_colour = ArtPalette.seat_colour(seat)
	_charge_from = Ticks.from_seconds(rules.charge_threshold)
	_charge_full = Ticks.from_seconds(rules.charge_full)
	_charge_walk = rules.charge_walk
	_model = MODEL.instantiate()
	_model.name = "Model"
	add_child(_model)
	_skeleton = _model.get_node("Rig/Skeleton3D")
	for puppet: Node in _skeleton.find_children("*", "MeshInstance3D", false, false):
		puppet.free()
	_rest_scale = Vector3.ONE * (rules.body_height / Figure.SAILOR_CROWN)
	_model.scale = _rest_scale
	_model.rotation.y = MODEL_TURN
	_player = _model.get_node("AnimationPlayer")
	_player.callback_mode_process = AnimationMixer.ANIMATION_CALLBACK_MODE_PROCESS_MANUAL
	_player.play(_clips[_move])
	_poses = BrawlerPose.new(_skeleton, BrawlerAnimation.POSES)
	_figure = Figure.new()
	_figure.name = "Figure"
	_model.add_child(_figure)
	_figure.setup(seat)

	_outlines = [_outline()]
	for drawn: MeshInstance3D in _figure.meshes():
		if not String(drawn.name).begins_with("Hair") and drawn.name != &"Moustache":
			drawn.material_overlay = _outlines[0]

	_charge = BrawlerCharge.new()
	_charge.name = "Charge"
	_charge.setup(_skeleton)
	_skeleton.add_child(_charge)

	if _disc_texture == null:
		_disc_texture = _soft_disc()
	_feet_material = _flat(_colour)
	_feet_material.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_feet_material.albedo_texture = _disc_texture
	_feet_material.albedo_color.a = DISC_ALPHA
	var disc := PlaneMesh.new()
	disc.size = Vector2.ONE * rules.body_radius * 2.0
	_feet_disc = MeshInstance3D.new()
	_feet_disc.mesh = disc
	_feet_disc.material_override = _feet_material
	_feet_disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_feet_disc)
	show_ground(Vector3.UP)

	if local:
		var marker := PrismMesh.new()
		marker.size = Vector3(0.4, 0.35, 0.4)
		marker.material = _flat(ArtPalette.MARKER)
		var arrow := MeshInstance3D.new()
		arrow.mesh = marker
		arrow.position.y = rules.body_height + 0.45
		arrow.rotation.z = PI
		arrow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(arrow)
		_marker = arrow


## How high [param seat]'s brawler stands, hat and all, at rest, in metres: its
## figure's crown or the top of its hat, the rules' body height for the tallest.
static func headgear(seat: int, rules: BrawlRules) -> float:
	return rules.body_height * Figure.headgear(seat)


## Shows the marker overhead, on the local seat, or hides it.
func show_marker(shown: bool) -> void:
	if _marker != null:
		_marker.visible = shown


## Wears the marks of [param kinds], the bonuses the seat has (#307) — two of a kind listed
## twice, none for none: a band round the chest for each kind, in its colour, lit from
## within.
func wear_bonuses(kinds: Array[BonusKind]) -> void:
	var worn: Array[BonusKind] = []
	for kind: BonusKind in kinds:
		if not kind in worn and worn.size() < MARK_BANDS:
			worn.append(kind)
	if worn == _worn:
		return
	_worn = worn
	while _marks.size() < worn.size():
		_marks.append(_band(_marks.size()))
	for index in _marks.size():
		_marks[index].visible = index < worn.size()
		if index < worn.size():
			_marks[index].material_override = BonusGreybox.lit_from_within(worn[index])


## A bonus's band, the [param index]th down from MARK_AT, made round the chest, unlit.
func _band(index: int) -> MeshInstance3D:
	var held := BoneAttachment3D.new()
	held.bone_name = MARK_BONE
	_skeleton.add_child(held)
	var band := TorusMesh.new()
	band.inner_radius = MARK_INNER
	band.outer_radius = 1.0
	var mark := MeshInstance3D.new()
	mark.name = "BonusMark" if index == 0 else "BonusMark%d" % index
	mark.mesh = band
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# The unit ring stretched to the band: across, deep, front to back.
	var stretch := Vector3(MARK_HALF.x, MARK_DEPTH / (1.0 - MARK_INNER), MARK_HALF.y)
	var rest := _skeleton.get_bone_global_rest(_skeleton.find_bone(MARK_BONE))
	var at := MARK_AT + Vector3.DOWN * MARK_STEP * index
	mark.transform = rest.affine_inverse() * Transform3D(Basis.from_scale(stretch), at)
	held.add_child(mark)
	return mark


## Draws only what a seat sees of itself (FirstPersonArms): its person's arms alone,
## no disc at its feet, no sparks, no shadow, no hit-stop
## squash or hold, a dimmer glow, a finer outline, and [param clips] and
## [param poses] (as BrawlerAnimation.POSES, the elbows bending as [param elbows]
## has) for its moves, drawn ahead of the world a camera whose near plane is
## [param eye_near] sees round them (OWN_DEPTH).
func show_as_own_arms(
	clips: Dictionary, poses: Dictionary, elbows: Array[Vector3], eye_near: float
) -> void:
	_figure.show_arms_only()
	_clips = clips
	_poses = BrawlerPose.new(_skeleton, poses, elbows)
	_squashes = false
	_freezes = false
	_glow_scale = OWN_GLOW
	_feet_disc.visible = false
	_charge.queue_free()
	_charge = null
	for outline: ShaderMaterial in _outlines:
		outline.set_shader_parameter("eye_squash", OWN_DEPTH)
		outline.set_shader_parameter("eye_near", eye_near)
	_figure.paint(&"eye_squash", OWN_DEPTH)
	_figure.paint(&"eye_near", eye_near)
	for node: Node in find_children("*", "GeometryInstance3D", true, false):
		(node as GeometryInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Where the sailor's [param bone] is drawn, in the world.
func bone_position(bone: StringName) -> Vector3:
	var pose := _skeleton.get_bone_global_pose(_skeleton.find_bone(bone))
	return _skeleton.global_transform * pose.origin


## Lands the hands of each of [param bodies] that is drawn on any other standing
## within CLINCH_RANGE of it — the seat [param eye_seat] looks out of among them,
## though it is not drawn — rather than through it, once every one is posed for the
## frame: an arm reaching past the other's front, its chest or its raised guard, is
## bent to stop the wrist there; two guards meet halfway.
static func keep_apart(bodies: Array[Brawler], eye_seat: int) -> void:
	for body: Brawler in bodies:
		if not body.visible or body._move not in REACHING:
			continue
		for other: Brawler in bodies:
			if other == body or not (other.visible or other.seat == eye_seat):
				continue
			var apart := other.position - body.position
			if absf(apart.y) < CLINCH_HIGH and Vector2(apart.x, apart.z).length() < CLINCH_RANGE:
				body._keep_hands_off(other)


## The node the sailor hangs from: its origin is the drawn feet.
func model_root() -> Node3D:
	return _model


## The person the brawler is drawn as.
func figure() -> Figure:
	return _figure


## Poses the brawler for the display moment [param alpha] of the way from
## [param then] to [param now], one seat's entries in two snapshots — [param crawling]
## where MatchView finds it in a crawl space: the move's clip, advanced here, with the
## move's pose over it. Frozen in a hit-stop, its pose holds, squashed, and springs back
## as the stop ends.
func show_state(then: Dictionary, now: Dictionary, alpha: float, crawling := false) -> void:
	var delta := get_process_delta_time()
	var vel: Vector3 = (then["vel"] as Vector3).lerp(now["vel"], alpha)
	var speed := Vector2(vel.x, vel.z).length()
	var move := BrawlerAnimation.move_for(now, speed, crawling)
	var acting := BrawlerAnimation.move_for(now, speed)
	var renewed: bool = now["stagger"] > _stagger
	_stagger = now["stagger"]
	if move != _move or renewed:
		_player.play(_clips[move], BrawlerAnimation.BLEND[move])
		if renewed:
			_player.seek(0.0, true)
		_move = move
	if acting != _acting or renewed:
		_acting = acting
		_since = 0.0
	var frozen: bool = now["hitstop"] > 0
	var held := 0.0 if frozen and _freezes else delta
	_since += held
	_player.speed_scale = 0.0 if frozen else BrawlerAnimation.rate(move, speed)
	_player.advance(delta)
	_poses.take(_pose_id(move), BrawlerAnimation.BLEND[move])
	_poses.apply(held)
	_unsquashing = 0.0 if frozen else _unsquashing + delta
	if _squashes:
		_model.scale = _rest_scale * BrawlerAnimation.squash(_unsquashing)
	_show_hands(acting)
	var charge: float = lerpf(then["charge"], now["charge"], alpha)
	_show_heat(acting, BrawlerCharge.filled(charge, _charge_from, _charge_full), now, speed)
	var shoving: bool = (
		now["action"] == PlayerState.Action.WINDUP or now["action"] == PlayerState.Action.ACTIVE
	)
	if shoving != _shoving:
		_shoving = shoving
		_colour_disc()
	_figure.follow(_skeleton, _move == BrawlerAnimation.Move.SWIM)


## Reaches the hands to either side of a ring carried at [param ring] — its middle, its
## face along z, in the world — [param radius] across, over whatever the clip and the
## pose drew: the carry (#273). Its x is the holder's left, as RoomDressing.facing turns
## a face toward where the holder looks.
func carry(ring: Transform3D, radius: float) -> void:
	var to_skeleton := _skeleton.global_transform.affine_inverse()
	var left := ring.basis.x.normalized() * radius
	for arm in BrawlerPose.ARM_LIMBS:
		var side := left if arm == 0 else -left
		_poses.reach_arm(arm, to_skeleton * (ring.origin + side))
	_figure.follow(_skeleton, _move == BrawlerAnimation.Move.SWIM)


## Lays the disc on ground whose up is [param normal], in the space the brawler is
## placed in, so it follows a ramp instead of cutting into it.
func show_ground(normal: Vector3) -> void:
	var up := (basis.inverse() * normal).normalized()
	_feet_disc.basis = Basis(Quaternion(Vector3.UP, up))
	_feet_disc.position = up * FEET_LIFT


## The pose over [param move]'s clip, or -1 for none; a stroke of several poses
## steps through them with the clip.
func _pose_id(move: BrawlerAnimation.Move) -> int:
	var strokes := _poses.strokes(move)
	if strokes <= 1:
		return BrawlerPose.id(move, 0) if strokes == 1 else -1
	var length := _player.current_animation_length
	var through := fposmod(_player.current_animation_position, length) / length
	return BrawlerPose.id(move, floori(through * strokes) % strokes)


## Lights the hands as a shove winds up, charges and lands.
func _show_hands(move: BrawlerAnimation.Move) -> void:
	var glow := 0.0
	match move:
		BrawlerAnimation.Move.WINDUP:
			glow = WINDUP_GLOW
		BrawlerAnimation.Move.CHARGE:
			glow = WINDUP_GLOW + CHARGE_GLOW * (0.5 + 0.5 * sin(_since * CHARGE_PULSE))
		BrawlerAnimation.Move.SHOVE:
			glow = 1.0
		BrawlerAnimation.Move.RECOVER:
			glow = maxf(0.0, 1.0 - _since / FLASH_FADE)
	glow *= _glow_scale
	if glow != _glow:
		_glow = glow
		_figure.paint(&"flash", glow)


## Lights the body's edge, its outline, its forearms and the disc at its feet as a
## shove comes — held at a wind-up's heat, rising as a charge fills to [param fill]
## (of the seat's snapshot entry [param now]), cooling once the shove lands — and
## streams a charge's sparks, with speed lines once it walks at [param speed].
func _show_heat(move: BrawlerAnimation.Move, fill: float, now: Dictionary, speed: float) -> void:
	var charged: bool = now["charge"] > 0
	var heat := 0.0
	match move:
		BrawlerAnimation.Move.WINDUP:
			heat = WINDUP_HEAT
		BrawlerAnimation.Move.CHARGE, BrawlerAnimation.Move.SHOVE:
			heat = lerpf(WINDUP_HEAT, 1.0, fill) if charged else WINDUP_HEAT
			_landed_heat = heat
		BrawlerAnimation.Move.RECOVER:
			heat = _landed_heat * maxf(0.0, 1.0 - _since / FLASH_FADE)
	heat *= _glow_scale
	if _charge != null:
		var charging := move == BrawlerAnimation.Move.CHARGE
		_charge.visible = charging or move == BrawlerAnimation.Move.SHOVE and charged
		if _charge.visible:
			_charge.show_charge(fill, clampf(speed / _charge_walk, 0.0, 1.0) if charging else 0.0)
	if heat == _heat:
		return
	_heat = heat
	_figure.paint(&"heat", heat)
	var edge := ArtPalette.INK.lerp(ArtPalette.CHARGE, minf(heat / WINDUP_HEAT, 1.0))
	for outline: ShaderMaterial in _outlines:
		outline.set_shader_parameter("ink", edge)
		outline.set_shader_parameter("reach", HEAT_REACH * heat)
		outline.set_shader_parameter("beat", smoothstep(BEAT_FROM, 1.0, heat))
	_colour_disc()


## The disc at the feet: the seat's colour, white while a shove winds up and lands,
## warming with the heat.
func _colour_disc() -> void:
	var colour := ArtPalette.SHOVE_FLASH if _shoving else _colour
	colour = colour.lerp(ArtPalette.CHARGE, _heat * DISC_HEAT)
	colour.a = DISC_SHOVING_ALPHA if _shoving or _heat > 0.0 else DISC_ALPHA
	_feet_material.albedo_color = colour


## Bends each arm reaching past [param other]'s front so the wrist stops at it,
## along the arm's reach from the shoulder.
func _keep_hands_off(other: Brawler) -> void:
	var up := global_basis.y.normalized()
	var toward := other.global_position - global_position
	var rise := toward.dot(up)
	toward -= up * rise
	var apart := toward.length()
	if apart <= 0.0:
		return
	toward /= apart
	var front := maxf(minf(other._guard(-toward) + CLINCH_HAND, apart * 0.5), CLINCH_CHEST)
	var to_world := _skeleton.global_transform
	for arm in BrawlerPose.ARM_LIMBS:
		var shoulder := to_world * _poses.shoulder(arm)
		var wrist := to_world * _poses.wrist(arm)
		var landing := _landing(
			shoulder - global_position,
			wrist - global_position,
			toward,
			up,
			apart - front - CLINCH_HAND,
			rise
		)
		if landing < 1.0:
			_poses.reach_arm(arm, to_world.affine_inverse() * shoulder.lerp(wrist, landing))
	_figure.follow(_skeleton, _move == BrawlerAnimation.Move.SWIM)


## How far ahead of the middle of the body, along [param toward], its wrists reach.
func _guard(toward: Vector3) -> float:
	var reach := 0.0
	for arm in BrawlerPose.ARM_LIMBS:
		var wrist := _skeleton.global_transform * _poses.wrist(arm) - global_position
		reach = maxf(reach, wrist.dot(toward))
	return reach


## How far along a reach from [param from] to [param to] — both from the body's
## feet, [param up] its up — the wrist comes to [param limit] along [param toward],
## when the reach ends past it in the band CLINCH_LOW to CLINCH_HIGH high, over these
## feet and over the other's, [param rise] higher, and within CLINCH_WIDE across; 1
## when it ends short of it or out of the band; never nearer the shoulder than
## CLINCH_FOLD.
static func _landing(
	from: Vector3, to: Vector3, toward: Vector3, up: Vector3, limit: float, rise: float
) -> float:
	var depth := to.dot(toward)
	var height := to.dot(up)
	var across := (to - toward * depth - up * height).length()
	if depth <= limit or across > CLINCH_WIDE or not _in_clinch_band(height):
		return 1.0
	if not _in_clinch_band(height - rise):
		return 1.0
	var least := minf(CLINCH_FOLD / from.distance_to(to), 1.0)
	var start := from.dot(toward)
	if start >= limit:
		return least
	return maxf((limit - start) / (depth - start), least)


## Whether a wrist [param height] over a body's feet is in the band a clinch meets.
static func _in_clinch_band(height: float) -> bool:
	return height >= CLINCH_LOW and height <= CLINCH_HIGH


func _outline() -> ShaderMaterial:
	var outline := ShaderMaterial.new()
	outline.shader = OUTLINE
	return outline


func _flat(colour: Color) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	return material


## A disc, full in the middle, darker toward its edge so it reads on a light deck
## too, and fading out to nothing at its rim.
static func _soft_disc() -> GradientTexture2D:
	var fade := Gradient.new()
	fade.set_color(0, Color(1.0, 1.0, 1.0, 1.0))
	fade.set_color(1, Color(0.3, 0.3, 0.3, 0.0))
	fade.add_point(0.6, Color(1.0, 1.0, 1.0, 0.85))
	fade.add_point(0.8, Color(0.3, 0.3, 0.3, 1.0))
	var texture := GradientTexture2D.new()
	texture.gradient = fade
	texture.fill = GradientTexture2D.FILL_RADIAL
	texture.fill_from = Vector2(0.5, 0.5)
	texture.fill_to = Vector2(1.0, 0.5)
	texture.width = 64
	texture.height = 64
	return texture
