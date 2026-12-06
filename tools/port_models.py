"""`make port-models`: brings the Unity port's fittings over as this game's models (#874).

    blender --background PORT/Assets/Art/Models/FAMILY/Source~/FAMILY.blend \
        --python-exit-code 1 --python tools/port_models.py -- OUT_DIR [NAME ...]

The Unity port (../sinking_ship_unity, `docs/presentation.md`, *Models are made in
Blender*) models each family of fittings in one .blend: a part is an Empty, its pivot
where the game sets it down, and under it a mesh to each finish, named PART.FINISH, in
metres, Z up, a part on a wall standing out of it toward -Y. Those files are the source
of record; this script, run inside one of them, writes each part PORTED names from that
family as a model of this game's own (assets/models/README.md): OUT_DIR/NAME/NAME.blend,
one object in the part's own space — its pivot at the origin, so this game's +x is the
part's across, +y its up and +z its way out of the wall once exported with +Y up — every
face's material named for the paint it is drawn in (ShipPaints), a finish with no paint
left out, and the `ink` layer tools/export_model.py asks for. `make models` then exports
each .blend to its .glb.
"""

import math
import os
import sys

import bmesh
import bpy

## An edge whose faces meet sharper than this is drawn sharp, in degrees: the port's
## meshes are smooth all over and leave the split to Unity's importer, which makes it so.
SHARP = 40.0
## Faces meeting flatter than this, in degrees, are merged first: nothing drawn changes.
FLAT = 0.5
## Every part brought over, by this game's name: the family's file it comes from, its
## part there, the paint each of its finishes is drawn in (None: left out), and the share
## of its triangles kept (Blender's Decimate, collapsing edges): the port draws with
## levels of detail a ship's batches here do not have, and a liner sets hundreds of each.
PORTED = {
    # A porthole seen from inside her, with its hinged port and the deadlight hooked up
    # over it, and from outside, its rim with the rigol over it to shed the rain; a
    # window's frame, either face. Each one's glass is drawn in the glass paint the
    # fitting is given (ShipFittings._pane).
    "porthole_inner": ("ports", "porthole_inner", {"Brass": "brass", "Dark": "glass_in"}, 0.4),
    "porthole_outer": ("ports", "porthole_outer", {"Brass": "brass", "Dark": "glass_out", "Iron": "dark"}, 0.52),
    "window_frame": ("ports", "window_frame", {"Brass": "brass", "Dark": "glass_in"}, 0.43),
    # A doorway's door (DoorFittings), every part made for a doorway 1.1 m wide and 2.1 m
    # high: a steel weathertight door's leaf, the bracket its hinge pin turns in, a piece
    # of its frame's straight run and its rounded corner, and its threshold bar; a
    # panelled wooden door's leaf, a piece of its casing, the block where two casings
    # meet, its brass threshold, the board lining the doorway through its wall and the
    # board filling the doorway over a door.
    "door_steel_leaf": ("doors", "steel_leaf", {"Brass": "brass", "Dark": "dark", "Iron": "dark", "White": "white"}, 0.25),
    "door_steel_hinge": ("doors", "steel_hinge", {"Iron": "dark"}, 0.35),
    "door_steel_bar": ("doors", "steel_frame_bar", {"White": "white"}, 1.0),
    "door_steel_corner": ("doors", "steel_frame_corner", {"White": "white"}, 0.4),
    "door_steel_sill": ("doors", "steel_sill", {"Iron": "dark"}, 1.0),
    "door_wood_leaf": ("doors", "wood_leaf", {"Brass": "brass", "Wood": "teak"}, 0.35),
    "door_wood_casing": ("doors", "wood_frame_bar", {"Wood": "teak"}, 1.0),
    "door_wood_block": ("doors", "wood_frame_block", {"Wood": "teak"}, 0.35),
    "door_wood_sill": ("doors", "wood_sill", {"Brass": "brass"}, 1.0),
    "door_wood_lining": ("doors", "wood_lining", {"Wood": "teak"}, 1.0),
    "door_wood_transom": ("doors", "wood_transom", {"Wood": "teak"}, 1.0),
}


def _decimated(child, kept):
    """A copy of `child`'s mesh in its own space: its flat runs of faces merged (FLAT,
    which changes nothing drawn), then `kept` of what is left, edges collapsing."""
    modifiers = []
    flat = child.modifiers.new("flat", "DECIMATE")
    flat.decimate_type = "DISSOLVE"
    flat.angle_limit = math.radians(FLAT)
    flat.delimit = {"MATERIAL", "SHARP"}
    modifiers.append(flat)
    if kept < 1.0:
        collapse = child.modifiers.new("kept", "DECIMATE")
        collapse.decimate_type = "COLLAPSE"
        collapse.ratio = kept
        collapse.use_collapse_triangulate = True
        modifiers.append(collapse)
    evaluated = child.evaluated_get(bpy.context.evaluated_depsgraph_get())
    mesh = bpy.data.meshes.new_from_object(evaluated)
    for modifier in modifiers:
        child.modifiers.remove(modifier)
    return mesh


def family_of(path):
    return os.path.splitext(os.path.basename(path))[0]


def port(name, part, paints, kept, out_dir):
    pivot = bpy.data.objects.get(part)
    if pivot is None:
        sys.exit("port_models: %s has no part %s" % (bpy.data.filepath, part))
    to_part = pivot.matrix_world.inverted()
    shape = bmesh.new()
    materials = []
    for child in sorted(pivot.children_recursive, key=lambda o: o.name):
        if child.type != "MESH":
            continue
        finish = child.name.rsplit(".", 1)[-1]
        if finish not in paints:
            sys.exit("port_models: %s's finish %s has no paint" % (child.name, finish))
        if paints[finish] is None:
            continue
        if paints[finish] not in materials:
            materials.append(paints[finish])
        piece = _decimated(child, kept)
        piece.transform(to_part @ child.matrix_world)
        start = len(shape.faces)
        shape.from_mesh(piece)
        shape.faces.ensure_lookup_table()
        for face in shape.faces[start:]:
            face.material_index = materials.index(paints[finish])
        bpy.data.meshes.remove(piece)
    if not materials:
        sys.exit("port_models: %s has nothing to draw" % part)
    for obj in list(bpy.data.objects):
        bpy.data.objects.remove(obj)
    for edge in shape.edges:
        if not edge.is_manifold or edge.calc_face_angle(0.0) > math.radians(SHARP):
            edge.smooth = False
    mesh = bpy.data.meshes.new(name)
    shape.to_mesh(mesh)
    shape.free()
    for paint in materials:
        mesh.materials.append(bpy.data.materials.get(paint) or bpy.data.materials.new(paint))
    joined = bpy.data.objects.new(name, mesh)
    bpy.context.scene.collection.objects.link(joined)
    ink = mesh.color_attributes.new("ink", "BYTE_COLOR", "POINT")
    for value in ink.data:
        value.color = (0.0, 0.0, 0.0, 0.0)
    triangles = sum(len(polygon.vertices) - 2 for polygon in joined.data.polygons)
    folder = os.path.join(out_dir, name)
    os.makedirs(folder, exist_ok=True)
    path = os.path.join(folder, name + ".blend")
    bpy.data.orphans_purge(do_recursive=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=path, check_existing=False)
    print("port_models: %s.%s -> %s, %d triangles" % (family_of(SOURCE), part, path, triangles))


def main():
    argv = sys.argv[sys.argv.index("--") + 1 :] if "--" in sys.argv else []
    if not argv:
        sys.exit("port_models: the folder to write the models under is required after --")
    out_dir = argv[0]
    wanted = argv[1:] or [name for name, ported in PORTED.items() if ported[0] == family_of(SOURCE)]
    for name in wanted:
        family, part, paints, kept = PORTED[name]
        if family != family_of(SOURCE):
            continue
        bpy.ops.wm.open_mainfile(filepath=SOURCE)
        port(name, part, paints, kept, out_dir)


SOURCE = bpy.data.filepath
main()
