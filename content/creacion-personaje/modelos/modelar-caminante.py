"""Build the editable Caminante and export his articulated pieces for the valley."""

from math import cos, exp, pi, sin
from pathlib import Path
import sys

import bpy
from mathutils import Vector


OUTPUT = Path(__file__).resolve().parent
sys.dont_write_bytecode = True
sys.path.insert(0, str(OUTPUT))
from caminante_anatomia import build_body


def blend(a, b, t):
    return a + (b - a) * t


def blender_point(game_point):
    x, height, back = game_point
    return (x, -back, height)


def material(name, rgb, weave=False):
    finish = bpy.data.materials.new(name)
    finish.diffuse_color = (*rgb, 1)
    finish.use_nodes = True
    shader = finish.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = (*rgb, 1)
    shader.inputs["Roughness"].default_value = 0.83
    if weave:
        noise = finish.node_tree.nodes.new("ShaderNodeTexNoise")
        noise.inputs["Scale"].default_value = 165
        noise.inputs["Detail"].default_value = 2
        bump = finish.node_tree.nodes.new("ShaderNodeBump")
        bump.inputs["Strength"].default_value = 0.22
        bump.inputs["Distance"].default_value = 0.018
        finish.node_tree.links.new(noise.outputs["Fac"], bump.inputs["Height"])
        finish.node_tree.links.new(bump.outputs["Normal"], shader.inputs["Normal"])
    return finish


def group(name, location=(0, 0, 0)):
    obj = bpy.data.objects.new(name, None)
    bpy.context.collection.objects.link(obj)
    obj.location = blender_point(location)
    return obj


def surface(name, parent, finish, point, width, length, thickness=0):
    verts = [blender_point(point(i / width, j / length))
             for j in range(length + 1) for i in range(width + 1)]
    quads = []
    for j in range(length):
        for i in range(width):
            a = j * (width + 1) + i
            d = a + width + 1
            quads.append((a, d, d + 1, a + 1))
    mesh = bpy.data.meshes.new(name)
    mesh.from_pydata(verts, [], quads)
    mesh.update()
    obj = bpy.data.objects.new(name, mesh)
    bpy.context.collection.objects.link(obj)
    obj.parent = parent
    obj.data.materials.append(finish)
    uv = mesh.uv_layers.new()
    for face in mesh.polygons:
        face.use_smooth = True
        for loop_index in face.loop_indices:
            j, i = divmod(mesh.loops[loop_index].vertex_index, width + 1)
            uv.data[loop_index].uv = (i / width, j / length)
    if thickness:
        solid = obj.modifiers.new("Grosor de la tela", "SOLIDIFY")
        solid.thickness = thickness
        solid.offset = -0.4
    return obj


def hem(name, parent, finish, point, start, end, width=0.004):
    def lip(u, v):
        x, y, z = point(u, blend(start, end, v))
        return x, y, z + width

    surface(name, parent, finish, lip, 56, 3, 0.002)


def mantle(u, v, outer):
    # From the front of the right shoulder, across the back, to the left scapula.
    angle = blend(-0.50, 2.64, u)
    right = max(0, cos(angle))
    left = max(0, -cos(angle))
    edge = 1.27 + 0.13 * right - 0.13 * left - 0.025 * sin(pi * u)
    y = blend(1.551 - 0.028 * right - 0.115 * left, edge, v)
    if outer:
        y += 0.062 * v + 0.018
    shoulder = exp(-((u - 0.22) / 0.34) ** 2)
    x = cos(angle) * blend(0.144 + 0.205 * shoulder, 0.249 + 0.162 * right, v)
    z = sin(angle) * blend(0.162 + 0.04 * shoulder, 0.239 + 0.018 * right + 0.044 * left, v)
    fullness = sin(pi * v) * (0.016 + 0.018 * shoulder)
    pleat = (0.010 * sin(14.5 * u + 3.1 * v) + 0.006 * sin(31 * u - 0.6 * v)) * (0.3 + 0.7 * v)
    z += sin(angle) * (fullness + pleat)
    if outer:
        z += 0.015 * sin(angle)
    return x, y, z


def skirt(u, v, waist, tip, folds, lift):
    x = blend(blend(waist[0][0], waist[1][0], u), blend(tip[0][0], tip[1][0], u), v)
    y = blend(blend(waist[0][1], waist[1][1], u), blend(tip[0][1], tip[1][1], u), v)
    z = blend(blend(waist[0][2], waist[1][2], u), blend(tip[0][2], tip[1][2], u), v)
    y += sin(pi * u) * v ** 2 * lift
    x += sin(pi * v) * (0.018 + 0.035 * u)
    for ridge, amplitude in folds:
        position = ridge + 0.082 * v ** 1.5
        z += amplitude * exp(-((u - position) / 0.068) ** 2) * sin(v * 2.24)
        z -= 0.26 * amplitude * exp(-((u - position - 0.083) / 0.06) ** 2) * v
    return x, y, z


def collar(u, v):
    angle = 2 * pi * u
    return (cos(angle) * blend(0.141, 0.112, v),
            blend(1.466, 1.579 + 0.025 * sin(angle), v),
            sin(angle) * blend(0.131, 0.112, v) + 0.007 * sin(angle * 3 + v * pi))


def rear_bodice(u, v):
    angle = blend(-0.14, pi + 0.14, u)
    width = blend(0.283, 0.218, v)
    depth = blend(0.205, 0.176, v)
    gather = 0.013 * cos(u * 21.6 - v * 4.3) * sin(pi * v) + 0.007 * sin(u * 9 + v * 12)
    return cos(angle) * width, blend(1.43, 0.973, v), sin(angle) * (depth + gather)


bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.context.preferences.filepaths.save_version = 0
charcoal = material("Charcoal", (0.043, 0.041, 0.052), True)
ivory = material("Ivory", (0.77, 0.69, 0.54), True)
edge = material("Thread", (0.43, 0.34, 0.24))
lumen = material("Lumen", (0.73, 0.54, 0.94))
shader = lumen.node_tree.nodes.get("Principled BSDF")
shader.inputs["Emission Color"].default_value = (0.52, 0.22, 0.84, 1)
shader.inputs["Emission Strength"].default_value = 0.45

upper = group("Upper_coat")
tails = group("Moving_tails", (0, 0.958, 0))
surface("Espalda_entallada", upper, charcoal, rear_bodice, 58, 44, 0.005)
surface("Cuello_alto", upper, charcoal, collar, 72, 16, 0.008)
hem("Remate_del_cuello", upper, edge, collar, 0.91, 0.95, 0.002)
for outer in (False, True):
    panel = lambda u, v: mantle(u, v, outer)
    name = "Sobrecapa_exterior" if outer else "Sobrecapa_interior"
    surface(name, upper, ivory, panel, 68, 42, 0.008)
    hem(name + "_costura", upper, lumen if outer else edge, panel, 0.906, 0.944)

panels = [
    ("Faldon_izquierdo", charcoal, edge, ((-0.221, 0.03, 0.132), (0.04, 0.043, 0.172)),
     ((-0.30, -0.53, 0.33), (-0.094, -0.675, 0.31)), ((0.30, 0.025), (0.69, 0.030)), 0.035),
    ("Faldon_derecho", charcoal, edge, ((0.007, 0.039, 0.168), (0.213, 0.038, 0.123)),
     ((0.011, -0.533, 0.318), (0.256, -0.595, 0.24)), ((0.27, 0.018), (0.72, 0.025)), 0.022),
    ("Pano_marfil_largo", ivory, edge, ((-0.105, 0.018, 0.182), (0.187, 0.017, 0.181)),
     ((-0.325, -0.565, 0.401), (-0.151, -0.642, 0.394)), ((0.22, 0.034), (0.65, 0.026)), 0.017),
    ("Pano_marfil_corto", ivory, edge, ((0.071, -0.005, 0.192), (0.219, 0.001, 0.159)),
     ((-0.119, -0.372, 0.385), (0.002, -0.461, 0.332)), ((0.21, 0.021), (0.66, 0.019)), 0.014),
]
for name, finish, thread, waist, tip, pleats, lift in panels:
    panel = lambda u, v: skirt(u, v, waist, tip, pleats, lift)
    surface(name, tails, finish, panel, 58, 60, 0.007)
    hem(name + "_costura", tails, thread, panel, 0.956, 0.972)

build_body(surface,group,{
    "Charcoal": charcoal, "Thread": edge,
    "Pants": material("Pants",(.058,.055,.064),True),
    "Leather": material("Leather",(.034,.028,.029),True),
    "BootTrim": material("BootTrim",(.075,.060,.050)),
    "Metal": material("Metal",(.24,.20,.16)),
    "Dark": material("Dark",(.016,.013,.012)),
    "Skin": material("Skin",(.49,.263,.155)),
    "SkinWarm": material("SkinWarm",(.42,.175,.115)),
    "SkinShade": material("SkinShade",(.20,.075,.043)),
    "Eye": material("Eye",(.63,.58,.49)),
    "Iris": material("Iris",(.18,.097,.046)),
    "Hair": material("Hair",(.046,.028,.021)),
    "HairBrown": material("HairBrown",(.063,.038,.024)),
    "HairLit": material("HairLit",(.097,.058,.036)),
})
bpy.ops.object.select_all(action="SELECT")
bpy.context.view_layer.objects.active = upper
bpy.ops.wm.usd_export(filepath=str(OUTPUT / "caminante-del-umbral.usdc"), selected_objects_only=True,
                     export_materials=True, use_instancing=False)

bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.objects.active = upper
upper.select_set(True)
for screen in bpy.data.screens:
    for area in screen.areas:
        if area.type == "VIEW_3D":
            view = area.spaces.active.region_3d
            view.view_location = (0, 0, 1.00)
            view.view_distance = 2.85
            view.view_rotation = Vector((1.3, 2.5, 0.54)).to_track_quat("Z", "Y")
            area.spaces.active.shading.color_type = "MATERIAL"
bpy.ops.wm.save_as_mainfile(filepath=str(OUTPUT / "caminante-del-umbral.blend"))
