"""Build the original Coastal City asset kit with Blender 4.5 (Z up, metres)."""
import math
from pathlib import Path
import bpy

ROOT = Path(__file__).resolve().parents[2] / "assets/models"
PALETTE = dict(asphalt="334659", paint="FFE2A1", concrete="E1C6AA", joint="A68777",
               coral="EB7C64", cream="FFE2BC", teal="4BB7AE", glass="214D60",
               navy="1A3647", rubber="22242F", chrome="BFD3DD", trunk="956349",
               leaf="33795D", lime="70AD68", red="E75655", skin="B47656",
               white="FFF1DD", blue="466A9F", hair="422D34")


def material(key):
    existing = bpy.data.materials.get(key)
    if existing:
        return existing
    mat = bpy.data.materials.new(key)
    mat.use_nodes = True
    rgb = [int(PALETTE[key][i:i+2], 16) / 255 for i in (0, 2, 4)]
    linear = [x / 12.92 if x <= .04045 else ((x + .055) / 1.055) ** 2.4 for x in rgb]
    mat.diffuse_color = (*linear, 1)
    shader = mat.node_tree.nodes.get("Principled BSDF")
    shader.inputs["Base Color"].default_value = mat.diffuse_color
    shader.inputs["Roughness"].default_value = .28 if key == "glass" else .82
    return mat


def finish(obj, dimensions, color):
    obj.dimensions = dimensions
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    obj.data.materials.append(material(color))
    return obj


def box(x, y, z, w, d, h, color, name="Panel"):
    bpy.ops.mesh.primitive_cube_add(size=1, location=(x, y, z))
    obj = finish(bpy.context.object, (w, d, h), color)
    obj.name = name
    return obj


def cone(a, b, r1, r2, color, sides):
    from mathutils import Vector
    direction = Vector(b) - Vector(a)
    bpy.ops.mesh.primitive_cone_add(vertices=sides, radius1=r1, radius2=r2,
                                    depth=direction.length, location=(Vector(a) + Vector(b)) / 2)
    obj = bpy.context.object
    obj.rotation_euler = direction.to_track_quat('Z', 'Y').to_euler()
    obj.data.materials.append(material(color))


def collision(w, d, h, z):
    # Godot's collision-only variant of the -col importer suffix (never rendered).
    box(0, 0, z, w, d, h, "concrete", "Proxy-colonly")


def road(lod):
    box(0, 0, -.12, 8, 12, .24, "asphalt")
    for y in ((-4, 0, 4) if lod == 0 else (0,)):
        box(0, y, .008, .095, 1.9, .016, "paint")
    if lod < 2:
        for x in (-3.46, 3.46):
            box(x, 0, .006, .07, 12, .012, "cream")
    if lod == 0:
        collision(8, 12, .24, -.12)


def sidewalk(lod):
    box(0, 0, -.02, 3, 12, .28, "concrete")
    if lod < 2:
        box(-1.39, 0, .117, .21, 12, .09, "cream")
    if lod == 0:
        for y in range(-4, 5, 2):
            box(0, y, .121, 2.56, .025, .007, "joint")
        collision(3, 12, .28, -.02)


def building(lod, variant):
    w, d, h, wall, trim = [(7.8, 7, 8, "coral", "cream"),
                          (9, 6.6, 5.5, "cream", "teal"),
                          (7.4, 7.5, 12, "teal", "cream")][variant]
    box(0, 0, h / 2, w, d, h, wall)
    box(0, 0, h, w+.36, d+.28, .27, trim)
    if variant == 0:
        box(0, 0, h+.62, w*.45, d*.72, 1.05, trim)
        box(0, 0, h+1.19, w*.23, d*.55, .28, wall)
    elif variant == 1:
        box(0, -d/2-.52, 2.7, w+.20, 1.12, .19, trim)
    else:
        box(0, 0, h+.45, w*.76, d*.80, .7, "navy")
        box(0, -d/2-.07, h*.56, .58, .23, h*.86, trim)
    # Main street fronts are on the Blender -Y side.
    box(0, -d/2-.021, 1.04, w*.72, .078, 1.8, "glass")
    if lod < 2:
        floors = 4 if variant == 2 else (2 if variant == 0 else 1)
        for floor in range(floors):
            z = 3.65 + floor * (h-4.25) / max(1, floors-1)
            for x in (-w*.34, -w*.17, w*.17, w*.34):
                box(x, -d/2-.027, z, w*.112, .09, .91, "glass")
                if lod == 0:
                    box(x, -d/2-.092, z-.48, w*.136, .15, .1, trim)
            if lod == 0:
                for side in (-1, 1):
                    for y in (-d*.29, 0, d*.29):
                        box(side*(w/2+.02), y, z, .074, .81, .91, "glass")
        if lod == 0:
            for x in (-w*.36, -w*.14, w*.14, w*.36):
                box(x, -d/2-.075, 1.04, .12, .13, 1.98, trim)
            box(0, -d/2-.11, 2.03, w*.76, .2, .15, trim)
    else:
        box(0, -d/2-.024, (h+3.2)/2, w*.72, .085, h-3.45, "glass")
    if lod == 0:
        collision(w, d, h, h/2)


def palm(lod):
    sides = (10, 7, 5)[lod]
    cone((0, 0, 0), (.21, .12, 2.55), .24, .14, "trunk", sides)
    cone((.21, .12, 2.55), (.66, .20, 5.35), .14, .11, "trunk", sides)
    for i in range((9, 7, 5)[lod]):
        angle = i * math.tau / (9, 7, 5)[lod]
        c, s = math.cos(angle), math.sin(angle)
        origin = (.66, .20, 5.26)
        elbow = (.66 + c*1.07, .20 + s*1.07, 5.81 - (i%3)*.11)
        tip = (.66 + c*(2.22 + (i%2)*.25), .20 + s*(2.22 + (i%2)*.25), 4.75 + (i%3)*.15)
        verts = [origin, (elbow[0]-.41*s, elbow[1]+.41*c, elbow[2]-.2), elbow,
                 (elbow[0]+.41*s, elbow[1]-.41*c, elbow[2]-.2), tip]
        mesh = bpy.data.meshes.new("Frond")
        mesh.from_pydata(verts, [], [(0, 1, 2), (0, 2, 3), (1, 4, 2), (2, 4, 3),
                                    (2, 1, 0), (3, 2, 0), (2, 4, 1), (3, 4, 2)])
        mesh.update()
        uv = mesh.uv_layers.new()
        coords = [(.5, 0), (0, .5), (.5, .5), (1, .5), (.5, 1)]
        for loop in mesh.loops:
            uv.data[loop.index].uv = coords[loop.vertex_index]
        obj = bpy.data.objects.new("Frond", mesh)
        bpy.context.collection.objects.link(obj)
        obj.data.materials.append(material("leaf" if i % 3 else "lime"))
    if lod == 0:
        collision(.43, .43, 2.55, 1.275)


def car(lod):
    box(0, 0, .63, 1.76, 4.17, .52, "coral")
    box(0, .24, 1.10, 1.48, 1.93, .57, "glass")
    box(0, .24, 1.40, 1.52, 1.85, .14, "coral")
    for x in (-.86, .86):
        for y in (-1.24, 1.22):
            cone((x-.12, y, .34), (x+.12, y, .34), .34, .34, "rubber", (16, 10, 6)[lod])
            if lod == 0:
                end = x + math.copysign(.13, x)
                cone((end-.02, y, .34), (end+.02, y, .34), .17, .17, "chrome", 12)
    if lod < 2:
        for x in (-.56, .56):
            box(x, -2.095, .67, .39, .078, .19, "white")
            box(x, 2.095, .67, .37, .079, .17, "red")
        box(0, -2.095, .45, 1.76, .17, .11, "navy")
        box(0, 2.095, .45, 1.76, .17, .11, "navy")
    if lod == 0:
        collision(1.76, 4.17, 1.36, .77)


def person(lod):
    sides = (12, 8, 5)[lod]
    for x in (-.116, .116):
        cone((x, 0, .13), (x, 0, .93), .072, .096, "blue", sides)
        if lod < 2:
            box(x, -.057, .085, .16, .29, .15, "white")
    cone((0, 0, .86), (0, 0, 1.42), .21, .246, "paint", sides)
    cone((0, 0, 1.40), (0, 0, 1.72), .095, .115, "skin", sides)
    for side in (-1, 1):
        cone((side*.22, 0, 1.37), (side*.31, -.04, .95), .078, .054, "skin", sides)
    if lod < 2:
        cone((0, 0, 1.66), (0, 0, 1.78), .118, .083, "hair", sides)
    if lod == 0:
        collision(.52, .34, 1.77, .885)


def export(category, name, builder):
    folder = ROOT / category
    folder.mkdir(parents=True, exist_ok=True)
    for lod in range(3):
        bpy.ops.object.select_all(action='SELECT')
        bpy.ops.object.delete(use_global=False)
        builder(lod)
        # Batch same-material visual meshes; leave the collision proxy distinct.
        groups = {}
        for obj in bpy.context.scene.objects:
            if not obj.name.endswith('-colonly'):
                groups.setdefault(obj.data.materials[0].name, []).append(obj)
        for color, group in sorted(groups.items()):
            bpy.ops.object.select_all(action='DESELECT')
            for obj in group:
                obj.select_set(True)
            bpy.context.view_layer.objects.active = group[0]
            if len(group) > 1:
                bpy.ops.object.join()
            group[0].name = f"{name}_{color}"
        bpy.ops.export_scene.gltf(filepath=str(folder / f'{name}_lod{lod}.glb'),
                                  export_format='GLB', export_yup=True,
                                  export_image_format='WEBP')


if __name__ == '__main__':
    bpy.ops.wm.read_factory_settings(use_empty=True)
    for row in [('streets', 'road', road), ('streets', 'sidewalk', sidewalk),
                ('buildings', 'deco_hotel', lambda lod: building(lod, 0)),
                ('buildings', 'corner_market', lambda lod: building(lod, 1)),
                ('buildings', 'coastal_tower', lambda lod: building(lod, 2)),
                ('nature', 'palm', palm), ('vehicles', 'coupe', car),
                ('characters', 'pedestrian', person)]:
        export(*row)
