# Ant Kingdom — CC0 prop meshes

31 GLB models, CC0 1.0 only. Made for Godot 4.4.1 (GL Compatibility, Android, mid-range phone).

## Conventions

- **Format:** binary glTF (.glb), glTF 2.0, textures embedded (no external files to lose).
- **Units:** metres, true real-world scale. A pebble is 8-15 cm, a mushroom 7-25 cm, a cardboard box 30-52 cm, the wristwatch 18 cm long.
- **Orientation:** Y-up (glTF standard), +Z forward as exported by the source. No rotation baked in.
- **Pivot:** base centre — min Y sits on 0 and the model is centred in X/Z, so `position = ground point` works.
- **Lighting:** none baked. Materials are PBR metallic-roughness with base colour, normal and (for Poly Haven) ARM/occlusion-roughness-metal maps at 1k.
- **Budget:** 30 of 31 models are at or under 4,000 triangles; `fern_02.glb` is 6,232 triangles. 25 of 31 are under 2,600. Whole set is 50,771 triangles and 12.5 MB.

## Where things came from

- **Poly Haven** (photogrammetry, own 1k PBR sets): fern, grass, sorrel, moss, rocks, pebbles, twigs, dead leaves, leaf litter, cardboard box, digital wrist watch, pocket watch.
- **Poly Pizza** CC0 filter (Kenney, Quaternius, CreativeTrio, hat_my_guy): mushrooms, clover, honey pot, glass jar, cardboard boxes. These are low-poly with palette colours or small stylised atlases.

Every model has `licenses/<name>.txt` with its source URL, author, licence and the exact changes made. `manifest.json` and `MANIFEST.md` carry name, category, source, licence, file, bytes, triangle count and dimensions.

## What was done to the files

1. Downloaded the glTF (1k textures) for Poly Haven assets; GLB for Poly Pizza assets.
2. Merged sub-meshes into one mesh per prop (one draw call per prop).
3. Quadric-edge-collapse decimation where the source exceeded the triangle budget. UVs were re-projected from the original surface by nearest-point barycentric transfer, then vertices were split on UV seams so textures do not bleed.
4. Poly Pizza models were rescaled from their arbitrary source units to a plausible real-world size (noted per model in the manifest).
5. Pivot moved to base centre; textures embedded.

## Gaps — props with no good CC0 source

- **Reeds.** No CC0 reed or cattail model found on Poly Haven, ambientCG, Quaternius or the Poly Pizza CC0 filter (its reed/cattail hits are all CC-BY or unknown). Closest options: Poly Haven `grass_medium_01` / `grass_medium_02` (1.6M / 1.0M triangles, would need heavy decimation and would lose the thin-blade silhouette), or build a reed from the fern/grass cards with a taller texture.
- **Bottle cap.** No standalone CC0 bottle cap found. Closest: Quaternius "Bottle" (182 tris, cap attached) on Poly Pizza `poly.pizza/m/FAHsHFXfTf`, or the cap of any Kenney food-kit bottle.
- **Photoreal mushrooms.** No scanned/photogrammetry CC0 mushroom exists on Poly Haven or ambientCG, and Sketchfab's CC0 filter needs an account. The six shipped mushrooms are low-poly stylised. If they must look real, the practical route is to re-texture these meshes with a mushroom/fungus PBR set from the material library, or commission/scan one.
- **Honey jar / cardboard scraps** are low-poly too; the photoreal cardboard box (`cardboard_box_01`) covers the "cardboard" look if you want one hero prop.

## Texture library

The Poly Haven models already carry their own 1k PBR sets (base colour, normal, ARM) — they do not need anything from the material library. The low-poly Poly Pizza props ship with flat palette colours or small 1024px stylised atlases; if they need to match the photoreal props, they are the ones to re-texture from the library.

## Verified

Every GLB was re-parsed after export: valid glTF 2.0 header and chunks, triangle count from the index accessors, bounding box from the POSITION accessors (dimensions in the manifest come from these), every image resolves (embedded bufferView or data URI), pivot at Y=0. No model references an external texture file.
