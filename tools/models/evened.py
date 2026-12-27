"""Gives a generated mesh a clean surface: one closed skin of even triangles, and the colours, roughness, metal and relief of the old one baked on it. Elbows, shoulders and fingers bend far better after it.
  blender -b --factory-startup --python-exit-code 1 -P tools/models/evened.py -- mole.glb mole-even.glb [--triangles 20000] [--fine 400] [--picture 1024]
`--fine` is how many cells the height gets for the closed skin: more keeps thin gaps, such as those between fingers. docs/rigging.md tells when to use it."""
import argparse, os, subprocess, sys, tempfile
import bpy, bmesh
from mathutils import Vector
from mathutils.bvhtree import BVHTree

args = argparse.ArgumentParser(); args.add_argument("old"); args.add_argument("new"); args.add_argument("--triangles", type=int, default=20000); args.add_argument("--fine", type=int, default=400); args.add_argument("--picture", type=int, default=1024)
args.add_argument("--python", default=os.path.join(os.environ.get("BLOODBIT_MODELS", os.path.expanduser("~/.cache/bloodbit/models")), "shapes/venv/bin/python"))
args = args.parse_args(sys.argv[sys.argv.index("--") + 1:]); bpy.ops.wm.read_factory_settings(use_empty=True); scene = bpy.context.scene
bpy.ops.import_scene.gltf(filepath=os.path.abspath(args.old)); parts = [o for o in scene.objects if o.type == "MESH"]


def only(*things):
    bpy.ops.object.select_all(action="DESELECT")
    for thing in things: thing.select_set(True)
    bpy.context.view_layer.objects.active = things[-1]


def tried(thing, kind, **how):
    made = thing.modifiers.new(kind, kind)
    for name, value in how.items(): setattr(made, name, value)
    only(thing); bpy.ops.object.modifier_apply(modifier=made.name)


only(*parts)
if len(parts) > 1: bpy.ops.object.join()
old = bpy.context.view_layer.objects.active; bpy.ops.object.parent_clear(type="CLEAR_KEEP_TRANSFORM"); bpy.ops.object.transform_apply(); high = old.dimensions.z


only(old); bpy.ops.object.duplicate(); new = bpy.context.view_layer.objects.active; new.name = "body"; new.data.materials.clear()
b = bmesh.new(); b.from_mesh(new.data); bmesh.ops.remove_doubles(b, verts=b.verts, dist=high * 1e-5); bmesh.ops.holes_fill(b, edges=[e for e in b.edges if e.is_boundary], sides=0); b.to_mesh(new.data); b.free()
tried(new, "REMESH", mode="VOXEL", voxel_size=high / args.fine)
b = bmesh.new(); b.from_mesh(new.data); left, islands = set(b.verts), []
while left:
    island, edge = [], [left.pop()]
    while edge:
        v = edge.pop(); island.append(v)
        for e in v.link_edges:
            w = e.other_vert(v)
            if w in left: left.discard(w); edge.append(w)
    islands.append(island)
most = max(map(len, islands))


main = next(island for island in islands if len(island) == most); hull = BVHTree.FromPolygons([v.co.copy() for v in main], [[at[v] for v in f.verts] for at in [{v: k for k, v in enumerate(main)}] for f in {f for v in main for f in v.link_faces}])


def inside(island):
    """A loose bit such as a lamp stays, a wall inside of the body goes: a line out of it meets the body an odd number of times."""
    place, way, many = island[0].co.copy(), Vector((.31, .87, .38)).normalized(), 0
    while (met := hull.ray_cast(place, way))[0] is not None: many += 1; place = met[0] + way * high * 1e-4
    return many % 2 == 1


kept = [island for island in islands if island is main or len(island) > most * .001 and not inside(island)]
bmesh.ops.delete(b, geom=[v for island in islands if not any(island is one for one in kept) for v in island], context="VERTS"); b.to_mesh(new.data); b.free()
tried(new, "SMOOTH", factor=.5, iterations=2)
with tempfile.TemporaryDirectory(dir=os.path.dirname(os.path.abspath(args.new))) as room:
    only(new); bpy.ops.wm.ply_export(filepath=f"{room}/skin.ply", export_selected_objects=True, export_triangulated_mesh=True, export_normals=False, export_uv=False, forward_axis="Y", up_axis="Z"); bpy.data.objects.remove(new)
    subprocess.run([args.python, "-I", os.path.join(os.path.dirname(os.path.abspath(__file__)), "shapes", "even.py"), f"{room}/skin.ply", f"{room}/even.ply", str(args.triangles)], check=True)
    bpy.ops.wm.ply_import(filepath=f"{room}/even.ply", forward_axis="Y", up_axis="Z"); new = bpy.context.view_layer.objects.active; new.name = "body"
tried(new, "SHRINKWRAP", target=old, wrap_method="NEAREST_SURFACEPOINT"); tried(new, "CORRECTIVE_SMOOTH", factor=.25, iterations=2, use_only_smooth=True)
for face in new.data.polygons: face.use_smooth = True
only(new); bpy.ops.object.mode_set(mode="EDIT"); bpy.ops.mesh.select_all(action="SELECT"); bpy.ops.uv.smart_project(angle_limit=1.15, island_margin=.004); bpy.ops.object.mode_set(mode="OBJECT")

scene.render.engine = "CYCLES"; scene.cycles.samples = 1; bake = scene.render.bake; bake.use_selected_to_active = True; bake.cage_extrusion = high * .015; bake.max_ray_distance = 0; bake.margin = 8
made = bpy.data.materials.new("skin"); made.use_nodes = True; new.data.materials.append(made); tree = made.node_tree; skin = tree.nodes["Principled BSDF"]; link = tree.links.new; pictures = {}
for what in ("colour", "surface", "relief"):
    picture = pictures[what] = bpy.data.images.new(what, args.picture, args.picture); picture.colorspace_settings.name = "sRGB" if what == "colour" else "Non-Color"
    to = tree.nodes.new("ShaderNodeTexImage"); to.image = picture; tree.nodes.active = to
    for slot in old.material_slots:
        own = slot.material.node_tree; paint = next(n for n in own.nodes if n.type == "BSDF_PRINCIPLED"); end = next(n for n in own.nodes if n.type == "OUTPUT_MATERIAL")
        if what == "relief": own.links.new(paint.outputs[0], end.inputs[0]); continue
        glow = own.nodes.new("ShaderNodeEmission"); own.links.new(glow.outputs[0], end.inputs[0]); asked = paint.inputs["Base Color" if what == "colour" else "Roughness"]
        if not asked.is_linked: value = asked.default_value; glow.inputs[0].default_value = value if what == "colour" else (1, value, 0, 1); continue
        source = asked.links[0].from_node
        while what == "surface" and source.type != "TEX_IMAGE": source = next(i for i in source.inputs if i.is_linked).links[0].from_node
        own.links.new(source.outputs[0] if what == "surface" else asked.links[0].from_socket, glow.inputs[0])
    only(old, new); bpy.ops.object.bake(type="NORMAL" if what == "relief" else "EMIT")
    if what == "colour": link(to.outputs[0], skin.inputs["Base Color"])
    elif what == "surface": apart = tree.nodes.new("ShaderNodeSeparateColor"); link(to.outputs[0], apart.inputs[0]); link(apart.outputs[1], skin.inputs["Roughness"]); link(apart.outputs[2], skin.inputs["Metallic"])
    else: bend = tree.nodes.new("ShaderNodeNormalMap"); link(to.outputs[0], bend.inputs["Color"]); link(bend.outputs[0], skin.inputs["Normal"])
only(new); bpy.ops.export_scene.gltf(filepath=os.path.abspath(args.new), export_format="GLB", use_selection=True)
print("EVENED", args.new, len(new.data.polygons), "faces")
