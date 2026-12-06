# The people

Every seat is drawn as one of these seven (#878): four men (`person`, `stout`, `slight`,
`broad`) and three women (`woman`, `fuller`, `slender`), MakeHuman bodies dressed by the
Unity port, whose `Assets/Art/Figures/NAME/Source~/NAME.blend` files are their source of
record. `make figures` (PORT= names the port's checkout) writes each `NAME.glb` with
`tools/figures/export_figure.py` and the maps in `textures/` with
`tools/figures/figure_maps.py`; `assets/LICENSES.md` says where each part comes from.

## What the game expects

- **Frame.** Godot's model frame, +y up and +z ahead, metres, the soles at 0, at rest the
  T-pose the sailor stands in (arms out along x, palms down). `Figure` scales a body so its
  crown is its seat's share (`FigureLook.height`) of the sailor's.
- **Bones.** The port's rig (`Root`, `pelvis`, `spine_01`–`03`, `neck_01`, `head`, per side
  `clavicle`, `upperarm`, `lowerarm`, `hand`, three joints a finger and the thumb, `thigh`,
  `calf`, `foot`, `ball`; a woman's `skirt_00`–`07` and their `_hem`s). `Figure.BONES`,
  `SIDED` and `CURLED` say which of the sailor's each turns as; `FigureSkirt` hangs a skirt.
- **Meshes.** One per part, named as `FigureLook.wears` reads them (`Body`, an outfit and its
  pieces, `HandVested`, each head of hair and the same `Capped`, `Cap`, `Bowler`, `Hat`,
  `Braces`, `Skirt`, `Moustache`, `Boots`, `Shoes`); the body's nine face blend shapes are
  `FigureLook.FACES`. Every material slot is named `SET` or `SET.PART` (`Jacket.Coat`):
  `Figure.SETS` gives the set's maps and `FigureLook.tint` the part's colour. A mesh the arms
  move carries their share of each point in its second UV, the cut a seat's own arms are
  drawn to.
