"""The three calls that o_voxel needs from a rasterizer, on the GPU with plain torch (nvdiffrast itself is not free for commercial work)."""
import torch


class RasterizeCudaContext:
    pass


def rasterize(ctx, pos, tri, resolution):
    H, W = resolution; at = (pos[0, :, :2] + 1) / 2 * torch.tensor([W, H], device=pos.device) - .5
    a, b, c = (at[tri[:, k].long()] for k in range(3)); corners = torch.stack([a, b, c], 1)
    low = corners.amin(1).ceil().clamp(min=0).long(); high = torch.minimum(corners.amax(1).floor().long(), torch.tensor([W - 1, H - 1], device=pos.device))
    size = (high - low + 1).clamp(min=0); many = size.prod(1); area = (b - a)[:, 0] * (c - a)[:, 1] - (b - a)[:, 1] * (c - a)[:, 0]
    many[area.abs() < 1e-12] = 0; rast = torch.zeros(H * W, 4, device=pos.device); start = many.cumsum(0); first = 0
    while first < len(tri):
        done = int(start[first - 1]) if first else 0; last = max(first + 1, int(torch.searchsorted(start, done + 8_000_000, right=True)))
        n = many[first:last]; ids = torch.repeat_interleave(torch.arange(first, last, device=pos.device), n)
        if len(ids):
            k = torch.arange(len(ids), device=pos.device) - torch.repeat_interleave(n.cumsum(0) - n, n); wide = size[ids, 0]
            x, y = low[ids, 0] + k % wide, low[ids, 1] + k // wide; p = torch.stack([x, y], 1).float()
            cross = lambda s, e: (e - s)[:, 0] * (p - s)[:, 1] - (e - s)[:, 1] * (p - s)[:, 0]
            u, v = cross(b[ids], c[ids]) / area[ids], cross(c[ids], a[ids]) / area[ids]; inside = (u >= -1e-6) & (v >= -1e-6) & (u + v <= 1 + 1e-6)
            rast[(y * W + x)[inside]] = torch.stack([u, v, torch.zeros_like(u), ids.float() + 1], 1)[inside]
        first = last
    return rast.view(1, H, W, 4), None


def interpolate(attr, rast, tri):
    ids = rast[..., 3].long() - 1; u, v = rast[..., 0:1], rast[..., 1:2]; three = tri[ids.clamp(min=0)].long(); a = attr[0]
    return (u * a[three[..., 0]] + v * a[three[..., 1]] + (1 - u - v) * a[three[..., 2]]) * (ids >= 0)[..., None], None
