# The sailor

The brawlers' puppet. Since #878 nothing of it is drawn: every seat is a person
(`assets/characters/figures`, `Figure`) who follows the sailor's skeleton. The sailor
is what its clips, the poses laid over them, the clinch and the carry move, and what the
game measures a body by; the figure takes each bone's turn from it (`Figure.BONES`).

It is an original rig, bare body and set of clips, built in Blender from
`gen_sailor.py` and nothing else. `sailor.blend` is what the script saves, `sailor.glb`
what it exports and the game loads (`Brawler.MODEL`), and the `.glb.import` file is
Godot's.

    make sailor        # Blender headless: gen_sailor.py -> sailor.blend, sailor.glb
    make import        # Godot reimports the .glb

Neither `make verify` nor CI runs Blender: regenerate after every change to the
script and commit the .blend and the .glb.

## What the game expects

- **Frame and size.** Godot's model frame: +y up, +z ahead, +x the body's left; the
  soles at 0 and the crown at 1.83 model units (`Figure.SAILOR_CROWN`). `Brawler`
  scales it to the rules' body height.
- **Rest pose.** Arms out along x, palms down, thumbs ahead (`BrawlerPose.REST_PALM`).
  Every bone's length runs along its local +y; the head bone's +z faces ahead.
- **Bones.** `root`; `pelvis`, `spine_01`, `spine_02`, `chest`, `neck`, `head`; per
  side (`_l`, `_r`) `clavicle`, `upperarm`, `lowerarm`, `hand`, `fingers`,
  `fingertips`, `thumb`, `thumbtip`, `thigh`, `calf`, `foot`, `toe`. The poses laid
  over the clips (`BrawlerPose`, `BrawlerAnimation.POSES`, `FirstPersonArms.POSES`)
  and the figure's bone map name them.
- **Body.** `Sailor`: one closed surface grown over a stick figure by the skin
  modifier and one round of subdivision, pressed into a brawler's build (`BULGES`)
  and skinned by Blender's automatic weights. It is exported only so the rig comes
  into Godot as the `Skeleton3D` the clips move; `Brawler` frees it as it builds a
  seat.
- **Clips.** `idle`, `walk`, `run`, `windup`, `shove`, `stagger`, `fall`, `jump`,
  `brace`, `climb`, `swim`, `crawl` (`BrawlerAnimation.CLIPS`), keyed every frame at
  30 fps from poses written in the script. A clip that loops is exported as
  `NAME-loop`, which Godot's import reads as looping and names `NAME`. `walk` lasts
  1.333 s and `run` 0.933 s, as `CuePlanner` counts footfalls; their planted feet
  slide back at the speeds the script prints, which
  `BrawlerAnimation.WALK_CLIP_SPEED` and `RUN_CLIP_SPEED` hold.

Its outfits, first-person arms and hats were retired once the people took their place
(#878); the git history keeps them.

## Licence

Original work for this project, listed in `assets/LICENSES.md`.
