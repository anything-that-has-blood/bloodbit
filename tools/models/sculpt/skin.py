"""Mends thin skin, such as a wing, that the fine shape tore and the coarse one still has."""
import numpy as np, open3d as o3d, trimesh; from scipy.sparse import coo_matrix, diags; from scipy.sparse.csgraph import connected_components; from scipy.spatial import cKDTree; T = o3d.core.Tensor


def scene_of(v, f):
    s = o3d.t.geometry.RaycastingScene(nthreads=8); s.add_triangles(T(v.astype(np.float32)), T(f.astype(np.uint32))); return s


def torn(v, n, solid, fine, size):
    """The corners of thin skin in the coarse shape where the fine one has nothing, but has skin all round. A gap between two window bars has none, so it stays open."""
    look = lambda scene, o, d: scene.cast_rays(T(np.c_[o, d].astype(np.float32))); depth = look(solid, v - n * size * 1e-3, -n)["t_hit"].numpy() / size; thin = np.where(depth < .015)[0]; m = n[thin]; q = v[thin] - m * (depth[thin] * size / 2)[:, None]
    free = look(fine, q + m * size * .012, -m)["t_hit"].numpy() > .024 * size; thin, q, m = thin[free], q[free], m[free]; a = np.cross(m, np.where(np.abs(m[:, :1]) < .7, [[1., 0, 0]], [[0, 1., 0]])); a /= np.linalg.norm(a, axis=1)[:, None]; b = np.cross(m, a); closed, round_ = np.zeros(len(q), int), np.zeros(len(q), int)
    for turn in np.arange(16) * np.pi / 8:
        r = np.cos(turn) * a + np.sin(turn) * b; edge = np.min([look(fine, q + m * size * e, r)["t_hit"].numpy() / size for e in (-.004, 0, .004)], 0); good = edge < .05; closed += good
        for more in (.006, .015):
            o = q + r * (np.minimum(edge, .05) + more)[:, None] * size; up, down = (look(fine, o + side * m * size * .012, -side * m) for side in (1, -1)); thick = .024 - (up["t_hit"].numpy() + down["t_hit"].numpy()) / size
            good &= np.isfinite(thick) & (thick < .014) & (thick > -.001) & (np.abs((up["primitive_normals"].numpy() * m).sum(1)) > .8)
        round_ += good
    thin = thin[(closed >= 15) & (round_ >= 11)]
    if not len(thin): return thin
    _, part = connected_components(cKDTree(v[thin]).sparse_distance_matrix(cKDTree(v[thin]), .004 * size)); wide = np.array([np.ptp(v[thin[part == k]], axis=0).max() for k in range(part.max() + 1)]); return thin[(wide > .007 * size)[part]]


def patch(coarse, v, f):
    """The skin that is missing in the shape `v`, `f`, cut out of the coarse one and laid just under the edges of the hole; None when nothing is torn."""
    m = trimesh.load(coarse, force="mesh", process=False); m.merge_vertices(); c, n, cf = np.asarray(m.vertices), np.asarray(m.vertex_normals), np.asarray(m.faces); size = np.ptp(v, axis=0).max(); fine = scene_of(v, f); solid = scene_of(c, cf); found = torn(c, n, solid, fine, size)
    if not len(found): return None
    depth = np.minimum(solid.cast_rays(T(np.c_[c - n * size * 1e-3, -n].astype(np.float32)))["t_hit"].numpy(), .02 * size)
    some = np.where(cKDTree(c[found]).query(c, distance_upper_bound=.014 * size)[0] < np.inf)[0]; p, m = c[some], n[some]; near = fine.compute_closest_points(T(p.astype(np.float32))); spot = near["points"].numpy(); there = (np.linalg.norm(spot - p, axis=1) < .008 * size) & ((near["primitive_normals"].numpy() * m).sum(1) > .7)
    move = np.zeros_like(p); move[there] = (spot - p - m * size * 5e-4)[there]; far, who = cKDTree(np.c_[p[there], m[there] * size * .05]).query(np.c_[p[~there], m[~there] * size * .05], k=min(24, there.sum())); w = 1 / (far + 1e-4 * size) ** 2; move[~there] = (move[there][who] * w[..., None]).sum(1) / w.sum(1)[:, None]
    own = np.full(len(c), -1); own[some] = np.arange(len(some)); e = own[cf]; e = e[(e >= 0).all(1)]; e = np.concatenate([e[:, [0, 1]], e[:, [1, 2]], e[:, [2, 0]]]); e = np.concatenate([e, e[:, ::-1], np.repeat(np.arange(len(p))[:, None], 2, 1)]); even = coo_matrix((np.ones(len(e)), e.T), shape=(len(p),) * 2).tocsr(); even.data[:] = 1; even = diags(1 / np.asarray(even.sum(1)).ravel()) @ even
    for _ in range(12): move = even @ move
    p = p + move
    other = cKDTree(np.c_[c[some], m * size * .05]).query(np.c_[c[some] - m * depth[some][:, None], -m * size * .05])[1]
    for _ in range(8): p[~there] = (even @ p)[~there]; p += m * np.maximum(.0025 * size - ((p - p[other]) * m).sum(1), 0)[:, None] / 2 * ~there[:, None]  # The two sides of the skin stay apart.
    keep = np.zeros(len(c), bool); keep[some[cKDTree(p[~there]).query(p, distance_upper_bound=.004 * size)[0] < np.inf]] = True; c[some] = p; cf = cf[keep[cf].all(1)]; used, cf = np.unique(cf, return_inverse=True); print(f"{len(found)} corners of torn skin, mended with {len(cf.reshape(-1, 3))} triangles", flush=True); return c[used], cf.reshape(-1, 3)
