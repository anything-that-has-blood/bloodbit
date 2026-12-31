"""even.py IN.ply OUT.ply COUNT: the same closed surface with about COUNT triangles of nearly one size, smaller ones where it bends."""
import sys
import pymeshlab

old, new, count = sys.argv[1], sys.argv[2], int(sys.argv[3]); work = pymeshlab.MeshSet(verbose=False); work.load_new_mesh(old)
long = (work.get_geometric_measures()["surface_area"] / count * 4 / 3 ** .5) ** .5 * 1.2
# Few triangles first: the slow step costs as much as the surface has at its start.
if work.current_mesh().face_number() > count * 4: work.meshing_decimation_quadric_edge_collapse(targetfacenum=count * 4, preservenormal=True, preservetopology=True, optimalplacement=True)
work.meshing_isotropic_explicit_remeshing(iterations=6, adaptive=True, targetlen=pymeshlab.PureValue(long)); work.save_current_mesh(new); print("EVEN", work.current_mesh().face_number())
