"""Edit the Tripo sculpt and bake its materials and running rig for SceneKit."""

from pathlib import Path
from array import array
from math import exp

import bpy
from mathutils import Vector


ASSETS = Path(__file__).resolve().parent
HEIGHT = 1.93
FILENAME = "caminante-tripo-h25-espalda"
DRAPE_HEIGHTS = (.50, .38, .27)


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
    for face in ("Front", "Back"):
        for level, height in enumerate(DRAPE_HEIGHTS):
            add_joint(skeleton, f"Coat{face}{level}", (0, 0, height), "BodyRoot")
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


def sculpt_hair(mesh, mask):
    # Localized strokes pull the crown and rear locks into a swept, tapered silhouette.
    strokes = (
        ((-.022, -.041, .978), (.038, .028, .029), (.014, -.006, .010)),
        ((.031, -.041, .968), (.029, .035, .037), (.008, -.014, .008)),
        ((-.049, -.036, .946), (.026, .032, .035), (.007, -.011, .003)),
        ((.049, -.029, .946), (.026, .030, .029), (.003, -.010, .001)),
        ((-.022, -.051, .930), (.032, .027, .036), (.012, -.009, -.002)),
        ((.016, -.054, .915), (.036, .020, .035), (.008, -.007, -.005)),
        ((-.020, -.050, .895), (.035, .027, .023), (.006, .003, .001)),
    )
    for vertex in mesh.data.vertices:
        x, depth, height = vertex.co
        gate = smooth(.868, .909, height) * (1 - smooth(-.015, .036, depth)) * (1-.78*mask[vertex.index])
        if gate < .001:
            continue
        delta = [0, 0, 0]
        for center, radius, displacement in strokes:
            dist = sum(((value-anchor)/spread)**2 for value, anchor, spread in zip(vertex.co, center, radius))
            strength = exp(-2*dist)*gate
            for channel in range(3):
                delta[channel] += displacement[channel]*strength
        vertex.co += Vector(delta)


def drape_groups(depth, height):
    front = smooth(-.014, .014, depth)
    top = smooth(DRAPE_HEIGHTS[1], DRAPE_HEIGHTS[0], height)
    hem = 1-smooth(DRAPE_HEIGHTS[2], DRAPE_HEIGHTS[1], height)
    levels = (top, max(0, 1-top-hem), hem)
    return {
        f"Coat{face}{level}": influence*amount
        for face, influence in (("Front", front), ("Back", 1-front))
        for level, amount in enumerate(levels)
    }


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
    drape = smooth(0.039, 0.074, abs(depth)) * smooth(0.209, 0.273, h)
    # The tails extend across the gap between the knees and wrap round the outside.
    skirt_edge = smooth(0.098, 0.147, width) * smooth(0.322, 0.414, h)
    drape = max(drape, skirt_edge)
    pale_tail = ivory * smooth(0.211, 0.248, h)
    drape = max(drape, pale_tail)
    drape *= 1 - smooth(0.508, 0.622, h)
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
        "Thigh" + side: lower * leg * (1 - knee),
        "Shin" + side: lower * leg * knee * (1 - ankle),
        "Foot" + side: lower * leg * knee * ankle,
        "BodyRoot": lower * (1 - leg),
    }
    for joint, share in drape_groups(depth, h).items():
        values[joint] = fixed * (1 - torso) * drape * share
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
sculpt_hair(mesh, ivory_weights)
for vertex in mesh.data.vertices:
    influences = weights(vertex.co, ivory_weights[vertex.index])
    for joint, value in influences:
        groups[joint].add([vertex.index], value, "REPLACE")
    front = sum(value for joint, value in influences if joint.startswith("CoatFront"))
    back = sum(value for joint, value in influences if joint.startswith("CoatBack"))
    hem = 1-smooth(.24, .54, vertex.co.z)
    vertex.co.y += (.014+.019*hem)*(front-back)
    vertex.co *= HEIGHT
mesh.parent = rig
modifier = mesh.modifiers.new("Running rig", "ARMATURE")
modifier.object = rig

shader = next(n for n in mesh.data.materials[0].node_tree.nodes if n.type == "BSDF_PRINCIPLED")
for channel, value in (("Roughness", .89), ("Metallic", 0), ("Specular IOR Level", .30)):
    socket = shader.inputs[channel]
    for link in list(socket.links):
        shader.id_data.links.remove(link)
    socket.default_value = value
for node in shader.id_data.nodes:
    if node.type == "NORMAL_MAP":
        node.inputs["Strength"].default_value = .66

bpy.ops.object.select_all(action="DESELECT")
mesh.select_set(True)
bpy.context.view_layer.objects.active = mesh
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            view = area.spaces.active.region_3d
            view.view_location = (0, 0, .97)
            view.view_distance = 2.65
            view.view_rotation = Vector((.54, -2.5, .26)).to_track_quat("Z", "Y")
bpy.context.preferences.filepaths.save_version = 0
bpy.ops.wm.save_as_mainfile(filepath=str(ASSETS / "caminante-tripo-pulido.blend"), compress=True)
bpy.ops.wm.usd_export(filepath=str(ASSETS / (FILENAME + ".usdz")), export_armatures=True,
                     export_animation=False, export_materials=True, export_textures_mode="NEW")
