import math
oak, iron, brass = worn("oak", 0x684026, .75, grain="x", spots=.35), worn("iron", 0x3a3e45, .5, .85, wear=.5), worn("brass", 0xa08038, .35, .9)
upright = worn("oak upright", 0x684026, .75, grain="z", spots=.35)
bent = worn("oak bent", 0x5c3821, .8, spots=.3)
oak_side = worn("oak side", 0x684026, .75, grain="y", spots=.35)
W, D, H, R = 1.0, .84, .46, .42

for row in range(3):
    z = .02 + (row + .5) * (H - .02) / 3
    for y in (-1, 1): box("Plank", (W - .08, .05, .144), (0, y * (D / 2 - .03), z), oak, bevel=.012, uneven=.003)
    for x in (-1, 1): box("Side", (.05, D - .08, .144), (x * (W / 2 - .03), 0, z), oak_side, bevel=.012, uneven=.003)
box("Floor", (W - .1, D - .1, .04), (0, 0, .06), oak)
for x in (-1, 1):
    for y in (-1, 1):
        box("Post", (.09, .09, H - .02), (x * (W / 2 - .035), y * (D / 2 - .035), H / 2), upright, bevel=.014)
        box("Shoe", (.16, .16, .11), (x * (W / 2 - .055), y * (D / 2 - .055), .055), iron, bevel=.012)
        box("Strap", (.1, .022, H - .1), (x * (W / 2 - .1), y * (D / 2 + .004), H / 2 + .04), iron, bevel=.006)
box("Rim", (W + .04, .03, .055), (0, -D / 2, H - .02), iron, bevel=.008); box("Rim", (W + .04, .03, .055), (0, D / 2, H - .02), iron, bevel=.008)
mirrored(lambda x: box("Rim", (.03, D + .03, .055), (x, 0, H - .02), iron, bevel=.008), W / 2 + .005)

lid = bpy.data.objects.new("Lid", None); scene.collection.objects.link(lid); lid.location = (0, D / 2, H + .01)
staves = 8
for i in range(staves):
    a = math.pi * (i + .5) / staves
    box("Stave", (W - .06, 2 * R * math.sin(math.pi / staves / 2) * .97, .045), (0, -math.cos(a) * (R - .02), H + .012 + math.sin(a) * (R - .02)), oak, turn=(90 - math.degrees(a), 0, 0), bevel=.012, uneven=.002, parent=lid)
arc = lambda r, n=16: [(-math.cos(math.pi * i / n) * r, H + .012 + math.sin(math.pi * i / n) * r) for i in range(n + 1)]
mirrored(lambda x: tube("Arch", arc(R - .035), [(-.03, -.035), (.03, -.035), (.03, .045), (-.03, .045)], (x, 0, 0), bent, bevel=.01, parent=lid), W / 2 - .025)
for x in (-1, 1):
    slab("Gable", arc(R - .05), .03, (x * (W / 2 - .055), 0, 0), oak_side, parent=lid)
    for row in range(3):
        z = row * .12 + .06; half = math.sqrt(max((R - .05) ** 2 - (z + .03) ** 2, .01))
        box("Gable", (.03, 2 * half, .115), (x * (W / 2 - .045), 0, H + .012 + z), oak_side, bevel=.008, parent=lid)
    tube("Band", arc(R + .012), [(-.055, -.02), (.055, -.02), (.055, .012), (-.055, .012)], (x * (W / 2 - .15), 0, 0), iron, bevel=.005, parent=lid)
    for i in range(1, 8, 1):
        a = math.pi * i / 8
        turned("Rivet", [(.018, 0), (.016, .008), (.009, .013)], (x * (W / 2 - .15), -math.cos(a) * (R + .022), H + .012 + math.sin(a) * (R + .022)), iron, turn=(90 - math.degrees(a), 0, 0), sides=10, parent=lid)
    for y in (-1, 1):
        for z in (.055, .2, .36): turned("Rivet", [(.018, 0), (.016, .008), (.009, .013)], (x * (W / 2 - .1), y * (D / 2 + (.026 if z < .1 else .015)), z), iron, turn=(90 * -y, 0, 0) if y > 0 else (90, 0, 0), sides=10)

box("Lock", (.24, .03, .19), (0, -D / 2 - .025, H - .11), brass, bevel=.012)
turned("Lock foot", [(.12, 0), (.12, .03)], (0, -D / 2 - .004, H - .2), brass, turn=(90, 0, 0), sides=24, bevel=.008)
box("Keyhole", (.022, .01, .06), (0, -D / 2 - .042, H - .17), worn("hole", 0x0a0806, .9), bevel=.004)
box("Hasp", (.12, .03, .2), (0, -D / 2 - .035, H + .03), brass, turn=(-3, 0, 0), bevel=.014, parent=lid)
box("Hasp foot", (.17, .03, .07), (0, -D / 2 - .012, H + .1), brass, turn=(-12, 0, 0), bevel=.01, parent=lid)
