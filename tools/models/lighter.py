"""Makes a model lighter for a game: fewer triangles and smaller pictures. Bones and weights stay.
  blender -b --factory-startup --python-exit-code 1 -P tools/models/lighter.py -- heavy.glb light.glb --triangles 300000 [--picture 2048] [--rest 1024]
`--picture` is for the colours, `--rest` for roughness, metal and relief, which nobody misses."""
import argparse, os, sys
import bpy, bmesh

args = argparse.ArgumentParser(); args.add_argument("old"); args.add_argument("new"); args.add_argument("--triangles", type=int, required=True); args.add_argument("--picture", type=int, default=2048); args.add_argument("--rest", type=int, default=1024)
args = args.parse_args(sys.argv[sys.argv.index("--") + 1:]); bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.path.abspath(args.old)); shapes = [o for o in bpy.context.scene.objects if o.type == "MESH" and o.users_collection and not o.hide_render and o.data.polygons and o.data.materials]
colours = {n.inputs["Base Color"].links[0].from_node.image for m in bpy.data.materials if m.use_nodes for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED" and n.inputs["Base Color"].links and n.inputs["Base Color"].links[0].from_node.type == "TEX_IMAGE"}
for picture in bpy.data.images:
    most = args.picture if picture in colours else args.rest
    if picture.size[0] > most: picture.scale(most, most * picture.size[1] // picture.size[0]); picture.pack()
for one in shapes:
    # A seam in the pictures is no edge of the skin: without this it would open.
    mesh = bmesh.new(); mesh.from_mesh(one.data); bmesh.ops.remove_doubles(mesh, verts=mesh.verts, dist=1e-6); mesh.to_mesh(one.data); mesh.free()
many = sum(len(o.data.polygons) for o in shapes)
for one in shapes:
    if many <= args.triangles: break
    less = one.modifiers.new("less", "DECIMATE"); less.ratio = args.triangles / many; less.use_collapse_triangulate = True; bpy.context.view_layer.objects.active = one; bpy.ops.object.modifier_move_to_index(modifier="less", index=0); bpy.ops.object.modifier_apply(modifier="less")
bpy.ops.object.select_all(action="SELECT"); bpy.ops.export_scene.gltf(filepath=os.path.abspath(args.new), export_format="GLB", use_selection=True, export_animations=False); print("LIGHTER", args.new, many, "to", sum(len(o.data.polygons) for o in shapes), "triangles")
