# assets/creatures — sourced animated creatures

Third-party creatures live here. The project's own Blender-built creatures stay in
`assets/models/creatures/`; nothing in this folder replaces them.

## rhinoceros_beetle.glb

| | |
|---|---|
| Source file | https://vinish-models.pages.dev/insects/rhinoceros-beetle.glb |
| Source page | https://vinish.dev/free-3d-models/insects |
| Author | Vinish.Dev — https://vinish.dev |
| Licence | CC BY 4.0 — https://creativecommons.org/licenses/by/4.0/ (record and credit line: `LICENCE-CC-BY-4.0.txt`) |
| Credit line | `Rhinoceros Beetle by vinish.dev, CC BY 4.0` |
| Triangles | 7,416 |
| Materials | 3 — Shell, Leg, Eye |
| Skeleton | 29 joints: Thorax, Head, Abdomen_1/2, Elytron_L/R, Wing_L/R, Antenna_L/R, and three leg chains per side with a/b/c segments |
| Animation clips | Idle, Walk, Fly (source is 24 fps; all loop and play in place) |
| File size | 296 KB |
| Facing | Head points toward +Z. Godot treats -Z as forward, so a node that drives movement along -Z walks the beetle backwards; yaw 180 degrees or drive movement along +Z. |

### Why this asset, and what was changed

Chosen over the free CC0 low-poly insects for three reasons: it is rigged with a real
29-joint skeleton and separate Idle and Walk clips; it sits inside the working triangle
band at 7,416 triangles; and its anatomy reads properly — separate elytra
(`Elytron_L/R`), a distinct pronotum/thorax, a head with a long curved horn and a second
thorax horn, antennae, and six legs with visible tarsal segments. The CC0 alternatives
were either 614 triangles with a palette texture and no usable UVs, or vertex-coloured
with no UV coordinates at all.

**Shading is vertex colour, with no image textures.** That is deliberate and accepted
for this project: every existing creature in `assets/models/creatures/` carries no
embedded images and four flat materials (`rhino_beetle.glb`, `caterpillar.glb`,
`snail.glb`, `jumping_spider.glb`, `ladybug.glb`, `pill_bug.glb`, `aphid.glb`,
`wasp.glb`, `boss_orchid_mantis.glb`, `boss_pond_frog.glb`), so a textured beetle would
be the odd one out. The source has no albedo, normal or roughness maps to use.

Modifications applied to the source file:

1. **Materials 4 to 3.** The source ships Shell, Leg, Eye and Wing_Clear. `Wing_Clear` is
   a transparent material on one primitive of 10 triangles — the clear hindwings that
   only appear in the Fly clip. That primitive and its material were removed, giving 3
   materials and 7,416 triangles instead of 4 materials and 7,426. The elytra and all
   four wing bones remain, so Idle and Walk are untouched and Fly still plays, just
   without the transparent hindwing membrane.
2. **Scale.** The model is authored at real size (47 mm long). A uniform 32x scale sits
   on both scene roots so it imports at about 1.5 world units long, matching the
   project's creature scale (`rhino_beetle.glb` is about 1.4 units, `jumping_spider.glb`
   about 1.7). Geometry, skeleton, clips and vertex colours are otherwise unchanged.

### Verified in Godot 4.4.1 (GL Compatibility)

Imported with `--headless --import` into this project, then loaded in a scene:
`Skeleton3D` with 29 bones, `AnimationPlayer` with Fly, Idle and Walk, 7,416 triangles,
3 materials, no textures. Idle and Walk both play and deform the mesh. Two stills were
rendered from inside Godot — a close-up and the gameplay distance — and accompany the
task report.
