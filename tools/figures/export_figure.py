"""Writes a figure of the Unity port's as the GLB the game loads (#878).

Run headless (make figures):

    blender -b SOURCE.blend --python tools/figures/export_figure.py -- OUT.glb

SOURCE is the port's figure, ../sinking_ship_unity/Assets/Art/Figures/NAME/Source~/NAME.blend:
a MakeHuman body, dressed and rigged (see that repo's docs/presentation.md, Realistic look).
Its file is the source of record and stays there; this repo keeps what the game loads.

Written: OUT.glb, the rig and every mesh under it but the _LOD1s (Godot makes its own
LODs), each with its weights, its shape keys (the faces) and its material slots by name and
nothing more: no images, no actions. The game draws each slot itself (Figure) from the maps
tools/figures/figure_maps.py writes. Each mesh's second UV (UV2 in Godot) holds in x how much
of each point the arms move (ARM_BONES' share of its weights; none on a mesh they do not), so a seat's own arms are drawn
alone before its eyes (FirstPersonArms) by cutting at a half.
"""

import os
import sys

import bpy

# What moves a seat's own arms, by the start of the bone's name: the upper and lower arm,
# the hand and every finger.
ARM_BONES = ("upperarm_", "lowerarm_", "hand_", "index_", "middle_", "ring_", "pinky_", "thumb_")


def arguments():
    argv = sys.argv
    rest = argv[argv.index("--") + 1 :] if "--" in argv else []
    if len(rest) != 1:
        raise SystemExit("usage: blender -b SOURCE.blend --python export_figure.py -- OUT.glb")
    return rest[0]


def strip():
    """Leaves the rig and its LOD0 meshes, their slots named but drawn by nothing."""
    for obj in list(bpy.data.objects):
        if obj.name.endswith("_LOD1") or (obj.type not in {"ARMATURE", "MESH"}):
            bpy.data.objects.remove(obj, do_unlink=True)
    for action in list(bpy.data.actions):
        bpy.data.actions.remove(action)
    rig = bpy.data.objects["Rig"]
    if rig.animation_data is not None:
        rig.animation_data.action = None
    for bone in rig.pose.bones:
        bone.location = (0.0, 0.0, 0.0)
        bone.rotation_quaternion = (1.0, 0.0, 0.0, 0.0)
        bone.rotation_euler = (0.0, 0.0, 0.0)
        bone.scale = (1.0, 1.0, 1.0)
    for material in bpy.data.materials:
        if material.node_tree is None:
            continue
        for node in list(material.node_tree.nodes):
            if node.type == "TEX_IMAGE":
                material.node_tree.nodes.remove(node)
    for obj in bpy.data.objects:
        if obj.type == "MESH" and obj.data.shape_keys:
            for key in obj.data.shape_keys.key_blocks:
                key.value = 0.0


def mark_arms():
    """Writes each point's share of the arms in a second UV, Arms."""
    for obj in bpy.data.objects:
        if obj.type != "MESH" or not obj.data.uv_layers:
            continue
        arms = {group.index for group in obj.vertex_groups if group.name.startswith(ARM_BONES)}
        if not arms:
            continue
        share = []
        for vertex in obj.data.vertices:
            total = sum(g.weight for g in vertex.groups)
            moved = sum(g.weight for g in vertex.groups if g.group in arms)
            share.append(moved / total if total > 0.0 else 0.0)
        first = obj.data.uv_layers[0]
        layer = obj.data.uv_layers.new(name="Arms")
        for loop in obj.data.loops:
            layer.data[loop.index].uv = (share[loop.vertex_index], 0.0)
        obj.data.uv_layers.active = first
        first.active_render = True


def export(target):
    os.makedirs(os.path.dirname(os.path.abspath(target)), exist_ok=True)
    bpy.ops.export_scene.gltf(
        filepath=target,
        export_format="GLB",
        use_visible=False,
        use_selection=False,
        export_materials="EXPORT",
        export_image_format="NONE",
        export_texcoords=True,
        export_normals=True,
        export_tangents=False,
        export_skins=True,
        export_all_influences=False,
        export_def_bones=True,
        export_morph=True,
        export_morph_normal=False,
        export_animations=False,
        export_apply=True,
        export_yup=True,
    )
    meshes = [obj for obj in bpy.data.objects if obj.type == "MESH"]
    triangles = sum(sum(len(p.vertices) - 2 for p in obj.data.polygons) for obj in meshes)
    print("figure: %s, %d meshes, %d triangles, %d bytes" % (target, len(meshes), triangles, os.path.getsize(target)))


if __name__ == "__main__":
    out = arguments()
    strip()
    mark_arms()
    export(out)
