"""Convert one geometry-only OBJ to binary glTF."""
import sys
import bpy

source, destination = sys.argv[sys.argv.index('--') + 1:]
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.wm.obj_import(filepath=source)
if not any(obj.type == 'MESH' for obj in bpy.context.scene.objects):
    raise RuntimeError('No mesh found in OBJ.')
bpy.ops.export_scene.gltf(filepath=destination, export_format='GLB', export_image_format='WEBP')
