# Ant Kingdom PBR material library

A CC0 material library for **مملكة النمل / Ant Kingdom** (Godot 4.4.1, GL Compatibility, Android ARM64).
20 material sets, 75 texture files, 24.61 MB total. Every set is under 2 MB.

Start with `manifest.md` for the full tables, or `manifest.json` if you want to read it from code.

## What is in here

```
ant-kingdom-pbr/
  manifest.json                  machine-readable manifest
  manifest.md                    same thing, readable tables
  README.md                      this file
  LICENSES/
    CC0-1.0-legalcode.txt        full CC0 1.0 legal code
    ambientCG-LICENSE.txt        ambientCG's own licence statement
    PolyHaven-LICENSE.txt        Poly Haven's own licence statement
    SOURCES.md                   per-material source, licence and checksums
  materials/
    river/    river_wet_soil  river_mud  river_water_edge  river_reeds
    desert/   desert_sand  desert_cracked_earth  desert_dry_stone
    forest/   forest_bark  forest_leaf_litter  forest_moss
    cliff/    cliff_rock  cliff_gravel
    shared/   ant_chitin  mushroom_gills  mushroom_cap  pebble
              honey_amber  glass_bottle  metal_watch_case  cardboard
  previews/
    albedo_tiled.png              every albedo, tiled 2x2
    normal_relief.png             every normal map, lit from the upper left
```

Each material folder holds `<name>_albedo.jpg`, `<name>_normal.jpg`, and then whichever of
`_roughness`, `_ao`, `_metalness`, `_opacity` the source actually provides.

14 sets come from ambientCG and 6 from Poly Haven.

Six sets have no AO map: `ant_chitin`, `mushroom_cap`, `honey_amber`, `glass_bottle`,
`metal_watch_case` and `cardboard`. Their sources do not publish one. AO was not invented to
fill the gap. `metal_watch_case` carries a metalness map instead, which matters more for metal.
`glass_bottle` also has no roughness map for the same reason, so it relies on the shader's own
roughness value.

## Getting it into Godot

1. Copy `materials/` into your project, for example to `res://assets/materials/`.
2. For each texture, set the import options from the table in `manifest.md`. The one that
   matters most is `Normal Map > Enable` on the normal maps, because without it Godot treats
   them as colour and they come out washed out.
3. Set `Normal Map > Disable` and `Detect 3D > Compress To > Disabled` on everything else.
   The second one stops Godot quietly changing compression behind your back when the texture
   is first used in 3D.
4. Turn on anisotropic filtering at 4x. Ground planes at grazing angles look soft without it.
5. Build a `StandardMaterial3D` per set: albedo into `albedo_texture`, normal into
   `normal_texture` with `normal_enabled` on, roughness into `roughness_texture`, AO into
   `ao_texture` with `ao_enabled` on. When a set ships metalness, assign it to
   `metallic_texture` and set `metallic` from the material recipe. Opacity is a shader mask,
   not a `StandardMaterial3D` slot.

Scale: set `uv1_scale` so one tile covers the real world size listed per material. Poly Haven
publishes that size and it is in the manifest. ambientCG does not publish a reliable one, so
eyeball those.

Roughness, AO, metalness and opacity are shipped at half the albedo resolution. They carry no
fine detail worth the bytes, and it keeps each set inside the 2 MB budget without squeezing the
normal map, which is where the visible quality lives.

## Read this before you use the shared materials

The four biome families map straight onto real surfaces and need no explanation. Six of the
shared props do not have an exact CC0 source in either library, so they are built from the
closest real material. This is stated per material in the manifest, but it matters enough to
repeat here.

| Material | What the source actually is | How to use it |
| --- | --- | --- |
| `ant_chitin` | Fine-grained leather (ambientCG Leather037). Chitin is keratin; this is the closest grain structure either library has. | Tint to a dark red-brown, keep it glossy (roughness 0.30 to 0.42). The gloss and the normal map do the work, not the albedo. |
| `mushroom_cap` | Smooth clay (ambientCG Clay005). | Smooth waxy skin is what a cap looks like. Tint to taste. |
| `mushroom_gills` | Ribbed corduroy (Poly Haven). | The normal map encodes simulated rib relief. Give the cap underside polar UVs so the ribs run from stem to edge. Actual silhouette ribs need geometry. |
| `honey_amber` | Banded translucent stone (ambientCG Onyx007), a visual substitute for amber. Amber itself is fossilized resin. | Honey is a liquid, so use a transmissive shader: transmission 1.0, IOR 1.49. The albedo is only the absorption tint. Amber uses the same maps at transmission around 0.6. |
| `glass_bottle` | A smudge and stain overlay (ambientCG SurfaceImperfections001). Neither library ships a glass base material, because glass is a shader, not a texture. | **The albedo here is not a base colour.** It is a dark stain map. Blend it onto your glass colour at low opacity, or use the opacity map as a mask for where smudges show. Glass shader: transmission 1.0, IOR 1.45 to 1.52, roughness 0.02 to 0.08. |
| `metal_watch_case` | Polished silver metal (ambientCG Metal049A). | Correct as-is. Metals take their colour from the metalness map, so the near-white albedo is right, not a mistake. Metallic 1.0, roughness 0.15 to 0.35. |

The rest, `pebble` and `cardboard`, are exactly what they say.

## What was checked

- Every download came from the official publisher endpoint: `ambientcg.com/get` and
  `dl.polyhaven.org`.
- Every file's byte count was compared against the size the publisher's API declares. All matched.
- Poly Haven publishes an MD5 per file. All 32 matched.
- Every archive opened cleanly and every image inside decoded.
- Every delivered file was reopened and checked for dimensions, mode and that it is not blank.
- Tileability was measured, not assumed: the wrap edge of each delivered albedo and normal was
  compared against ordinary neighbouring-pixel difference. A ratio near 1.0 means the seam is
  invisible. The worst case in the library is 1.39. The per-material numbers are in the manifest.
- Albedo is saved as 4:2:0 JPEG and normals as 4:4:4, because chroma subsampling on a normal map
  destroys the direction data. Roughness, AO, metalness and opacity are greyscale, at half the
  albedo resolution, because they carry no fine detail worth the bytes.

## Licence

Everything here is CC0 1.0 Universal. No attribution is required and no attribution-required
material was used. ambientCG states explicitly that raw files may be included in a game, and
Poly Haven states the same. Both statements are reproduced verbatim in `LICENSES/`, along with
the full CC0 legal code.

Attribution is not required, but both projects are worth crediting if you feel like it.
