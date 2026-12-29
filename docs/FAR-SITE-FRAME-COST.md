# Far-site frame cost: the 100 s stalls at honey_behind and trunk_behind

Status: diagnosed 2026-12-29. No game change made. Read this before "fixing" the far sites.

## Symptom

Capturing a frame with the camera at `honey_behind` or `trunk_behind` never finished: a single
frame ran past 110 s (the first honey capture returned only after 60 s through `force_draw`, with a
corrupt readback). Every other camera site renders in under a second: `open_garden` 0.8 s,
`toy_behind` 7.9 s, `boss_frog` 11.9 s (all fx=0).

## What it is not

Measured at `trunk_behind`, each of these was hidden or disabled and the frame still never completed:

- all 74 MultiMeshInstance3D (2 684 instances)
- `_process` and `_physics_process` on all 69 scripted nodes
- shadows off, at 320x180 instead of 640x360
- the two largest terrain meshes (258x47x390 and 270x20x405)

Material count and mesh count are nearly identical at a fast site and a stalled one
(`open_garden`: 1 554 visible meshes / 252 materials; `trunk_behind`: 1 642 / 302), so this is not a
shader-compile storm and not instance count.

`RenderingServer.force_draw()` returns in under a second at these sites, but it returns before the
scene frame is produced - the readback is garbage. Do not use its timing as a frame time.

## What it is

At `trunk_behind` the whole cost sits in two meshes built by `ForestView` through
`TerrainMesh._band`: 490 vertices and **776 triangles each**, spanning x -115..77 and
z -105..-89.9, y 0.1..2.2, opaque, no NaN or out-of-range vertices. Hiding them (both are needed)
takes the frame from >110 s to 440 ms. At `honey_behind` the same holds for the long ground strips
of that site (hiding meshes whose largest AABB extent exceeds 50 units takes the frame to 372 ms).

These strips lie flat at y ~ 0.1-2.2 and the far-site cameras look along their plane, so the
triangles project into extremely long slivers. The software rasterizer (llvmpipe) walks those
slivers bin by bin and the frame explodes. On a real GPU 1 552 triangles are nothing.

**Conclusion: a software-rasterizer artifact, not a game performance bug.** Do not reshape the
terrain for it; a 100 s software frame is not evidence about the device frame.

## What was done instead

`tests/probe_all_sites.gd` builds the world once and captures one frame per site. With `HIDELONG=1`
it hides meshes whose largest AABB extent exceeds 50 units at capture time only, prints how many it
hid, and then renders. Measured at fx=1 (normal quality): `trunk_behind` 1 205 ms,
`honey_behind` 8 593 ms.

Caveat: at `honey_behind` the hidden strips are the ground itself, so that capture shows the props
over sky and is not representative. `trunk_behind` is usable.
