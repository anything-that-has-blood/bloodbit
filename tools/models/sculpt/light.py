"""light.py FOLDER TRIANGLES SIDE: 3d/fine.glb with 1.5 million triangles for the eyes of the painter, as 3d/dense.glb, and with so many TRIANGLES for the game, each with its place in a picture of SIDE dots, as 3d/light.glb."""
import os, sys, numpy as np, pymeshlab, trimesh; from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components; from server import Comfy, Graph; from skin import patch
work, faces, side = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])


def closed(v, f, width):
    """Each small hole gets a corner in its middle and a triangle for each edge."""
    v, back = np.unique(v, axis=0, return_inverse=True); f = back.reshape(-1)[f]; f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 2] != f[:, 0])]; n = len(v); e = np.concatenate([f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]); low, high = e.min(1), e.max(1)
    _, first, count = np.unique(low * n + high, return_index=True, return_counts=True); e = e[first[count == 1]]
    _, group = connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(n, n))); _, group = np.unique(group[e[:, 0]], return_inverse=True); size = np.bincount(group); middle = np.stack([np.bincount(group, v[e[:, 0], k] + v[e[:, 1], k]) for k in range(3)], 1) / 2 / size[:, None]
    far = np.zeros(len(size)); np.maximum.at(far, group, np.linalg.norm(v[e[:, 0]] - middle[group], axis=1)); small = (far * 2 < width * np.ptp(v, axis=0).max()) & (size > 2); on = small[group]
    print(f"{small.sum()} of {len(size)} holes closed", flush=True); return np.concatenate([v, middle]), np.concatenate([f, np.stack([e[on, 1], e[on, 0], n + group[on]], 1)])


def save(name):
    v, f = s.current_mesh().vertex_matrix(), s.current_mesh().face_matrix()
    if skin: v, f = np.concatenate([v, skin[0]]), np.concatenate([f, skin[1] + len(v)])
    trimesh.Trimesh(v, f, process=False).export(f"{work}/new.glb"); os.replace(f"{work}/new.glb", f"{work}/3d/{name}.glb")


if not os.path.exists(f"{work}/3d/dense.glb"):
    g = Graph(); g.add("SaveGLB", mesh=g.add("DecimateMesh", mesh=g.model("fine")(), target_face_count=1500000, placement_mode="midpoint")(), filename_prefix="dense")
    with Comfy(work) as c: c.run(g, 3300); c.keep("dense", "3d/dense.glb")

m = trimesh.load(f"{work}/3d/dense.glb", force="mesh", process=False); v, f = closed(np.asarray(m.vertices, np.float64), np.asarray(m.faces, np.int64), .03); skin = patch(f"{work}/3d/coarse.glb", v, f)
if skin: trimesh.Trimesh(*skin, process=False).export(f"{work}/3d/skin.glb")
s = pymeshlab.MeshSet(); s.add_mesh(pymeshlab.Mesh(v, f)); s.meshing_remove_unreferenced_vertices(); save("dense")
# The program that made `dense` loses the form of roofs and beams with fewer triangles than that.
s.meshing_decimation_quadric_edge_collapse(targetfacenum=faces, qualitythr=.3, preservenormal=True, optimalplacement=True, autoclean=True); s.meshing_remove_connected_component_by_face_number(mincomponentsize=20); s.meshing_remove_unreferenced_vertices()
save("few")

g = Graph(); g.add("SaveGLB", mesh=g.add("UnwrapMesh", mesh=g.model("few")(), segmenter="pec", resolution=side, padding=4, weld_distance=0.0)(), filename_prefix="light")
with Comfy(work) as c: c.run(g, 1800); c.keep("light", "3d/light.glb")
