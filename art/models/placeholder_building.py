"""Builds assets/models/placeholder_building.glb. Run: python art/models/placeholder_building.py"""

from pathlib import Path

import bpy

OUTPUT = Path(__file__).resolve().parents[2] / "assets/models/placeholder_building.glb"

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.mesh.primitive_cube_add(size=1, location=(0, 0, 1.5))
building = bpy.context.object
building.name = "PlaceholderBuilding"
building.scale = (1, 1, 3)
bpy.ops.object.transform_apply(scale=True)

material = bpy.data.materials.new("Placeholder")
material.use_nodes = True
shader = material.node_tree.nodes["Principled BSDF"]
shader.inputs["Base Color"].default_value = (0.45, 0.5, 0.56, 1)
building.data.materials.append(material)

bpy.ops.export_scene.gltf(filepath=str(OUTPUT), export_format="GLB")
