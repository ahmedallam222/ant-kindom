# Ant Kingdom — CC0 prop meshes

34 GLB models. Made for Godot 4.4.1 (GL Compatibility, Android, mid-range phone).

## Conventions

- **Format:** binary glTF (.glb), glTF 2.0. Most sourced models carry their textures embedded. The pocket watch and the palette Poly Pizza props carry no embedded images. Procedural models carry no textures (flat PBR colours, meant to take tiling maps from the material library).
- **Units:** metres, true real-world scale. A pebble is 8-15 cm, a mushroom 7-25 cm, a cardboard box 30-52 cm, the wristwatch 18 cm long, the bottle cap 33.5 mm across, the reed clump 1.2 m tall.
- **Orientation:** Y-up (glTF standard), verified on every file by reading the vertex data, not the node transforms: the base sits at Y = 0 and height is on Y. No rotation is carried in a node transform. (An earlier revision of this pack was exported Z-up; all 34 files were re-exported with the rotation baked into the vertices.)
- **Pivot:** base centre — min Y sits on 0 and the model is centred in X/Z, so `position = ground point` works.
- **Lighting:** none baked. PBR metallic-roughness materials.
- **Budget:** every model is at or under 6,232 triangles (the fern, which is card geometry); the three procedural props are 1,890, 2,456 and 2,840. Whole set is 57,957 triangles and 12.6 MB.

## What's in it

**Sourced, CC0 1.0** (31 models):
- Poly Haven photogrammetry with their own 1k PBR sets: fern, grass, sorrel, moss, rocks, pebbles, twigs, dead leaves, leaf litter, cardboard box, digital wrist watch. The pocket watch GLB has no embedded images.
- Poly Pizza CC0 filter (Kenney, Quaternius, CreativeTrio, hat_my_guy): mushrooms, clover, honey pot, glass jar, cardboard boxes.

**Procedural, built for this project** (3 models, no third-party geometry):
- `models/reeds/cattail_clump.glb` — 2,456 tris, 0.75 x 1.20 x 0.74 m (X x Y x Z). 20 stalks, 5 cattail heads, 18 leaves.
- `models/props/bottle_cap.glb` — 1,890 tris, 0.0335 x 0.0064 x 0.0336 m (X x Y x Z). 21 crimp flutes, chamfered rim, crown disk, inner liner.
- `models/mushrooms/mushroom_detailed.glb` — 2,840 tris, 0.115 x 0.120 x 0.110 m (X x Y x Z). Lobed cap with curled lip, 64 radial gills, irregular stem.

Each model has `licenses/<name>.txt` with source, author, licence and the exact changes made. `manifest.json` carries name, category, source, licence, file, bytes, triangle count and dimensions. `MANIFEST.md` carries the same fields except per-model byte sizes. The manifest marks the procedural models with `origin: procedural`.

## What was done to the sourced files

1. Downloaded glTF (1k textures) for Poly Haven assets, GLB for Poly Pizza assets.
2. Merged sub-meshes into one mesh per prop.
3. Quadric-edge-collapse decimation where the source exceeded the budget. UVs re-projected from the original surface by nearest-point barycentric transfer, vertices split on UV seams.
4. Poly Pizza models rescaled from arbitrary source units to a plausible real size (scale recorded per model).
5. Pivot moved to base centre; textures embedded.

## Procedural models

Generated with Python (numpy) as surfaces of revolution, tapered tubes and ribbon strips, then exported to GLB. UVs are world-scale — 1 UV unit = 0.15 m of surface — so a tiling PBR map repeats at a constant texel density: cylindrical on stalks, stems, caps and the cap skirt, planar strip on leaves and gills. Face winding was checked and corrected so every part faces outward.

## Renders

`renders/` holds a software render of each procedural prop (two views for the mushroom and the cap): `mushroom_side.png`, `mushroom_under.png` (gills), `reeds_clump.png`, `reeds_closeup.png`, `bottle_cap_side.png`, `bottle_cap_top.png`. Lighting is a three-light plus bounce setup with no textures — the point is the geometry, not the surfacing.

## Gaps

- **Photoreal mushrooms.** No scanned CC0 mushroom exists on Poly Haven or ambientCG, and Sketchfab's CC0 filter needs an account. The six sourced mushrooms are low-poly stylised; `mushroom_detailed.glb` is the real-geometry option, and it needs a fungus PBR map to look photographic.
- **Reeds and bottle cap** were unsourced, so they are now procedural (above). No third-party CC0 version of either was found.
- **Honey jar and cardboard scraps** are low-poly; the photoreal `cardboard_box_01` covers the cardboard look if one hero prop is enough.

## Texture library

The Poly Haven models carry their own 1k PBR sets (base colour, normal, ARM) and need nothing from the material library, except the pocket watch, which ships palette materials and no embedded images. The low-poly Poly Pizza props ship flat palette colours or small stylised atlases. The three procedural models have no maps at all — they are the ones to surface from the library first (see `pbr_library` per model in the manifest).

## Verified

Every GLB was re-parsed after export by a reader that composes node transforms itself: valid glTF 2.0 header and chunks, triangle count from the index accessors, world bounding box from the POSITION accessors (the manifest dimensions come from these, X x Y x Z with Y up), every image resolves, base at Y = 0, no NaN in positions, UVs or normals. Procedural parts were also checked for outward-facing winding.
