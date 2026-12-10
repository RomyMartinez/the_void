"""Give the Tripo mesh a running rig and package the mesh and maps for SceneKit."""

from pathlib import Path
from array import array

import bpy
from mathutils import Vector


ASSETS = Path(__file__).resolve().parent
HEIGHT = 1.93
FILENAME = "caminante-tripo-h25-espalda"


def smooth(low, high, value):
    t = max(0.0, min(1.0, (value - low) / (high - low)))
    return t * t * (3 - 2 * t)


def add_joint(skeleton, name, position, parent=None):
    bone = skeleton.edit_bones.new(name)
    bone.head = Vector(position) * HEIGHT
    # Parallel rest axes let SceneKit drive the same local rotations on both sides.
    bone.tail = bone.head + Vector((0, 0.07, 0))
    if parent:
        bone.parent = skeleton.edit_bones[parent]


def armature():
    skeleton = bpy.data.armatures.new("CaminanteSkeleton")
    rig = bpy.data.objects.new("CaminanteRig", skeleton)
    bpy.context.collection.objects.link(rig)
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="EDIT")
    add_joint(skeleton, "BodyRoot", (0, 0, 0))
    add_joint(skeleton, "Torso", (0, 0, 0.575), "BodyRoot")
    add_joint(skeleton, "Head", (0, 0, 0.865), "Torso")
    add_joint(skeleton, "Coat", (0, 0.0, 0.616), "BodyRoot")
    for side, sign in (("L", -1), ("R", 1)):
        add_joint(skeleton, "Thigh" + side, (sign * 0.061, -0.006, 0.540), "BodyRoot")
        add_joint(skeleton, "Shin" + side, (sign * 0.070, 0.010, 0.271), "Thigh" + side)
        add_joint(skeleton, "Foot" + side, (sign * 0.081, -0.011, 0.067), "Shin" + side)
        add_joint(skeleton, "Arm" + side, (sign * 0.105, 0.0, 0.801), "Torso")
        add_joint(skeleton, "Forearm" + side, (sign * 0.159, -0.011, 0.659), "Arm" + side)
    bpy.ops.object.mode_set(mode="OBJECT")
    return rig


def pale_cloth_vertices(obj):
    shader = next(n for n in obj.data.materials[0].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    source = shader.inputs["Base Color"].links[0].from_node.image
    sample = source.copy()
    sample.scale(512, 512)
    rgba = array("f", [0.0]) * (512 * 512 * 4)
    sample.pixels.foreach_get(rgba)
    bpy.data.images.remove(sample)
    result = [0.0] * len(obj.data.vertices)
    uv = obj.data.uv_layers.active.uv
    for loop in obj.data.loops:
        u, v = uv[loop.index].vector
        index = ((int(v * 512) % 512) * 512 + int(u * 512) % 512) * 4
        low = min(rgba[index:index+3])
        result[loop.vertex_index] = max(result[loop.vertex_index], smooth(.36, .62, low))
    return result


def weights(point, ivory):
    x, depth, h = point
    width = abs(x)
    side = "R" if x >= 0 else "L"
    arm_edge = 0.090 + max(0, min(0.30, 0.80 - h)) * 0.205
    arm = smooth(arm_edge - 0.013, arm_edge + 0.018, width) * smooth(0.404, 0.454, h)
    arm *= 1 - smooth(0.818, 0.857, h)
    forearm = 1 - smooth(0.623, 0.695, h)

    head = smooth(0.853, 0.891, h)
    torso = smooth(0.555, 0.635, h)
    drape = smooth(0.043, 0.086, abs(depth)) * smooth(0.214, 0.328, h)
    drape *= 1 - smooth(0.591, 0.627, h)
    # The tails extend across the gap between the knees and wrap round the outside.
    skirt_edge = smooth(0.098, 0.147, width) * smooth(0.322, 0.414, h)
    drape = max(drape, skirt_edge * (1 - smooth(0.559, 0.606, h)))
    pale_tail = ivory * smooth(0.218, 0.262, h) * (1 - smooth(0.600, 0.628, h))
    drape = max(drape, pale_tail)
    leg = 1 - smooth(0.468, 0.600, h)
    ankle = 1 - smooth(0.056, 0.100, h)
    knee = 1 - smooth(0.235, 0.302, h)
    fixed = 1 - arm
    lower = fixed * (1 - torso) * (1 - drape)
    values = {
        "Arm" + side: arm * (1 - forearm),
        "Forearm" + side: arm * forearm,
        "Head": fixed * head,
        "Torso": fixed * (1 - head) * torso,
        "Coat": fixed * (1 - torso) * drape,
        "Thigh" + side: lower * leg * (1 - knee),
        "Shin" + side: lower * leg * knee * (1 - ankle),
        "Foot" + side: lower * leg * knee * ankle,
        "BodyRoot": lower * (1 - leg),
    }
    # USD/SceneKit skin weights have four slots. Renormalize after dropping small weights.
    strongest = sorted(values.items(), key=lambda entry: entry[1], reverse=True)[:4]
    total = sum(value for _, value in strongest)
    return [(joint, value / total) for joint, value in strongest if value > 0]


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=str(ASSETS / (FILENAME + ".glb")))
mesh, = [obj for obj in bpy.context.scene.objects if obj.type == "MESH"]
mesh.name = "TripoCaminante"
mesh.data.name = "TripoSurface"
rig = armature()
groups = {bone.name: mesh.vertex_groups.new(name=bone.name) for bone in rig.data.bones}
ivory_weights = pale_cloth_vertices(mesh)
for vertex in mesh.data.vertices:
    for joint, value in weights(vertex.co, ivory_weights[vertex.index]):
        groups[joint].add([vertex.index], value, "REPLACE")
    vertex.co *= HEIGHT
mesh.parent = rig
modifier = mesh.modifiers.new("Running rig", "ARMATURE")
modifier.object = rig

bpy.ops.wm.usd_export(filepath=str(ASSETS / (FILENAME + ".usdz")), export_armatures=True,
                     export_animation=False, export_materials=True, export_textures_mode="NEW")
